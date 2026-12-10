import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/services/auth_service.dart';
import 'package:tata_saka_app/utils/app_translations.dart';

class RegisteredUser {
  final String username;
  final String password;
  final String role; // 'Konsultan', 'Kontraktor', 'Dinas'
  final String namaLengkap;
  final String companyOrAgency;
  final String description;

  const RegisteredUser({
    required this.username,
    required this.password,
    required this.role,
    required this.namaLengkap,
    required this.companyOrAgency,
    this.description = '',
  });
}

class LoginActivityItem {
  final String id;
  final String deviceName;
  final String location;
  final String time;
  final bool isCurrent;
  final IconData icon;

  LoginActivityItem({
    required this.id,
    required this.deviceName,
    required this.location,
    required this.time,
    this.isCurrent = false,
    this.icon = Icons.smartphone,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'deviceName': deviceName,
    'location': location,
    'time': time,
    'isCurrent': isCurrent,
  };

  factory LoginActivityItem.fromJson(Map<String, dynamic> json) => LoginActivityItem(
    id: json['id'] ?? '',
    deviceName: json['deviceName'] ?? '',
    location: json['location'] ?? '',
    time: json['time'] ?? '',
    isCurrent: json['isCurrent'] ?? false,
    icon: (json['deviceName']?.toString().toLowerCase().contains('windows') == true ||
            json['deviceName']?.toString().toLowerCase().contains('mac') == true ||
            json['deviceName']?.toString().toLowerCase().contains('laptop') == true)
        ? Icons.computer
        : Icons.smartphone,
  );
}

typedef AuthSessionResolver = Future<({bool enforceAuth, String? uid})>
    Function();

/// Memverifikasi password pengguna tanpa membaca salinan lokal.
typedef PasswordVerifier = Future<bool> Function(String password);

/// Mengganti password pengguna (re-authentication + update di Firebase).
typedef PasswordChanger = Future<void> Function(
    String oldPassword, String newPassword);

class UserProfileProvider with ChangeNotifier {
  /// Kunci profil lama yang dipakai bersama semua akun. Hanya DIBACA, dan
  /// hanya bila Firebase Auth tidak tersedia (mode pengembangan/test murni);
  /// migrasi penyimpanan lokal memindahkan isinya ke kunci per akun.
  static const String legacyPrefProfileKey = 'user_profile_data';
  static const String _prefSettingsKey = 'app_settings_data';

  /// Kunci profil milik satu akun. Setiap akun hanya membaca kuncinya sendiri.
  static String profileKeyForUid(String uid) =>
      '${legacyPrefProfileKey}_${uid.trim()}';

  // ─── MASTER AKUN TERDAFTAR RESMI ───
  // Akun didaftarkan dan dikelola melalui Firebase Auth & Firestore.
  static const List<RegisteredUser> registeredUsers = [];

  static List<String> get registeredContractors => registeredContractorNames;

  static List<String> get registeredContractorNames => [];

  static List<String> get registeredAgencyNames => [];

  // ─── 1. ACTIVE USER PROFILE & ROLE ───
  bool _isInitialized = false;
  bool _hasExplicitAuthMutation = false;
  final AuthSessionResolver _authSessionResolver;
  final PasswordVerifier _passwordVerifier;
  final PasswordChanger _passwordChanger;
  String _uid = '';
  String _namaLengkap = '';
  String _username = '';
  String _role = '';
  String _companyOrAgency = '';
  String? _profileImagePath;

  // ─── 2. APP PREFERENCES ───
  String _themeMode = 'Terang'; // 'Terang', 'Gelap', 'Mengikuti Sistem'
  String _language = 'Indonesia'; // 'Indonesia', 'English'

  // ─── 3. NOTIFIKASI ───
  bool _notifikasiPush = true;
  bool _emailNotifikasi = true;
  bool _notifikasiProyek = true;
  bool _notifikasiLaporan = true;

  // ─── 4. LAINNYA ───
  bool _reminderLaporanHarian = true;
  String _reminderTime = '17:00';
  String _lastBackupDate = '';
  String _cacheSize = '0 KB';

  // ─── 5. AKTIVITAS LOGIN ───
  final List<LoginActivityItem> _loginActivities = [];

  // Getters Profile & Roles
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _username.isNotEmpty;
  String get uid => _uid.isNotEmpty ? _uid : (AuthService.currentUser?.uid ?? '');
  String get namaLengkap => _namaLengkap;
  String get username => _username;
  String get role => _role;
  String get companyOrAgency {
    if (isKonsultan) {
      return 'CV. Tata Saka Consultant';
    }
    return _companyOrAgency;
  }
  String? get profileImagePath => _profileImagePath;

  /// Nama pelaku yang dicatat di timeline & histori. Bila profil belum
  /// termuat, pakai nama perusahaan agar jejak aksinya tetap jelas.
  String get actorName {
    if (_namaLengkap.trim().isNotEmpty) return _namaLengkap.trim();
    if (_username.trim().isNotEmpty) return _username.trim();
    return 'CV. Tata Saka Consultant';
  }

  /// Peran pelaku untuk ditampilkan di samping namanya (mis. "Konsultan").
  String get actorRole => _role.trim().isNotEmpty ? _role.trim() : 'Konsultan';

  /// Profil aktif dari context, atau `null` bila provider tidak tersedia
  /// (mis. widget test yang tidak memasang UserProfileProvider).
  static UserProfileProvider? maybeOf(BuildContext context) {
    try {
      return Provider.of<UserProfileProvider>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  /// Nama pelaku siap pakai untuk `TimelineProvider.logEvent`.
  static String actorNameOf(BuildContext context) =>
      maybeOf(context)?.actorName ?? 'CV. Tata Saka Consultant';

  /// Peran pelaku siap pakai untuk `TimelineProvider.logEvent`.
  static String actorRoleOf(BuildContext context) =>
      maybeOf(context)?.actorRole ?? 'Konsultan';

  bool get isKonsultan => _role.toLowerCase() == 'konsultan';
  bool get isKontraktor => _role.toLowerCase() == 'kontraktor';
  bool get isDinas => _role.toLowerCase() == 'dinas';

  // Getters Settings
  String get themeMode => _themeMode;
  String get language => _language;
  bool get isEnglish => _language == 'English';
  String tr(String key) => AppTranslations.translate(key, _language);

  bool get isDarkMode {
    if (_themeMode == 'Gelap') return true;
    if (_themeMode == 'Terang') return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
  }

  bool get notifikasiPush => _notifikasiPush;
  bool get emailNotifikasi => _emailNotifikasi;
  bool get notifikasiProyek => _notifikasiProyek;
  bool get notifikasiLaporan => _notifikasiLaporan;
  bool get reminderLaporanHarian => _reminderLaporanHarian;
  String get reminderTime => _reminderTime;
  String get lastBackupDate => _lastBackupDate;
  String get cacheSize => _cacheSize;
  List<LoginActivityItem> get loginActivities => List.unmodifiable(_loginActivities);

  ThemeMode get flutterThemeMode {
    if (_themeMode == 'Gelap') return ThemeMode.dark;
    if (_themeMode == 'Mengikuti Sistem') return ThemeMode.system;
    return ThemeMode.light;
  }

  static Future<({bool enforceAuth, String? uid})>
      _defaultAuthSessionResolver() async {
    if (!AuthService.isFirebaseInitialized) {
      return (enforceAuth: false, uid: null);
    }
    final user = await AuthService.resolveCurrentUser();
    return (enforceAuth: true, uid: user?.uid);
  }

  /// Verifikasi password lewat Firebase Authentication (re-authentication).
  static Future<bool> _defaultPasswordVerifier(String password) =>
      AuthService.verifyPassword(password);

  /// Ganti password lewat Firebase Authentication.
  static Future<void> _defaultPasswordChanger(
    String oldPassword,
    String newPassword,
  ) =>
      AuthService.changePassword(oldPassword, newPassword);

  /// Membaca preferensi tema tersimpan dari SharedPreferences sebelum `runApp`
  /// agar tema langsung aktif sejak frame pertama tanpa kedipan warna.
  static Future<String?> loadSavedThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final settingsJson = prefs.getString(_prefSettingsKey);
      if (settingsJson != null) {
        final Map<String, dynamic> s =
            Map<String, dynamic>.from(jsonDecode(settingsJson) as Map);
        final mode = s['themeMode']?.toString();
        if (mode == 'Terang' ||
            mode == 'Gelap' ||
            mode == 'Mengikuti Sistem') {
          return mode;
        }
      }
    } catch (_) {}
    return null;
  }

  UserProfileProvider({
    @visibleForTesting AuthSessionResolver? authSessionResolver,
    @visibleForTesting PasswordVerifier? passwordVerifier,
    @visibleForTesting PasswordChanger? passwordChanger,
    String? initialThemeMode,
  })  : _authSessionResolver =
            authSessionResolver ?? _defaultAuthSessionResolver,
        _passwordVerifier = passwordVerifier ?? _defaultPasswordVerifier,
        _passwordChanger = passwordChanger ?? _defaultPasswordChanger {
    if (initialThemeMode != null && initialThemeMode.isNotEmpty) {
      _themeMode = initialThemeMode;
    }
    _loadFromPreferences();
  }

  Future<void> _loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final session = await _authSessionResolver();
      final sessionUid = (session.uid ?? '').trim();
      // Kunci baca: milik akun aktif. Tanpa Firebase Auth (pengembangan/test)
      // dipakai kunci lama sebagai cadangan; tanpa sesi saat auth ditegakkan
      // tidak ada profil yang dibaca.
      final readKey = sessionUid.isNotEmpty
          ? profileKeyForUid(sessionUid)
          : (session.enforceAuth ? null : legacyPrefProfileKey);

      final profileJson = readKey == null ? null : prefs.getString(readKey);
      if (profileJson != null && !_hasExplicitAuthMutation) {
        final Map<String, dynamic> p =
            Map<String, dynamic>.from(jsonDecode(profileJson) as Map);
        final cachedUid = p['uid']?.toString().trim() ?? '';
        final validSession = !session.enforceAuth ||
            (sessionUid.isNotEmpty &&
                (cachedUid.isEmpty || cachedUid == sessionUid));

        if (validSession && !_hasExplicitAuthMutation) {
          _uid = cachedUid.isNotEmpty
              ? cachedUid
              : (sessionUid.isNotEmpty
                  ? sessionUid
                  : (AuthService.currentUser?.uid ?? _uid));
          _namaLengkap = p['namaLengkap'] ?? _namaLengkap;
          _username = p['username'] ?? _username;
          _role = p['role'] ?? _role;
          if (_role.toLowerCase() == 'konsultan') {
            _companyOrAgency = 'CV. Tata Saka Consultant';
          } else {
            _companyOrAgency = p['companyOrAgency'] ?? _companyOrAgency;
          }
          _profileImagePath = p['profileImagePath'];
          // Password plaintext lama tidak pernah dibaca lagi. Bila masih ada
          // di data tersimpan, migrasi penyimpanan lokal yang menghapusnya.
        }
      }

      final settingsJson = prefs.getString(_prefSettingsKey);
      if (settingsJson != null) {
        final Map<String, dynamic> s = jsonDecode(settingsJson);
        _themeMode = s['themeMode'] ?? _themeMode;
        _language = s['language'] ?? _language;
        _notifikasiPush = s['notifikasiPush'] ?? _notifikasiPush;
        _emailNotifikasi = s['emailNotifikasi'] ?? _emailNotifikasi;
        _notifikasiProyek = s['notifikasiProyek'] ?? _notifikasiProyek;
        _notifikasiLaporan = s['notifikasiLaporan'] ?? _notifikasiLaporan;
        _reminderLaporanHarian = s['reminderLaporanHarian'] ?? _reminderLaporanHarian;
        _reminderTime = s['reminderTime'] ?? _reminderTime;
        _lastBackupDate = s['lastBackupDate'] ?? _lastBackupDate;
        _cacheSize = s['cacheSize'] ?? _cacheSize;
      }
    } catch (_) {}
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _saveToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Profil hanya ditulis ke kunci akun aktif. Tanpa UID tidak ada kunci
      // yang aman untuk menyimpannya (lihat isolasi profil antar-akun).
      final profileUid = _uid.trim().isNotEmpty
          ? _uid.trim()
          : (AuthService.currentUser?.uid ?? '').trim();
      if (profileUid.isNotEmpty) {
        final profileMap = {
          'uid': profileUid,
          'namaLengkap': _namaLengkap,
          'username': _username,
          'role': _role,
          'companyOrAgency': _companyOrAgency,
          'profileImagePath': _profileImagePath,
        };
        await prefs.setString(
          profileKeyForUid(profileUid),
          jsonEncode(profileMap),
        );
      }

      final settingsMap = {
        'themeMode': _themeMode,
        'language': _language,
        'notifikasiPush': _notifikasiPush,
        'emailNotifikasi': _emailNotifikasi,
        'notifikasiProyek': _notifikasiProyek,
        'notifikasiLaporan': _notifikasiLaporan,
        'reminderLaporanHarian': _reminderLaporanHarian,
        'reminderTime': _reminderTime,
        'lastBackupDate': _lastBackupDate,
        'cacheSize': _cacheSize,
      };
      await prefs.setString(_prefSettingsKey, jsonEncode(settingsMap));
    } catch (_) {}
  }

  // ─── AUTH & LOGIN ACTIONS ───
  /// Login via Firebase Auth (menerima EMAIL atau USERNAME) + profil
  /// Firestore.
  Future<bool> login(String input, String passwordInput,
      {String? roleHint}) async {
    final cleanInput = input.trim().toLowerCase();
    final cleanPassword = passwordInput.trim();
    if (cleanPassword.isEmpty) return false;

    // ── 1. Coba Firebase Auth ──
    try {
      final cred = await AuthService.signIn(cleanInput, cleanPassword);
      final uid = cred.user!.uid;
      final doc = await AuthService.fetchUserDoc(uid);
      if (doc == null) {
        // Akun Auth tanpa profil resmi (mis. sudah dihapus admin) → tolak.
        await AuthService.signOut();
        return false;
      }
      if (doc['isActive'] == false) {
        // Akun dinonaktifkan admin → tolak.
        await AuthService.signOut();
        return false;
      }
      _hasExplicitAuthMutation = true;
      _uid = uid;
      final fallbackUsername = cleanInput.contains('@') ? cleanInput.split('@').first : cleanInput;
      _username = (doc['username'] ?? fallbackUsername).toString();
      _role = (doc['role'] ?? roleHint ?? 'Konsultan').toString();
      _namaLengkap = (doc['namaLengkap'] ?? doc['full_name'] ?? doc['name'] ?? fallbackUsername).toString();
      if (_role.toLowerCase() == 'konsultan') {
        _companyOrAgency = 'CV. Tata Saka Consultant';
      } else {
        _companyOrAgency = (doc['companyOrAgency'] ?? '').toString();
      }
      _profileImagePath = null;
      notifyListeners();
      _saveToPreferences();
      return true;
    } catch (_) {
      // Firebase tidak tersedia / kredensial salah → lanjut fallback lokal.
    }

    // ── 2. Fallback lokal (mode offline / dev) ──
    return _loginLocal(cleanInput, cleanPassword, roleHint: roleHint);
  }

  /// Jalur login lokal dinonaktifkan — autentikasi sepenuhnya melalui Firebase Auth.
  bool _loginLocal(String cleanEmail, String cleanPassword,
      {String? roleHint}) {
    return false;
  }

  void loginAs(RegisteredUser user, {String? uid}) {
    _hasExplicitAuthMutation = true;
    if (uid != null && uid.trim().isNotEmpty) _uid = uid.trim();
    _username = user.username;
    _role = user.role;
    _namaLengkap = user.namaLengkap;
    _companyOrAgency = user.role.toLowerCase() == 'konsultan'
        ? 'CV. Tata Saka Consultant'
        : user.companyOrAgency;
    _profileImagePath = null;

    notifyListeners();
    _saveToPreferences();
  }

  // ─── ACTIONS: PROFIL ───
  void updateNamaLengkap(String newName) {
    if (newName.trim().isNotEmpty) {
      _namaLengkap = newName.trim();
      notifyListeners();
      _saveToPreferences();
      if (_uid.isNotEmpty) {
        try {
          AuthService.updateUserDoc(_uid, {'namaLengkap': _namaLengkap});
        } catch (_) {}
      }
    }
  }

  void updateProfileImage(String? newPath) {
    _profileImagePath = newPath;
    notifyListeners();
    _saveToPreferences();
  }

  // ─── ACTIONS: PENGATURAN ───
  void updateTheme(String theme) {
    _themeMode = theme;
    notifyListeners();
    _saveToPreferences();
  }

  void setThemeMode(String theme) => updateTheme(theme);

  void updateLanguage(String lang) {
    _language = lang;
    notifyListeners();
    _saveToPreferences();
  }

  void setLanguage(String lang) => updateLanguage(lang);

  void setNotifikasiPush(bool val) {
    _notifikasiPush = val;
    notifyListeners();
    _saveToPreferences();
  }

  void setEmailNotifikasi(bool val) {
    _emailNotifikasi = val;
    notifyListeners();
    _saveToPreferences();
  }

  void setNotifikasiProyek(bool val) {
    _notifikasiProyek = val;
    notifyListeners();
    _saveToPreferences();
  }

  void setNotifikasiLaporan(bool val) {
    _notifikasiLaporan = val;
    notifyListeners();
    _saveToPreferences();
  }

  void setReminderLaporanHarian(bool enabled, {String? time}) {
    _reminderLaporanHarian = enabled;
    if (time != null) _reminderTime = time;
    notifyListeners();
    _saveToPreferences();
  }

  void clearCache() {
    _cacheSize = '0 KB';
    notifyListeners();
    _saveToPreferences();
  }

  // ─── ACTIONS: KEAMANAN ───
  /// Verifikasi password saat ini lewat Firebase Authentication
  /// (re-authentication). Tidak ada salinan password di perangkat.
  ///
  /// Mengembalikan `false` bila sesi tidak ada, password kosong, atau
  /// re-authentication gagal — kegagalan tidak pernah dianggap berhasil.
  Future<bool> verifyCurrentPassword(String input) async {
    final password = input.trim();
    if (password.isEmpty) return false;
    try {
      return await _passwordVerifier(password);
    } catch (_) {
      return false;
    }
  }

  /// Ganti password lewat Firebase Authentication.
  ///
  /// Re-authentication dengan password lama terjadi di dalam Firebase; bila
  /// gagal (password salah, sesi habis, offline) hasilnya `false` dan password
  /// lama tetap berlaku. Tidak ada fallback ke penyimpanan lokal.
  Future<bool> changePassword(String oldPassword, String newPassword) async {
    if (oldPassword.trim().isEmpty || newPassword.trim().isEmpty) return false;
    try {
      await _passwordChanger(oldPassword, newPassword);
    } catch (e) {
      // Jangan cetak isi error: pesan SDK bisa memuat detail kredensial.
      debugPrint(
          '[UserProfileProvider] Ganti password gagal: ${e.runtimeType}');
      return false;
    }
    notifyListeners();
    await _saveToPreferences();
    return true;
  }

  /// Logout: keluar dari Firebase Auth + bersihkan profil lokal.
  Future<void> logout() async {
    _hasExplicitAuthMutation = true;
    try {
      await AuthService.signOut();
    } catch (_) {}
    _uid = '';
    _username = '';
    _role = '';
    _namaLengkap = '';
    _companyOrAgency = '';
    _profileImagePath = null;
    // Cache profil per akun TIDAK dihapus: akun yang sama perlu profilnya
    // saat login ulang secara offline. Akun lain tidak dapat membacanya karena
    // kuncinya memuat UID.
    notifyListeners();
  }

  void logoutFromAllOtherDevices() {
    _loginActivities.removeWhere((item) => !item.isCurrent);
    notifyListeners();
  }

  void removeLoginActivity(String id) {
    _loginActivities.removeWhere((item) => item.id == id);
    notifyListeners();
  }
}
