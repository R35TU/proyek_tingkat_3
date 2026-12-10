import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:tata_saka_app/firebase_options.dart';

/// Service autentikasi Firebase (Email/Password).
///
/// Konvensi akun:
/// - Akun demo dibuat sebagai email sintetis: `username@tatasakaconsultant.id`
///   (admin, konsultan, kontraktor1, kontraktor2, dinas) — layar login tetap
///   menerima username tanpa "@", service yang menerjemahkan.
/// - Akun yang dibuat Admin lewat menu "Tambah Akun" memakai email asli.
///
/// Profil & role disimpan di Firestore collection `users` (dokumen id = uid),
/// sehingga Admin dapat mengatur role/status aktif tanpa menyentuh Auth.
///
/// Penghapusan akun memakai paket gratis (tanpa Cloud Functions): Admin hanya
/// menghapus dokumen `users/{uid}`, lalu login akun itu ditolak karena profilnya
/// tidak ada. Akun Firebase Authentication tetap ada dan hanya bisa dihapus
/// manual lewat Firebase Console.
class AuthService {
  AuthService._();

  static const String _emailDomain = 'tatasakaconsultant.id';

  /// Akun demo dinonaktifkan — akun pengguna dikelola melalui menu Admin atau Firebase Auth / Firestore.
  static const List<Map<String, String>> seedAccounts = [];

  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static bool get isFirebaseInitialized {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static User? get currentUser {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      // Firebase belum diinisialisasi (lingkungan test / gagal init) →
      // perlakukan sebagai tidak ada sesi.
      return null;
    }
  }

  /// Mengembalikan user Firebase Auth aktif saat inisialisasi aplikasi,
  /// menunggu hidrasi persistensi auth bila Firebase sudah aktif tetapi
  /// `currentUser` belum langsung terisi (mis. Web IndexedDB).
  static Future<User?> resolveCurrentUser() async {
    if (!isFirebaseInitialized) return null;
    final direct = currentUser;
    if (direct != null) return direct;
    try {
      return await auth
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 2), onTimeout: () => currentUser);
    } catch (_) {
      return currentUser;
    }
  }

  /// Login ke Firebase Auth — menerima EMAIL atau USERNAME.
  /// Jika input tidak mengandung '@', dicari via Firestore 'users' ATAU
  /// dipetakan ke domain sistem (username@tatasakaconsultant.id).
  static Future<UserCredential> signIn(String input, String password) async {
    final clean = input.trim().toLowerCase();
    String targetEmail = clean;

    if (!clean.contains('@')) {
      // 1. Coba cari email dari username di Firestore collection 'users'
      try {
        final snap = await _db
            .collection('users')
            .where('username', isEqualTo: clean)
            .limit(1)
            .get();
        if (snap.docs.isNotEmpty) {
          final docEmail = snap.docs.first.data()['email']?.toString();
          if (docEmail != null && docEmail.contains('@')) {
            targetEmail = docEmail;
          }
        }
      } catch (_) {
        // Query ditolak rules / offline → lanjut ke fallback domain sistem.
      }

      // 2. Fallback: gunakan domain sistem
      if (!targetEmail.contains('@')) {
        targetEmail = '$clean@$_emailDomain';
      }
    }

    return auth.signInWithEmailAndPassword(
      email: targetEmail.trim().toLowerCase(),
      password: password,
    );
  }

  static Future<void> signOut() => auth.signOut();

  /// Ambil profil user dari Firestore. Null jika belum ada / nonaktif.
  static Future<Map<String, dynamic>?> fetchUserDoc(String uid) async {
    final snap = await _db.collection('users').doc(uid).get();
    if (!snap.exists) return null;
    return Map<String, dynamic>.from(snap.data() as Map);
  }

  /// Mock untuk pengujian unit & widget tanpa emulator Firebase.
  @visibleForTesting
  static bool Function(String username, String? excludeUid)? mockIsUsernameTaken;

  /// Memeriksa apakah username sudah digunakan di Firestore collection `users`.
  /// Opsional [excludeUid] untuk mengabaikan akun sendiri saat proses update profil.
  static Future<bool> isUsernameTaken(String username, {String? excludeUid}) async {
    if (mockIsUsernameTaken != null) {
      return mockIsUsernameTaken!(username, excludeUid);
    }
    final clean = username.trim().toLowerCase();
    if (clean.isEmpty) return false;
    try {
      final snap = await _db
          .collection('users')
          .where('username', isEqualTo: clean)
          .get();
      if (excludeUid != null && excludeUid.isNotEmpty) {
        return snap.docs.any((d) => d.id != excludeUid);
      }
      return snap.docs.isNotEmpty;
    } catch (_) {
      // Offline / unit test tanpa mock
      return false;
    }
  }

  /// Buat akun baru ATAS PERINTAH ADMIN tanpa mengganggu sesi admin:
  /// memakai instance Firebase sekunder sementara.
  ///
  /// Memerlukan [username] (identitas login unik) dan [namaLengkap] (identitas personal).
  /// Setelah uid diperoleh, profil ditulis ke Firestore `users`.
  /// Melempar Exception jika username duplikat, atau FirebaseAuthException jika email/password tidak valid.
  static Future<String> createAccount({
    required String username,
    required String namaLengkap,
    required String password,
    required String role,
    required String instansi,
    String? email,
    required bool isActive,
  }) async {
    final cleanUsername = username.trim().toLowerCase();
    final cleanNamaLengkap = namaLengkap.trim();

    if (cleanUsername.isEmpty) {
      throw Exception('Username wajib diisi.');
    }
    if (cleanNamaLengkap.isEmpty) {
      throw Exception('Nama lengkap wajib diisi.');
    }

    final isTaken = await isUsernameTaken(cleanUsername);
    if (isTaken) {
      throw Exception('Username "$cleanUsername" sudah digunakan.');
    }

    final trimmedEmail = email?.trim().toLowerCase();
    final authEmail = (trimmedEmail != null && trimmedEmail.contains('@'))
        ? trimmedEmail
        : '$cleanUsername@$_emailDomain';

    final effectiveInstansi = role.trim().toLowerCase() == 'konsultan'
        ? 'CV. Tata Saka Consultant'
        : instansi.trim();

    final tempAppName = 'provision-${DateTime.now().millisecondsSinceEpoch}';
    final tempApp = await Firebase.initializeApp(
      name: tempAppName,
      options: DefaultFirebaseOptions.currentPlatform,
    );
    try {
      final cred = await FirebaseAuth.instanceFor(app: tempApp)
          .createUserWithEmailAndPassword(
        email: authEmail,
        password: password,
      );
      final uid = cred.user!.uid;
      await _db.collection('users').doc(uid).set({
        'username': cleanUsername,
        'namaLengkap': cleanNamaLengkap,
        'email': authEmail,
        'role': role,
        'companyOrAgency': effectiveInstansi,
        'isActive': isActive,
        'createdAt': DateTime.now().toIso8601String(),
      });
      return uid;
    } finally {
      await tempApp.delete();
    }
  }

  /// Perbarui profil user (role, nama, instansi, status aktif).
  static Future<void> updateUserDoc(String uid, Map<String, dynamic> data) async {
    if (data['role']?.toString().trim().toLowerCase() == 'konsultan') {
      data['companyOrAgency'] = 'CV. Tata Saka Consultant';
    }
    await _db.collection('users').doc(uid).update(data);
  }

  /// Hapus profil akun dari Firestore `users/{uid}` (jalur paket gratis).
  ///
  /// Setelah dokumen ini hilang, login akun tersebut ditolak oleh pemeriksaan
  /// profil di UserProfileProvider walau akun Firebase Authentication masih
  /// ada. Akun Authentication hanya bisa dihapus manual lewat Firebase Console
  /// → Authentication, karena client SDK tidak boleh menghapus akun pengguna
  /// lain dan Admin SDK memerlukan paket Blaze.
  static Future<void> deleteUserDoc(String uid) async {
    await _db.collection('users').doc(uid).delete();
  }

  /// Verifikasi password pengguna aktif dengan re-authentication Firebase.
  ///
  /// Ini satu-satunya cara aplikasi memeriksa password: tidak ada salinan
  /// password di SharedPreferences. `false` berarti verifikasi gagal (password
  /// salah, sesi tidak ada, atau jaringan bermasalah) — bukan berhasil.
  static Future<bool> verifyPassword(String password) async {
    if (password.isEmpty) return false;
    final user = auth.currentUser;
    if (user == null || user.email == null) return false;
    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(cred);
      return true;
    } catch (_) {
      // Jangan cetak pesan error / kredensial ke log.
      return false;
    }
  }

  /// Ganti password akun yang sedang login (perlu verifikasi password lama).
  ///
  /// Melempar error bila re-authentication atau pembaruan password gagal;
  /// pemanggil harus memperlakukan error sebagai kegagalan, bukan sukses.
  static Future<void> changePassword(String oldPassword, String newPassword) async {
    final user = auth.currentUser;
    if (user == null || user.email == null) {
      throw FirebaseAuthException(
        code: 'no-user',
        message: 'Tidak ada sesi login aktif.',
      );
    }
    final cred = EmailAuthProvider.credential(
      email: user.email!,
      password: oldPassword,
    );
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  }

  /// Akun demo dinonaktifkan — akun pengguna dikelola melalui menu Admin atau Firebase Console.
  static Future<void> ensureSeededAccounts() async {
    return;
  }
}
