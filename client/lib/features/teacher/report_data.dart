import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

const activities = {
  'literacy': 'Literacy',
  'numeracy': 'Numeracy',
  'living': 'Daily Living Skills',
};

class Totals {
  const Totals(this.attempts, this.points, this.ms);
  final int attempts, points, ms;

  Totals operator +(Totals other) => Totals(
    _count(attempts + other.attempts),
    _count(points + other.points),
    _count(ms + other.ms),
  );

  String get time {
    final seconds = ms ~/ 1000;
    final fraction = ms % 1000;
    final suffix = fraction == 0
        ? ''
        : '.${fraction.toString().padLeft(3, "0")}';
    return [
      if (seconds >= 3600) '${seconds ~/ 3600} h',
      if (seconds >= 60) '${seconds ~/ 60 % 60} min',
      '${seconds % 60}${suffix} s',
    ].join(' ');
  }
}

int _count(Object? value) {
  if (value is! int || value < 0 || value > 9007199254740991) {
    throw const FormatException();
  }
  return value;
}

String _label(Object? value) {
  if (value is! String || value.trim().isEmpty || value != value.trim()) {
    throw const FormatException();
  }
  return value;
}

Totals _sum(Iterable<Totals> values) =>
    values.fold(const Totals(0, 0, 0), (a, b) => a + b);

class Learner {
  Learner(this.name);
  final String name;
  final _details = <String, Totals>{};
  Totals? activity(String id) => _details[id];
  late final total = _sum(_details.values);
}

class ClassReport {
  ClassReport._(this.learners) : total = _sum(learners.map((l) => l.total));
  final List<Learner> learners;
  final Totals total;

  factory ClassReport.parse(Object? json) {
    if (json is! Map || json['rows'] is! List) throw const FormatException();
    final byId = <String, Learner>{};
    for (final row in json['rows'] as List) {
      if (row is! Map) throw const FormatException();
      final id = _label(row['userId']);
      final name = _label(row['name']);
      final key = _label(row['activityId']);
      final learner = byId.putIfAbsent(id, () => Learner(name));
      // The endpoint guarantees one aggregate per learner and activity.
      if (learner.name != name ||
          !activities.containsKey(key) ||
          learner._details.containsKey(key)) {
        throw const FormatException();
      }
      learner._details[key] = Totals(
        _count(row['attempts']),
        _count(row['points']),
        _count(row['durationMs']),
      );
    }
    return ClassReport._(List.unmodifiable(byId.values));
  }

  // Class totals only. No identifiers or free-form fields in the export.
  String get csv =>
      'learners,attempts,confirmedPoints,durationMs\r\n'
      '${learners.length},${total.attempts},${total.points},${total.ms}\r\n';
}

enum ReportError {
  expired('Session expired. Sign out and sign in again.'),
  forbidden('Teacher access required. Sign out to change accounts.'),
  unavailable('Report service unavailable. Try again later.'),
  invalid('Invalid report data. No totals were shown.'),
  timeout('Report request timed out. Check your connection.'),
  network('Could not load the report. Check your connection.');

  const ReportError(this.message);
  final String message;
  bool get locked => this == expired || this == forbidden;
}

class ReportService {
  ReportService(this._client);
  final http.Client _client;

  Future<ClassReport> load(String baseUrl, String token) async {
    if (token.trim().isEmpty) throw ReportError.expired;
    try {
      final url = Uri.parse(
        '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/teacher/reports',
      );
      final request = http.Request('GET', url)
        ..followRedirects = false
        ..headers['Authorization'] = 'Bearer $token';
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 8));
      switch (response.statusCode) {
        case 200:
          return ClassReport.parse(jsonDecode(utf8.decode(response.bodyBytes)));
        case 401:
          throw ReportError.expired;
        case 403:
          throw ReportError.forbidden;
        case 503:
          throw ReportError.unavailable;
        default:
          throw ReportError.network;
      }
    } on TimeoutException {
      throw ReportError.timeout;
    } on FormatException {
      throw ReportError.invalid;
    } on Exception {
      throw ReportError.network;
    } finally {
      _client.close();
    }
  }
}
