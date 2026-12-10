import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Satu langkah migrasi penyimpanan lokal.
///
/// [prefs] adalah instance SharedPreferences yang sama dengan yang dipakai
/// aplikasi. Langkah WAJIB idempotent: aman dijalankan ulang bila proses
/// terhenti di tengah jalan, dan tidak boleh menambah perubahan bila data
/// sudah sesuai struktur terbaru.
typedef MigrationStep = Future<void> Function(SharedPreferences prefs);

/// Hasil satu kali pemeriksaan versi penyimpanan lokal.
class MigrationResult {
  const MigrationResult({
    required this.fromVersion,
    required this.toVersion,
    required this.appliedSteps,
    this.failedStep,
    this.error,
  });

  final int fromVersion;
  final int toVersion;
  final List<int> appliedSteps;

  /// Versi langkah yang gagal, atau null bila semua berhasil.
  final int? failedStep;
  final Object? error;

  bool get failed => failedStep != null;

  /// True bila versi penyimpanan sudah terbaru sebelum pemeriksaan.
  bool get alreadyUpToDate => !failed && appliedSteps.isEmpty;

  @override
  String toString() =>
      'MigrationResult(v$fromVersion->v$toVersion, applied=$appliedSteps, '
      'failed=$failedStep, error=$error)';
}

/// Pengelola versi penyimpanan lokal SAKA-REP.
///
/// Aturan yang dijaga:
/// - Sesi Firebase Authentication TIDAK disentuh. Auth disimpan Firebase
///   sendiri (IndexedDB di web, penyimpanan native di Android), bukan di
///   SharedPreferences.
/// - Profil & preferensi pengguna dipertahankan; migrasi hanya menyesuaikan
///   bentuk data yang berubah, tidak menghapus data yang masih valid.
/// - Versi hanya dinaikkan SETELAH langkah berhasil. Bila aplikasi ditutup
///   atau langkah gagal, versi lama tetap tersimpan sehingga migrasi diulang
///   pada pembukaan berikutnya (langkah idempotent membuat pengulangan aman).
/// - Tidak ada pembersihan cache massal. Cache hanya dibersihkan oleh langkah
///   migrasi tertentu yang memang membutuhkannya.
class LocalStorageMigration {
  LocalStorageMigration({
    SharedPreferences? prefs,
    Map<int, MigrationStep>? steps,
    this.currentVersion = defaultCurrentVersion,
  })  : _injectedPrefs = prefs,
        _steps = Map<int, MigrationStep>.unmodifiable(
          steps ?? defaultSteps,
        );

  /// Versi struktur penyimpanan lokal yang dipakai build ini.
  static const int defaultCurrentVersion = 5;

  /// Kunci cache Timeline lama yang dipakai bersama semua akun.
  static const String legacyTimelineKey = 'tata_saka_timeline_events_v1';

  /// Kunci karantina cache Timeline lama tanpa pemilik. Isinya TIDAK pernah
  /// ditampilkan aplikasi. Sejak v5 kunci ini dihapus: tidak ada bagian
  /// aplikasi yang membacanya, dan datanya tidak dapat dipetakan ke akun mana
  /// pun tanpa menebak pemilik.
  static const String quarantinedTimelineKey =
      'saka_legacy_timeline_cache_unassigned';

  /// Kunci profil lokal lama (dipakai bersama semua akun).
  static const String profileKey = 'user_profile_data';

  /// Kunci profil milik satu akun (format terbaru).
  static String profileKeyForUid(String uid) =>
      '${profileKey}_${uid.trim()}';

  /// Karantina profil lama yang pemiliknya tidak dapat diverifikasi. Tidak
  /// pernah dipakai akun mana pun.
  static const String quarantinedProfileKey =
      'saka_legacy_user_profile_unassigned';

  /// Awalan seluruh kunci profil per akun.
  static const String profileKeyPrefix = '${profileKey}_';

  /// Kunci versi penyimpanan. Bukan kunci autentikasi.
  static const String versionKey = 'saka_local_storage_version';

  /// Kunci yang tidak boleh dihapus oleh pembersihan umum: profil pengguna,
  /// preferensi aplikasi, dan sesi login Firebase Auth (disimpan di luar
  /// SharedPreferences, tetapi daftar ini tetap dipakai sebagai pengaman bila
  /// ada kunci baru yang mirip).
  ///
  /// Pengecualian: langkah v4 memindahkan `user_profile_data` ke kunci per akun
  /// SETELAH salinannya tersimpan, lalu menghapus kunci lama itu. Tidak ada
  /// langkah lain yang boleh menyentuh profil.
  static const List<String> protectedKeys = <String>[
    'user_profile_data',
    'app_settings_data',
  ];

  /// Langkah migrasi per versi tujuan.
  ///
  /// v1 = struktur awal aplikasi.
  /// v2 = cache Timeline dipisah per akun (`tata_saka_timeline_events_v1_<uid>`).
  ///      Cache lama yang dipakai bersama dipindah ke kunci karantina, bukan
  ///      dihapus dan bukan ditempelkan ke akun mana pun — identitas pemiliknya
  ///      tidak diketahui.
  /// v3 = field `currentPassword` (password plaintext) dihapus dari profil
  ///      lokal. Autentikasi memakai re-authentication Firebase Auth.
  /// v4 = profil lokal dipindah ke kunci per akun (`user_profile_data_<uid>`).
  ///      Profil lama tanpa UID yang dapat diverifikasi masuk karantina, tidak
  ///      dipetakan ke akun mana pun.
  /// v5 = cache Timeline karantina tanpa pemilik dihapus. Cache per akun, profil
  ///      per akun, dan preferensi aplikasi tidak disentuh.
  static const Map<int, MigrationStep> defaultSteps = <int, MigrationStep>{
    2: quarantineLegacyTimelineCache,
    3: stripPlaintextPassword,
    4: migrateProfileToPerUidKey,
    5: removeQuarantinedTimelineCache,
  };

  /// Pindahkan cache Timeline lama (kunci bersama) ke kunci karantina.
  ///
  /// Idempotent: bila kunci lama sudah tidak ada, tidak ada yang diubah.
  /// Cadangan yang sudah ada tidak ditimpa, dan penghapusan kunci lama hanya
  /// dilakukan SETELAH cadangan tersimpan.
  static Future<void> quarantineLegacyTimelineCache(
    SharedPreferences prefs,
  ) async {
    final legacy = prefs.getString(legacyTimelineKey);
    if (legacy == null || legacy.isEmpty) return;
    final existing = prefs.getString(quarantinedTimelineKey);
    if (existing == null || existing.isEmpty) {
      await prefs.setString(quarantinedTimelineKey, legacy);
    }
    await prefs.remove(legacyTimelineKey);
  }

  /// Hapus field `currentPassword` dari profil lokal tanpa menghapus field lain.
  ///
  /// Idempotent: profil tanpa field tersebut tidak ditulis ulang. Profil yang
  /// rusak (bukan JSON objek) dibiarkan apa adanya.
  static Future<void> stripPlaintextPassword(SharedPreferences prefs) async {
    final raw = prefs.getString(profileKey);
    if (raw == null || raw.isEmpty) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return;
    }
    if (decoded is! Map) return;
    final map = Map<String, dynamic>.from(decoded);
    if (!map.containsKey('currentPassword')) return;
    map.remove('currentPassword');
    await prefs.setString(profileKey, jsonEncode(map));
  }

  /// Pindahkan profil dari kunci bersama ke kunci milik UID yang tercatat di
  /// dalam data profil.
  ///
  /// Urutan aman: baca → siapkan isi tanpa password → tulis kunci baru →
  /// verifikasi tulisan → baru hapus kunci lama. Bila aplikasi tertutup di
  /// tengah proses, kunci lama masih ada dan langkah ini diulang pada
  /// pembukaan berikutnya (idempotent, isi kunci baru tidak ditimpa).
  ///
  /// Profil tanpa UID yang dapat diverifikasi TIDAK dipetakan ke akun mana
  /// pun. Isinya dipindah ke kunci karantina supaya tidak terbaca aplikasi.
  static Future<void> migrateProfileToPerUidKey(
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString(profileKey);
    if (raw == null || raw.isEmpty) return;

    String uid = '';
    Map<String, dynamic>? profile;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        profile = Map<String, dynamic>.from(decoded);
        uid = (profile['uid'] ?? '').toString().trim();
      }
    } catch (_) {
      // Data rusak: jangan ditebak pemiliknya.
      profile = null;
    }

    // Password plaintext tidak pernah ikut dipindahkan (v3 mungkin terlewat
    // pada instalasi yang sangat lama).
    profile?.remove('currentPassword');

    if (profile == null || uid.isEmpty) {
      final existing = prefs.getString(quarantinedProfileKey);
      if (existing == null || existing.isEmpty) {
        await prefs.setString(quarantinedProfileKey, raw);
      }
      await prefs.remove(profileKey);
      return;
    }

    final targetKey = profileKeyForUid(uid);
    final existing = prefs.getString(targetKey);
    if (existing == null || existing.isEmpty) {
      await prefs.setString(targetKey, jsonEncode(profile));
    }
    // Hanya hapus kunci lama setelah kunci tujuan benar-benar terbaca.
    if ((prefs.getString(targetKey) ?? '').isNotEmpty) {
      await prefs.remove(profileKey);
    }
  }

  /// Hapus cache Timeline karantina yang tidak memiliki pemilik.
  ///
  /// Tidak ada kode aplikasi yang membaca [quarantinedTimelineKey] (provider
  /// Timeline hanya membaca kunci per UID), sehingga isinya tidak dapat
  /// dipakai lagi. Cache per akun, profil, dan preferensi tidak disentuh.
  static Future<void> removeQuarantinedTimelineCache(
    SharedPreferences prefs,
  ) async {
    if (!prefs.containsKey(quarantinedTimelineKey)) return;
    await prefs.remove(quarantinedTimelineKey);
  }

  final SharedPreferences? _injectedPrefs;
  final Map<int, MigrationStep> _steps;
  final int currentVersion;

  /// Menjalankan semua langkah yang belum pernah dijalankan.
  ///
  /// Aman dipanggil setiap aplikasi dibuka: bila versi sudah terbaru, tidak
  /// ada langkah yang dijalankan.
  Future<MigrationResult> run() async {
    final SharedPreferences prefs;
    try {
      prefs = _injectedPrefs ?? await SharedPreferences.getInstance();
    } catch (e) {
      // Penyimpanan lokal tidak tersedia (mode private ketat / platform
      // aneh) → jangan hentikan aplikasi. Versi tidak diketahui, jadi data
      // lama tetap dipakai apa adanya.
      debugPrint('[LocalStorageMigration] SharedPreferences gagal dibuka: $e');
      return MigrationResult(
        fromVersion: 0,
        toVersion: 0,
        appliedSteps: const <int>[],
        failedStep: 0,
        error: e,
      );
    }

    final int storedVersion;
    try {
      storedVersion = prefs.getInt(versionKey) ?? 0;
    } catch (e) {
      debugPrint('[LocalStorageMigration] Versi penyimpanan tidak terbaca: $e');
      return MigrationResult(
        fromVersion: 0,
        toVersion: 0,
        appliedSteps: const <int>[],
        failedStep: 0,
        error: e,
      );
    }

    if (storedVersion >= currentVersion) {
      return MigrationResult(
        fromVersion: storedVersion,
        toVersion: storedVersion,
        appliedSteps: const <int>[],
      );
    }

    final applied = <int>[];
    var version = storedVersion;
    for (var target = storedVersion + 1; target <= currentVersion; target++) {
      final step = _steps[target];
      if (step != null) {
        try {
          await step(prefs);
        } catch (e, stack) {
          debugPrint(
            '[LocalStorageMigration] Langkah v$target gagal, '
            'versi tetap v$version: $e\n$stack',
          );
          return MigrationResult(
            fromVersion: storedVersion,
            toVersion: version,
            appliedSteps: applied,
            failedStep: target,
            error: e,
          );
        }
        applied.add(target);
      }
      // Simpan versi setelah langkah ini sukses. Aplikasi yang ditutup di
      // tengah proses hanya mengulang langkah yang belum selesai.
      version = target;
      try {
        await prefs.setInt(versionKey, version);
      } catch (e) {
        debugPrint('[LocalStorageMigration] Gagal menyimpan versi v$version: $e');
      }
    }

    debugPrint('[LocalStorageMigration] v$storedVersion -> v$version '
        '(langkah: $applied)');
    return MigrationResult(
      fromVersion: storedVersion,
      toVersion: version,
      appliedSteps: applied,
    );
  }

  /// True bila [key] termasuk data yang dilindungi dari penghapusan.
  ///
  /// Kunci profil per akun (`user_profile_data_<uid>`) ikut terlindungi.
  static bool isProtectedKey(String key) =>
      protectedKeys.contains(key) || key.startsWith(profileKeyPrefix);
}
