import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'login.dart';

class _Entry {
  _Entry(this.topics);

  final Set<String> topics;
  Object? value;
  ApiError? error;
  bool stale = true;
  bool loading = false;

  /// Kabar terakhir waktu datanya dipakai, lihat [LiveData.isLoading].
  int usedAt = 0;
}

/// Data dari server yang ikut berubah begitu datanya berubah di database.
/// Dipakai bersama oleh aplikasi penyewa dan panel admin.
abstract class LiveData extends ChangeNotifier {
  LiveData(this.api, this.login) {
    _loginChanges = login.changes.listen((_) => restart());
  }

  final Api api;
  final Login login;
  final _entries = <String, _Entry>{};
  late final StreamSubscription<void> _loginChanges;
  StreamSubscription<String>? _changes;
  Timer? _reconnect;
  int _session = 0;
  int _round = 0;
  bool _disposed = false;

  /// Menyiapkan akun yang baru masuk atau keluar.
  @protected
  Future<void> openSession();

  /// Membuang semua data akun sebelumnya, lalu menyambung lagi.
  Future<void> restart() async {
    final session = ++_session;
    _entries.clear();
    await openSession();
    if (_disposed || session != _session) return;
    notifyListeners();
    _listen();
  }

  void _listen() {
    _reconnect?.cancel();
    _changes?.cancel();
    void retry() => _reconnect = Timer(
      const Duration(seconds: 3),
      _disposed ? () {} : _listen,
    );
    _changes = api.changes().listen(
      (topic) => touch(topic.isEmpty ? null : {topic}),
      onError: (_) => retry(),
      onDone: retry,
      cancelOnError: true,
    );
  }

  /// Isi [path] yang sudah diolah [parse], atau `null` selama belum termuat.
  /// Dipanggil dari `build`. Yang dimuat ulang cuma yang sedang dipakai.
  /// [topics] adalah koleksi yang membuat isinya berubah.
  T? read<T extends Object>(
    String path,
    Set<String> topics,
    T Function(dynamic json) parse,
  ) {
    final entry = (_entries[path] ??= _Entry(topics))..usedAt = _round;
    if (entry.stale && !entry.loading) _load(path, entry, parse);
    return entry.value as T?;
  }

  /// Data yang dipakai halaman sekarang tapi belum ada isinya.
  Iterable<_Entry> get _empty =>
      _entries.values.where((e) => e.usedAt == _round && e.value == null);

  /// Masih ada yang dimuat pertama kali. Panggil setelah datanya dibaca.
  bool get isLoading => _empty.any((e) => e.error == null);

  /// Kenapa datanya tidak bisa dimuat. Yang tidak ditemukan atau bukan haknya
  /// tidak dihitung, karena halamannya sendiri yang menjelaskan.
  ApiError? get failure => _empty
      .map((e) => e.error)
      .where((e) => e != null && (e.status == 0 || e.status >= 500))
      .firstOrNull;

  @override
  void notifyListeners() {
    _round++;
    super.notifyListeners();
  }

  /// Terisi kalau [path] belum pernah berhasil dimuat.
  ApiError? errorOf(String path) {
    final entry = _entries[path];
    return entry?.value == null ? entry?.error : null;
  }

  Future<void> _load<T extends Object>(
    String path,
    _Entry entry,
    T Function(dynamic json) parse,
  ) async {
    entry
      ..loading = true
      ..stale = false;
    try {
      entry
        ..value = parse(await api.send('GET', path))
        ..error = null;
    } on ApiError catch (error) {
      entry.error = error;
      // Aksesnya dicabut atau datanya dihapus, jadi yang lama jangan tampil.
      if (error.status == 403 || error.status == 404) entry.value = null;
    } finally {
      entry.loading = false;
    }
    if (!_disposed && _entries[path] == entry) notifyListeners();
  }

  /// Memuat ulang semua yang bergantung ke [topics], `null` berarti semuanya.
  void touch([Set<String>? topics]) {
    if (_disposed) return;
    for (final entry in _entries.values) {
      if (topics == null || entry.topics.any(topics.contains)) {
        entry.stale = true;
      }
    }
    notifyListeners();
  }

  /// Mengubah data di server. Update langsung juga akan datang, tapi yang
  /// mengubah tidak perlu menunggunya.
  Future<dynamic> change(
    String method,
    String path, {
    Object? body,
    required Set<String> topics,
  }) async {
    final result = await api.send(method, path, body);
    touch(topics);
    return result;
  }

  /// Mengunggah foto dan mengembalikan alamatnya.
  Future<String> uploadPhoto(Uint8List bytes) async =>
      (await api.send('POST', '/foto', bytes))['url'];

  @override
  void dispose() {
    _disposed = true;
    _loginChanges.cancel();
    _changes?.cancel();
    _reconnect?.cancel();
    super.dispose();
  }
}
