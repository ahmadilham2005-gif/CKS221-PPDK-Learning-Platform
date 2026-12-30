// Local integration adapter for the fixed teacher API.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key, required this.baseUrl, required this.token});
  final String baseUrl, token;
  @override
  State<ReportsPage> createState() => _ReportsState();
}

class _ReportsState extends State<ReportsPage> {
  final client = http.Client();
  bool busy = false;
  String? message;
  Map<String, List<Map<String, dynamic>>> groups = {};
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    client.close();
    super.dispose();
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
      groups = {};
    });
    try {
      final res = await client
          .get(Uri.parse('${widget.baseUrl}/teacher/reports'), headers: {
        'Authorization': 'Bearer ${widget.token}'
      }).timeout(const Duration(seconds: 8));
      if (!mounted) return;
      if (res.statusCode == 401 || res.statusCode == 403) {
        message = 'Access expired. Sign out and sign in again.';
        return;
      }
      if (res.statusCode != 200) throw const FormatException();
      for (final row
          in jsonDecode(utf8.decode(res.bodyBytes))['rows'] as List) {
        if (row is! Map<String, dynamic> ||
            row['name'] is! String ||
            row['activityId'] is! String ||
            ['attempts', 'points', 'durationMs']
                .any((k) => row[k] is! int || row[k] < 0)) {
          throw const FormatException();
        }
        groups.putIfAbsent(row['userId'] as String, () => []).add(row);
      }
      if (groups.isEmpty) message = 'No completed activities yet.';
    } catch (_) {
      groups = {};
      message = 'Report unavailable. Try refreshing.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Class progress',
                  style: Theme.of(context).textTheme.headlineMedium),
              FilledButton.icon(
                  onPressed: busy ? null : load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'))
            ]),
        if (busy) const LinearProgressIndicator(),
        if (message != null) Text(message!),
        for (final rows in groups.values)
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            "${rows.first['name']} • ${rows.fold<int>(0, (n, r) => n + (r['points'] as int))} points",
                            style: Theme.of(context).textTheme.titleLarge),
                        for (final row in rows)
                          ListTile(
                              title: Text(row['activityId']),
                              subtitle: Text(
                                  "${row['attempts']} attempts • ${(row['durationMs'] / 1000).toStringAsFixed(1)} s"),
                              trailing: Text("${row['points']} points"))
                      ])))
      ]));
}
