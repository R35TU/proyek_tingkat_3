import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Hasil satu pemeriksaan versi Web.
class AppUpdateCheck {
  const AppUpdateCheck({
    required this.updateAvailable,
    required this.currentBuild,
    this.latestBuild,
    this.error,
    required this.checkedAt,
  });

  final bool updateAvailable;
  final int currentBuild;
  final int? latestBuild;

  /// Alasan pemeriksaan tidak menghasilkan keputusan, mis. `disabled`,
  /// `throttled`, `offline`, `invalid-payload`.
  final String? error;
  final DateTime checkedAt;

  @override
  String toString() =>
      'AppUpdateCheck(available=$updateAvailable, current=$currentBuild, '
      'latest=$latestBuild, error=$error)';
}

/// Pemeriksa versi aplikasi Web.
///
/// Sumber versi adalah berkas statis `version.json` di root situs yang ditulis
/// otomatis oleh proses deploy (`.github/workflows/deploy.yml`). Build aplikasi
/// membawa nomor build yang sama lewat `--dart-define=APP_BUILD=<nomor>`.
///
/// Pemeriksa ini TIDAK pernah memuat ulang halaman sendiri dan TIDAK pernah
/// menghapus cache atau penyimpanan browser. Ia hanya memberi tahu bahwa ada
/// build lebih baru; keputusan memuat ulang ada di tangan pengguna.
class AppUpdateChecker {
  AppUpdateChecker({
    http.Client? httpClient,
    int? currentBuild,
    Uri? versionUri,
    this.minInterval = const Duration(minutes: 10),
    Duration timeout = const Duration(seconds: 8),
  })  : _client = httpClient,
        _currentBuild = currentBuild ?? appBuild,
        _versionUri =
            versionUri ?? Uri.parse('version.json'),
        // ignore: prefer_initializing_formals
        _timeout = timeout;

  /// Nomor build aplikasi ini. 0 berarti build lokal tanpa `APP_BUILD`,
  /// sehingga pemeriksaan otomatis dimatikan agar tidak menampilkan
  /// pemberitahuan palsu.
  static const int appBuild = int.fromEnvironment('APP_BUILD', defaultValue: 0);

  final http.Client? _client;
  final Uri _versionUri;
  final Duration minInterval;
  final Duration _timeout;
  final int _currentBuild;

  int get currentBuild => _currentBuild;
  bool get isEnabled => _currentBuild > 0;

  DateTime? _lastCheckedAt;
  AppUpdateCheck? _lastResult;

  /// Pemeriksaan terakhir yang berhasil dijalankan (untuk diagnosa/tes).
  AppUpdateCheck? get lastResult => _lastResult;

  Future<AppUpdateCheck> check({DateTime? now}) async {
    final checkedAt = now ?? DateTime.now();
    if (!isEnabled) {
      return _remember(AppUpdateCheck(
        updateAvailable: false,
        currentBuild: _currentBuild,
        error: 'disabled',
        checkedAt: checkedAt,
      ));
    }

    final previous = _lastCheckedAt;
    if (previous != null && checkedAt.difference(previous) < minInterval) {
      final cached = _lastResult;
      if (cached != null) return cached;
    }
    _lastCheckedAt = checkedAt;

    final client = _client ?? http.Client();
    final ownClient = _client == null;
    try {
      final uri = _versionUri.replace(queryParameters: {
        ..._versionUri.queryParameters,
        't': '${checkedAt.millisecondsSinceEpoch}',
      });
      final response = await client.get(
        uri,
        headers: const {'Cache-Control': 'no-cache', 'Pragma': 'no-cache'},
      ).timeout(_timeout);
      if (response.statusCode != 200) {
        return _remember(AppUpdateCheck(
          updateAvailable: false,
          currentBuild: _currentBuild,
          error: 'http-${response.statusCode}',
          checkedAt: checkedAt,
        ));
      }
      final decoded = jsonDecode(response.body);
      final rawBuild = decoded is Map ? decoded['build'] : null;
      final latest = rawBuild is int
          ? rawBuild
          : int.tryParse(rawBuild?.toString() ?? '');
      if (latest == null) {
        return _remember(AppUpdateCheck(
          updateAvailable: false,
          currentBuild: _currentBuild,
          error: 'invalid-payload',
          checkedAt: checkedAt,
        ));
      }
      return _remember(AppUpdateCheck(
        updateAvailable: latest > _currentBuild,
        currentBuild: _currentBuild,
        latestBuild: latest,
        checkedAt: checkedAt,
      ));
    } catch (e) {
      // Offline / DNS gagal / timeout: perlakukan sebagai "belum diketahui",
      // jangan pernah memaksa pengguna memuat ulang.
      debugPrint('[AppUpdateChecker] Pemeriksaan versi gagal: $e');
      return _remember(AppUpdateCheck(
        updateAvailable: false,
        currentBuild: _currentBuild,
        error: 'offline',
        checkedAt: checkedAt,
      ));
    } finally {
      if (ownClient) client.close();
    }
  }

  AppUpdateCheck _remember(AppUpdateCheck result) {
    _lastResult = result;
    return result;
  }
}
