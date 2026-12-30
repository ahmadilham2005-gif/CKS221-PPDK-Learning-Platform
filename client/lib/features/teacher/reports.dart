import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'report_data.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.baseUrl, required this.token});
  final String baseUrl, token;

  @override
  State<ReportsPage> createState() => _ReportsState();
}

// Expiry can hide data early. Only the server can grant access.
DateTime? _expiry(String token) {
  final parts = token.split('.');
  if (parts.length != 3) return null;
  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (payload is Map && payload['exp'] is int) {
      return DateTime.fromMillisecondsSinceEpoch(
        (payload['exp'] as int) * 1000,
      );
    }
  } on Exception {
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
  return null;
}

class _ReportsState extends State<ReportsPage> with WidgetsBindingObserver {
  ClassReport? report;
  ReportError? error;
  Timer? expiry;
  http.Client? client;
  int generation = 0;
  bool copied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didUpdateWidget(ReportsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.token != widget.token ||
        oldWidget.baseUrl != widget.baseUrl) {
      _start();
    }
  }

  void _clear() {
    generation++;
    client?.close();
    client = null;
    report = null;
    error = null;
    copied = false;
  }

  void _start() {
    expiry?.cancel();
    _clear();
    final until = _expiry(widget.token)?.difference(DateTime.now());
    if (until != null) {
      if (until <= Duration.zero) {
        error = ReportError.expired;
        return;
      }
      expiry = Timer(
        until,
        () => setState(() {
          _clear();
          error = ReportError.expired;
        }),
      );
    }
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (error?.locked == true) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      setState(_clear);
    } else if (state == AppLifecycleState.resumed) {
      setState(_start);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    expiry?.cancel();
    _clear();
    super.dispose();
  }

  Future<void> _load({bool export = false}) async {
    if (client != null || error?.locked == true) return;
    setState(_clear);
    final current = generation;
    final connection = client = http.Client();
    try {
      final result = await ReportService(connection)
          .load(widget.baseUrl, widget.token);
      if (!mounted || current != generation) return;
      if (export && result.learners.isNotEmpty) {
        try {
          await Clipboard.setData(ClipboardData(text: result.csv));
        } on Exception {
          if (mounted && current == generation) {
            setState(() => report = result);
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(content: Text('Clipboard unavailable.')),
            );
          }
          return;
        }
      }
      if (!mounted || current != generation) return;
      setState(() {
        report = result;
        copied = export && result.learners.isNotEmpty;
      });
    } on ReportError catch (failure) {
      if (mounted && current == generation) setState(() => error = failure);
    } finally {
      if (mounted && current == generation) {
        setState(() {
          client = null;
          if (report == null && error == null) error = ReportError.network;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = report;
    final theme = Theme.of(context);
    final quiet = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      child: ListView(
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width < 600 ? 12 : 24,
        ),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            children: [
              Text('Class progress', style: theme.textTheme.headlineMedium),
              if (error?.locked != true)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(56, 52),
                  ),
                  onPressed: client == null ? () => _load() : null,
                  icon: const Icon(Icons.refresh),
                  label: Text(error == null ? 'Refresh' : 'Retry'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (data == null)
            Semantics(
              liveRegion: true,
              child: Text(
                error?.message ?? 'Loading report…',
                style: theme.textTheme.titleMedium,
              ),
            )
          else if (data.learners.isEmpty)
            const Text(
              'No completed activities yet. Refresh after learners sync.',
            )
          else ...[
            const Text(
              'Confirmed server records only. Refresh after learners sync.',
            ),
            const SizedBox(height: 16),
            _Overview(data),
            const SizedBox(height: 24),
            Text('Learners', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final learner in data.learners)
              Card(
                child: ExpansionTile(
                  expansionAnimationStyle: quiet
                      ? AnimationStyle.noAnimation
                      : null,
                  title: Text(learner.name, style: theme.textTheme.titleLarge),
                  subtitle: Text(_summary(learner.total)),
                  children: [
                    for (final entry in activities.entries)
                      ListTile(
                        title: Text(entry.value),
                        subtitle: Text(_summary(learner.activity(entry.key))),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () => _load(export: true),
                child: const Text('Copy class totals as CSV'),
              ),
            ),
            Semantics(
              liveRegion: true,
              child: Text(
                copied ? 'Class totals copied. Clear the clipboard after use.' : 'Copies fresh totals without names or IDs. The clipboard survives sign-out.',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String _summary(Totals? t) => t == null
    ? 'No records'
    : '${t.attempts} ${t.attempts == 1 ? "attempt" : "attempts"}  •  ${t.points} points  •  ${t.time}';

class _Overview extends StatelessWidget {
  const _Overview(this.data);
  final ClassReport data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final metrics = [
      (Icons.people_outline, 'Learners in report', '${data.learners.length}'),
      (Icons.checklist, 'Total attempts', '${data.total.attempts}'),
      (Icons.stars_outlined, 'Confirmed points', '${data.total.points}'),
      (Icons.timer_outlined, 'Learning time', data.total.time),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final columns = width >= 960 * scale
            ? 4
            : width >= 440 * scale
            ? 2
            : 1;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (icon, label, value) in metrics)
              SizedBox(
                width: (width - 12 * (columns - 1)) / columns,
                child: Card(
                  margin: EdgeInsets.zero,
                  color: theme.colorScheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: theme.colorScheme.primary),
                        const SizedBox(height: 8),
                        Text(label, style: theme.textTheme.titleMedium),
                        Text(value, style: theme.textTheme.headlineSmall),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
