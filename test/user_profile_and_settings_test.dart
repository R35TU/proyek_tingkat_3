import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/screens/edit_profil_screen.dart';
import 'package:tata_saka_app/screens/keamanan_screen.dart';
import 'package:tata_saka_app/screens/pengaturan_screen.dart';
import 'package:tata_saka_app/screens/setting_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const konsultanUser = RegisteredUser(
    username: 'konsultan',
    password: 'password123',
    role: 'Konsultan',
    namaLengkap: 'CV. Tata Saka Consultant',
    companyOrAgency: 'CV. Tata Saka Consultant',
  );

  group('UserProfileProvider Unit Tests', () {
    test('Initial profile starts unauthenticated & empty, and loginAs populates authenticated Konsultan credentials', () async {
      final provider = UserProfileProvider();
      expect(provider.isAuthenticated, isFalse);
      expect(provider.namaLengkap, isEmpty);
      expect(provider.username, isEmpty);
      expect(provider.role, isEmpty);
      expect(provider.profileImagePath, isNull);
      expect(provider.cacheSize, '0 KB');
      expect(provider.loginActivities, isEmpty);

      provider.loginAs(konsultanUser);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.namaLengkap, 'CV. Tata Saka Consultant');
      expect(provider.username, 'konsultan');
      expect(provider.role, 'Konsultan');
      expect(provider.profileImagePath, isNull);
      // Password tidak lagi disimpan lokal: tanpa sesi Firebase verifikasi gagal.
      expect(await provider.verifyCurrentPassword('password123'), isFalse);
    });

    test('Updating namaLengkap works and preserves username & role', () async {
      final provider = UserProfileProvider()..loginAs(konsultanUser);
      provider.updateNamaLengkap('CV. Tata Saka Konsultan Utama');
      expect(provider.namaLengkap, 'CV. Tata Saka Konsultan Utama');
      expect(provider.username, 'konsultan');
      expect(provider.role, 'Konsultan');
    });

    test('Updating theme and language updates preferences', () async {
      final provider = UserProfileProvider();
      provider.updateTheme('Gelap');
      expect(provider.themeMode, 'Gelap');
      expect(provider.flutterThemeMode, ThemeMode.dark);

      provider.updateTheme('Mengikuti Sistem');
      expect(provider.flutterThemeMode, ThemeMode.system);

      provider.updateLanguage('English');
      expect(provider.language, 'English');
    });

    test('Notification toggles update correctly', () async {
      final provider = UserProfileProvider();
      provider.setNotifikasiPush(false);
      provider.setEmailNotifikasi(false);
      provider.setNotifikasiProyek(false);
      provider.setNotifikasiLaporan(false);

      expect(provider.notifikasiPush, isFalse);
      expect(provider.emailNotifikasi, isFalse);
      expect(provider.notifikasiProyek, isFalse);
      expect(provider.notifikasiLaporan, isFalse);
    });

    test('Changing password uses Firebase re-authentication and stores no password locally', () async {
      String? seenOld;
      String? seenNew;
      final provider = UserProfileProvider(
        passwordVerifier: (p) async => p == 'password123',
        passwordChanger: (oldP, newP) async {
          seenOld = oldP;
          seenNew = newP;
          if (oldP != 'password123') {
            throw StateError('re-authentication gagal');
          }
        },
      )..loginAs(konsultanUser, uid: 'uid-konsultan-1');

      final failed = await provider.changePassword('wrongpass', 'NewPass123!');
      expect(failed, isFalse);
      expect(seenOld, 'wrongpass');
      expect(await provider.verifyCurrentPassword('password123'), isTrue);

      final success = await provider.changePassword('password123', 'Secret2026#');
      expect(success, isTrue);
      expect(seenNew, 'Secret2026#');

      final prefs = await SharedPreferences.getInstance();
      // Profil kini disimpan pada kunci milik akun, bukan kunci bersama.
      expect(prefs.getString(UserProfileProvider.legacyPrefProfileKey), isNull);
      final raw = prefs.getString(
            UserProfileProvider.profileKeyForUid('uid-konsultan-1'),
          ) ??
          '';
      expect(raw.contains('currentPassword'), isFalse);
      expect(raw.contains('Secret2026#'), isFalse);
      // Field profil lain tetap tersimpan.
      expect(raw.contains('konsultan'), isTrue);
    });

    test('Clearing cache resets cache size to 0 KB', () async {
      final provider = UserProfileProvider();
      expect(provider.cacheSize, '0 KB');
      provider.clearCache();
      expect(provider.cacheSize, '0 KB');
    });

    test('Logout from all other devices handles empty sessions safely without dummy data', () async {
      final provider = UserProfileProvider();
      expect(provider.loginActivities, isEmpty);
      provider.logoutFromAllOtherDevices();
      expect(provider.loginActivities, isEmpty);
    });

    test('Enforced auth tanpa sesi Firebase tidak membaca profil tersimpan',
        () async {
      SharedPreferences.setMockInitialValues({
        'user_profile_data': jsonEncode({
          'uid': 'uid-dinas-old',
          'username': 'dinas_pupr',
          'role': 'Dinas',
          'namaLengkap': 'Dinas PUPR',
          'companyOrAgency': 'Dinas PUPR Kab. Purbalingga',
        }),
      });

      final provider = UserProfileProvider(
        authSessionResolver: () async => (enforceAuth: true, uid: null),
      );
      while (!provider.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(provider.isAuthenticated, isFalse);
      expect(provider.username, isEmpty);
      // Data lama tidak dibaca dan tidak dihapus: migrasi yang memindahkannya.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('user_profile_data'), isNotNull);
    });

    test(
        'Enforced auth with another UID does not read the other account profile',
        () async {
      SharedPreferences.setMockInitialValues({
        UserProfileProvider.profileKeyForUid('uid-dinas-old'): jsonEncode({
          'uid': 'uid-dinas-old',
          'username': 'dinas_pupr',
          'role': 'Dinas',
          'namaLengkap': 'Dinas PUPR',
          'companyOrAgency': 'Dinas PUPR Kab. Purbalingga',
        }),
      });

      final provider = UserProfileProvider(
        authSessionResolver: () async =>
            (enforceAuth: true, uid: 'uid-konsultan-new'),
      );
      while (!provider.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(provider.isAuthenticated, isFalse);
      expect(provider.username, isEmpty);
      expect(provider.role, isEmpty);
      // Profil akun lain tetap tersimpan untuk akun pemiliknya.
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(UserProfileProvider.profileKeyForUid('uid-dinas-old')),
        isNotNull,
      );
    });

    test('Enforced auth restores cached profile when UID matches active Firebase Auth session', () async {
      SharedPreferences.setMockInitialValues({
        UserProfileProvider.profileKeyForUid('uid-konsultan-1'): jsonEncode({
          'uid': 'uid-konsultan-1',
          'username': 'konsultan1',
          'role': 'Konsultan',
          'namaLengkap': 'Konsultan Uji',
          'companyOrAgency': 'CV. Tata Saka Consultant',
        }),
      });

      final provider = UserProfileProvider(
        authSessionResolver: () async => (enforceAuth: true, uid: 'uid-konsultan-1'),
      );
      while (!provider.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(provider.isAuthenticated, isTrue);
      expect(provider.uid, 'uid-konsultan-1');
      expect(provider.username, 'konsultan1');
      expect(provider.role, 'Konsultan');
    });
  });

  group('Page Akun & Settings Widget Tests', () {
    Widget buildTestApp(Widget child, {UserProfileProvider? userProf, ContractProvider? contractProv}) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => userProf ?? UserProfileProvider()),
          ChangeNotifierProvider(create: (_) => contractProv ?? ContractProvider()),
        ],
        child: MaterialApp(
          home: child,
        ),
      );
    }

    testWidgets('SettingScreen (Akun) renders Profile, Proyek Terkait, and Menu Lainnya', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final userProf = UserProfileProvider()..loginAs(konsultanUser);
      final contractProv = ContractProvider();
      await contractProv.addContract(
        ContractModel(
          id: 'ktr-akun-test-1',
          namaKontrak: 'PAKET PENGAWASAN RUAS UJI',
          jenisKegiatan: 'Pengawasan Teknis',
          nomorSpk: 'SPK-01',
          tglMulaiSpk: '20 April 2026',
          nomorSpmk: 'SPMK-01',
          tglMulaiSpmk: '20 April 2026',
          tglSelesaiSpmk: '18 Juli 2026',
          hariKalender: 90,
          nilaiKontrak: 'Rp 250.000.000,00',
          instansiDinas: ['DPU-PR'],
          sumberDana: 'APBD',
          deskripsi: 'Kontrak terkait uji tampilan Akun',
          kegiatans: [],
        ),
      );

      await tester.pumpWidget(
        buildTestApp(
          const SettingScreen(),
          userProf: userProf,
          contractProv: contractProv,
        ),
      );
      await tester.pumpAndSettle();

      // Pada layout Web Desktop (>= 900px), terdapat menu sidebar 'Akun' & judul header 'Akun'
      final sidebarAkun = find.byKey(const ValueKey('sidebar_akun'));
      expect(sidebarAkun, findsOneWidget);
      expect(find.descendant(of: sidebarAkun, matching: find.text('Akun')), findsOneWidget);
      expect(find.text('Akun'), findsNWidgets(2));

      expect(find.text('CV. Tata Saka Consultant'), findsWidgets);
      expect(find.text('konsultan'), findsOneWidget);
      expect(find.text('Konsultan'), findsWidgets);

      // Proyek Terkait
      expect(find.text('Proyek Terkait'), findsOneWidget);
      expect(find.textContaining('PAKET PENGAWASAN RUAS UJI'), findsOneWidget);

      // Menu Lainnya
      expect(find.text('Pengaturan'), findsOneWidget);
      expect(find.text('Keamanan'), findsOneWidget);
      expect(find.text('Bantuan & FAQ'), findsOneWidget);
      expect(find.text('Keluar'), findsOneWidget);
    });

    testWidgets('EditProfilScreen renders editable Nama Lengkap and disabled Username & Role', (tester) async {
      final userProf = UserProfileProvider()..loginAs(konsultanUser);
      await tester.pumpWidget(buildTestApp(const EditProfilScreen(), userProf: userProf));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profil'), findsOneWidget);
      expect(find.text('Tap untuk ganti foto'), findsOneWidget);
      expect(find.text('Informasi Profil'), findsOneWidget);

      // Cari TextFormField untuk Nama Lengkap dan ubah
      final nameFields = find.widgetWithText(TextFormField, 'CV. Tata Saka Consultant');
      expect(nameFields, findsOneWidget);

      await tester.enterText(nameFields, 'CV. Tata Saka Perubahan');
      await tester.pumpAndSettle();

      // Klik tombol Simpan Profil di kanan atas
      final saveBtn = find.byIcon(Icons.save_rounded);
      expect(saveBtn, findsOneWidget);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(userProf.namaLengkap, 'CV. Tata Saka Perubahan');
      expect(userProf.username, 'konsultan');
      expect(userProf.role, 'Konsultan');
    });

    testWidgets('PengaturanScreen renders preferences and keeps placeholder features disabled', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final userProf = UserProfileProvider();
      final initialNotifPush = userProf.notifikasiPush;
      final initialReminderTime = userProf.reminderTime;
      final initialCacheSize = userProf.cacheSize;

      await tester.pumpWidget(buildTestApp(const PengaturanScreen(), userProf: userProf));
      await tester.pumpAndSettle();

      expect(find.text('Pengaturan'), findsOneWidget);
      expect(find.text('Preferensi Aplikasi'), findsOneWidget);
      expect(find.text('Tema Aplikasi'), findsOneWidget);
      expect(find.text('Bahasa'), findsOneWidget);

      // Fitur Notifikasi dan Lainnya tetap tampil dengan status Belum tersedia
      expect(find.text('Notifikasi Push'), findsOneWidget);
      expect(find.text('Email Notifikasi'), findsOneWidget);
      expect(find.text('Notifikasi Proyek'), findsOneWidget);
      expect(find.text('Notifikasi Laporan'), findsOneWidget);
      expect(find.text('Reminder Laporan Harian'), findsOneWidget);
      expect(find.text('Backup Data'), findsOneWidget);
      expect(find.text('Bersihkan Cache'), findsOneWidget);
      expect(find.text('Belum tersedia'), findsNWidgets(7));

      // Seluruh Switch notifikasi harus dalam kondisi disabled
      final switches = tester.widgetList<Switch>(find.byType(Switch)).toList();
      expect(switches.length, 4);
      for (final s in switches) {
        expect(s.value, isFalse);
        expect(s.onChanged, isNull);
      }

      // Ketuk setiap fitur disabled -> tampil SnackBar tanpa membuka dialog/picker/ubah state
      for (final label in [
        'Notifikasi Push',
        'Reminder Laporan Harian',
        'Backup Data',
        'Bersihkan Cache',
      ]) {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pump();
        expect(find.text('Fitur ini belum tersedia.'), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(TimePickerDialog), findsNothing);
      }

      expect(userProf.notifikasiPush, initialNotifPush);
      expect(userProf.reminderTime, initialReminderTime);
      expect(userProf.cacheSize, initialCacheSize);
    });

    testWidgets('KeamananScreen validates password criteria in real-time', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final userProf = UserProfileProvider(
        passwordVerifier: (p) async => p == 'password123',
        passwordChanger: (oldP, newP) async {
          if (oldP != 'password123') throw StateError('re-authentication gagal');
        },
      )..loginAs(konsultanUser);
      await tester.pumpWidget(buildTestApp(const KeamananScreen(), userProf: userProf));
      await tester.pumpAndSettle();

      expect(find.text('Keamanan'), findsOneWidget);
      expect(find.text('Ubah Password'), findsOneWidget);
      expect(find.text('Syarat Password'), findsOneWidget);
      expect(find.text('Minimal 8 Karakter'), findsOneWidget);
      expect(find.text('Mengandung huruf besar dan kecil'), findsOneWidget);
      expect(find.text('Mengandung angka'), findsOneWidget);
      expect(find.text('Mengandung simbol'), findsOneWidget);

      // Aktivitas Login Terakhir tampil dalam status disabled / Belum tersedia
      expect(find.text('Aktivitas Login Terakhir'), findsOneWidget);
      expect(find.text('iPhone 11'), findsNothing);
      expect(find.text('Lihat Semua Aktivitas'), findsOneWidget);
      expect(find.text('Belum tersedia'), findsNWidgets(2));
      expect(find.text('Keluar Dari Semua Perangkat'), findsOneWidget);

      // Ketuk Lihat Semua Aktivitas -> tampil SnackBar, tidak buka bottom sheet
      await tester.ensureVisible(find.text('Lihat Semua Aktivitas'));
      await tester.tap(find.text('Lihat Semua Aktivitas'));
      await tester.pump();
      expect(find.text('Fitur ini belum tersedia.'), findsOneWidget);
      expect(find.text('Semua Aktivitas Login'), findsNothing);

      // Input password
      final currentPassField = find.widgetWithText(TextFormField, 'Masukkan password saat ini');
      final newPassField = find.widgetWithText(TextFormField, 'Masukkan password baru');
      final confirmPassField = find.widgetWithText(TextFormField, 'Masukkan kembali password baru');

      await tester.enterText(currentPassField, 'password123');
      await tester.enterText(newPassField, 'SuperKuat2026!');
      await tester.enterText(confirmPassField, 'SuperKuat2026!');
      await tester.pumpAndSettle();

      // Tunggu SnackBar "Fitur ini belum tersedia." selesai agar SnackBar
      // hasil ubah password tidak antre di belakangnya.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Simpan password
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Simpan Password'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Password'));
      await tester.pumpAndSettle();

      expect(find.text('Password berhasil diperbarui.'), findsOneWidget);
    });

    testWidgets('KeamananScreen menolak password salah lewat re-authentication gagal',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final userProf = UserProfileProvider(
        passwordVerifier: (p) async => p == 'password123',
        passwordChanger: (oldP, newP) async {
          if (oldP != 'password123') throw StateError('re-authentication gagal');
        },
      )..loginAs(konsultanUser);
      await tester.pumpWidget(buildTestApp(const KeamananScreen(), userProf: userProf));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Masukkan password saat ini'),
        'salah-sekali',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Masukkan password baru'),
        'SuperKuat2026!',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Masukkan kembali password baru'),
        'SuperKuat2026!',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Password'));
      await tester.pumpAndSettle();

      expect(find.text('Password berhasil diperbarui.'), findsNothing);
      expect(
        find.textContaining('Password gagal diubah'),
        findsOneWidget,
      );
    });
  });
}
