import 'dart:convert';
import 'package:http/http.dart' as http;

// Not a secret: the address of the local test API.
const apiBase = 'https://localhost:3000';

const services = ['Registrar consultation', 'Advising', 'Scholarship inquiry'];

class ApiException implements Exception {
  final int status;
  final String code;
  final String message;
  ApiException(this.status, this.code, this.message);
  @override
  String toString() => message;
}

class Appointment {
  final int id;
  final String studentName;
  final String service;
  final String status;
  final int attempts;
  final DateTime startsAt;
  final String? lastError; // only sent to staff

  Appointment.fromJson(Map<String, dynamic> j)
      : id = (j['id'] as num).toInt(),
        studentName = j['studentName'] as String,
        service = j['service'] as String,
        status = j['status'] as String,
        attempts = (j['attempts'] as num).toInt(),
        startsAt = DateTime.fromMillisecondsSinceEpoch((j['startsAt'] as num).toInt()),
        lastError = j['lastError'] as String?;
}

class Api {
  Api(this.role);
  final String role; // 'student' or 'staff'

  Map<String, String> get _headers => {'Content-Type': 'application/json', 'x-role': role};

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response r;
    try {
      r = await request().timeout(const Duration(seconds: 8));
    } catch (_) {
      throw ApiException(0, 'NETWORK', 'Cannot reach the server. Check that it is running, then try again.');
    }
    final body = r.body.isEmpty ? null : jsonDecode(r.body);
    if (r.statusCode >= 200 && r.statusCode < 300) return body;
    final err = body is Map ? body['error'] : null;
    throw ApiException(
      r.statusCode,
      (err is Map ? err['code'] : null) ?? 'ERROR',
      (err is Map ? err['message'] : null) ?? 'Something went wrong. Please try again.',
    );
  }

  List<Appointment> _parse(dynamic body) =>
      (body as List).map((j) => Appointment.fromJson(j as Map<String, dynamic>)).toList();

  Future<List<Appointment>> list() async =>
      _parse(await _send(() => http.get(Uri.parse('$apiBase/appointments'), headers: _headers)));

  Future<List<Appointment>> reviewQueue() async =>
      _parse(await _send(() => http.get(Uri.parse('$apiBase/review-queue'), headers: _headers)));

  Future<void> create(String name, String service, DateTime startsAt, {String failMode = 'none'}) =>
      _send(() => http.post(Uri.parse('$apiBase/appointments'),
          headers: _headers,
          body: jsonEncode({
            'studentName': name,
            'service': service,
            'startsAt': startsAt.toUtc().toIso8601String(),
            'failMode': failMode,
          })));

  Future<void> cancel(int id) =>
      _send(() => http.post(Uri.parse('$apiBase/appointments/$id/cancel'), headers: _headers));

  Future<void> resolve(int id, String note) => _send(() => http.post(
      Uri.parse('$apiBase/appointments/$id/resolve'),
      headers: _headers,
      body: jsonEncode({'note': note})));
}
