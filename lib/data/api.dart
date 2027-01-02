import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Alamat backend. Di ponsel isi dengan alamat yang bisa dijangkau ponselnya:
/// `flutter run --dart-define=API=http://192.168.1.5:3000`.
const apiBase = String.fromEnvironment(
  'API',
  defaultValue: 'http://localhost:3000',
);

/// Pesannya sudah siap ditampilkan ke pengguna.
class ApiError implements Exception {
  const ApiError(this.message, {this.status = 0, this.data = const {}});

  static const offline = ApiError('Cek koneksi internetmu, lalu coba lagi.');

  final String message;

  /// Kode HTTP, atau 0 kalau server tidak terjangkau.
  final int status;
  final Map<String, dynamic> data;

  @override
  String toString() => message;
}

/// Alamat lengkap foto dari server, mis. `/api/foto/abc`.
String photoUrl(String path) => '$apiBase$path';

class Api {
  Api({required this.token, http.Client? client})
    : _client = client ?? http.Client();

  /// Token login yang masih berlaku, atau `null` kalau belum masuk.
  final Future<String?> Function() token;
  final http.Client _client;

  Future<Map<String, String>> authHeaders() async => {
    if (await token() case final token?) 'Authorization': 'Bearer $token',
  };

  Future<http.Request> _request(String method, String path) async =>
      http.Request(method, Uri.parse('$apiBase/api$path'))
        ..headers.addAll(await authHeaders());

  /// [body] berupa data JSON, atau [Uint8List] untuk isi berkas.
  Future<dynamic> send(String method, String path, [Object? body]) async {
    final http.Response response;
    try {
      final request = await _request(method, path);
      if (body is Uint8List) {
        request.headers['Content-Type'] = 'application/octet-stream';
        request.bodyBytes = body;
      } else if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      response = await http.Response.fromStream(await _client.send(request))
          .timeout(const Duration(seconds: 30));
    } on ApiError {
      rethrow;
    } on Exception {
      throw ApiError.offline;
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiError('Server lagi bermasalah.', status: response.statusCode);
    }
    if (response.statusCode < 300) return json;
    final data = json is Map<String, dynamic> ? json : <String, dynamic>{};
    throw ApiError(
      data['error'] as String? ?? 'Server lagi bermasalah.',
      status: response.statusCode,
      data: data,
    );
  }

  /// Nama bagian yang baru berubah di server. Teks kosong berarti baru
  /// tersambung, jadi perubahan sebelumnya mungkin terlewat.
  Stream<String> changes() async* {
    final response = await _client.send(await _request('GET', '/langsung'));
    if (response.statusCode != 200) {
      throw ApiError('Update langsung gagal', status: response.statusCode);
    }
    yield '';
    // Server mengirim tanda hidup tiap 25 detik. Lebih lama dari ini, putus.
    yield* response.stream
        .timeout(const Duration(seconds: 60))
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .where((line) => line.startsWith('data: '))
        .map((line) => line.substring(6));
  }
}
