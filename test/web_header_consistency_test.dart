import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/screens/edit_profil_screen.dart';
import 'package:tata_saka_app/screens/keamanan_screen.dart';
import 'package:tata_saka_app/screens/kontrak_screen.dart';
import 'package:tata_saka_app/screens/pengaturan_screen.dart';
import 'package:tata_saka_app/screens/setting_screen.dart';
import 'package:tata_saka_app/screens/timeline_screen.dart';
import 'package:tata_saka_app/widgets/floating_glass_bottom_nav.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  UserProfileProvider makeKonsultanProfile({String themeMode = 'Terang'}) {
    final prof = UserProfileProvider()
      ..loginAs(
        const RegisteredUser(
          username: 'konsultan',
          password: 'password123',
          role: 'Konsultan',
          namaLengkap: 'Konsultant TESTING',
          companyOrAgency: 'CV. Tata Saka Consultant',
        ),
      );
    prof.setThemeMode(themeMode);
    return prof;
  }

  ContractModel makeSampleContract() {
    return ContractModel(
      id: 'c-hdr-01',
      namaKontrak: 'Pemeliharaan Berkala Jalan Kutasari - Beji',
      jenisKegiatan: 'Pengawasan Teknis',
      instansiDinas: ['DPU-PR Kab. Purbalingga'],
      nilaiKontrak: 'Rp 1.500.000.000,00',
      hariKalender: 90,
      tglMulaiSpk: '01 Juli 2026',
      nomorSpk: '001/SPK/2026',
      nomorSpmk: '001/SPMK/2026',
      tglMulaiSpmk: '01 Juli 2026',
      tglSelesaiSpmk: '28 September 2026',
      sumberDana: 'APBD',
      deskripsi: 'Paket uji konsistensi header web',
      strukturOrganisasi: const {'siteEngineer': 'Ir. Uji Engineer'},
      kegiatans: [
        {
          'namaKegiatan': 'Ruas Jalan Kutasari - Beji',
          'lokasi': 'Purbalingga',
          'kontraktor': 'PT. SAMBAS WIJAYA',
          'konsultanPengawas': 'CV. TATA SAKA CONSULTANT',
          'penggunaAnggaran': 'Kepala Dinas',
          'rkkDivisiList': [
            {
              'namaDivisi': 'Divisi 1',
              'items': [
                {
                  'no': '1.1',
                  'uraian': 'Mobilisasi',
                  'satuan': 'Ls',
                  'volumeKontrak': 1.0,
                  'hargaSatuan': 10000000.0,
                  'jumlahHarga': 10000000.0,
                  'bobot': 100.0,
                },
              ],
            },
          ],
          'addendums': [],
          'folders': [],
          'laporanHarian': [],
          'laporanMingguan': [],
          'laporanBulanan': [],
        },
      ],
    );
  }

  Widget buildRoutedApp({
    required UserProfileProvider userProf,
    required GoRouter router,
    ContractProvider? contractProv,
    TimelineProvider? timelineProv,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<UserProfileProvider>.value(value: userProf),
        ChangeNotifierProvider<ContractProvider>.value(
          value: contractProv ?? ContractProvider(),
        ),
        ChangeNotifierProvider<TimelineProvider>.value(
          value: timelineProv ?? TimelineProvider(),
        ),
      ],
      child: MaterialApp.router(
        title: 'SAKA-REP',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: userProf.flutterThemeMode,
        routerConfig: router,
      ),
    );
  }

  group('Web Desktop Header & Page Layout Consistency', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      resetShellRouteHistory();
      WebDashboardLayout.isSidebarOpen.value = true;
    });

    testWidgets(
      '1. All primary & nested Web routes render single Global Header (no duplicate AppBar or double back button)',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final userProf = makeKonsultanProfile();
        final contractProv = ContractProvider(uidProvider: () => 'test-uid');
        await contractProv.addContract(makeSampleContract());

        final router = createAppRouter(userProf, initialLocation: '/dashboard');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildRoutedApp(
            userProf: userProf,
            router: router,
            contractProv: contractProv,
          ),
        );
        await tester.pumpAndSettle();

        // 1) Dashboard: single Global Header, no back button
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsNothing);

        // 2) Kontrak: single AppBar ('Daftar Kontrak'), 0 back buttons, search & add button aligned
        router.go('/kontrak');
        await tester.pumpAndSettle();
        expect(find.byType(KontrakScreen), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsNothing);
        expect(find.text('Daftar Kontrak'), findsOneWidget);
        expect(find.text('Tambah Kontrak Baru'), findsOneWidget);

        // 3) Detail Kontrak (nested): single AppBar, single back button, contract header + tabs inside body
        router.go('/kontrak/c-hdr-01');
        await tester.pumpAndSettle();
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(find.text('Umum'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(TabBar),
            matching: find.text('Administrasi'),
          ),
          findsOneWidget,
        );

        // 3b) Detail Kegiatan (nested): single AppBar, single back button
        router.go('/kontrak/c-hdr-01/kegiatan/0');
        await tester.pumpAndSettle();
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(find.text('Detail Kegiatan'), findsOneWidget);

        // 4) Buat Laporan Harian (nested): single AppBar, single back button, aligned form header + Simpan
        router.go('/laporan/harian');
        await tester.pumpAndSettle();
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(find.text('Buat Laporan Harian'), findsOneWidget);
        expect(find.text('Form Buku Harian Standar'), findsOneWidget);
        expect(find.text('Simpan'), findsOneWidget);

        // 5) Timeline & Histori: single AppBar, no duplicate 'Kronologi Proyek' AppBar
        router.go('/timeline');
        await tester.pumpAndSettle();
        expect(find.byType(TimelineScreen), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.text('Kronologi Proyek'), findsNothing);
        expect(find.textContaining('Aktivitas'), findsWidgets);

        // 6) Akun: single AppBar, single 'Akun' title (no nested bar), 'Edit Profil' inside hero card
        router.go('/akun');
        await tester.pumpAndSettle();
        expect(find.byType(SettingScreen), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(SettingScreen),
            matching: find.text('Edit Profil'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(SettingScreen),
            matching: find.text('Akun'),
          ),
          findsNothing,
        );

        // 7) Pengaturan (nested): single AppBar, single back button, single 'Pengaturan' title
        router.go('/akun/pengaturan');
        await tester.pumpAndSettle();
        expect(find.byType(PengaturanScreen), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Pengaturan'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(PengaturanScreen),
            matching: find.text('Pengaturan'),
          ),
          findsNothing,
        );

        // 8) Keamanan & Sandi (nested): single AppBar, single back button
        router.go('/akun/keamanan');
        await tester.pumpAndSettle();
        expect(find.byType(KeamananScreen), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(find.text('Keamanan & Sandi'), findsWidgets);

        // 9) Edit Profil (nested): single AppBar, single back button, single 'Simpan Profil' action
        router.go('/akun/profil');
        await tester.pumpAndSettle();
        expect(find.byType(EditProfilScreen), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(find.text('Simpan Profil'), findsOneWidget);

        // 10) Panduan & FAQ (single role inside shell): single AppBar
        router.go('/panduan');
        await tester.pumpAndSettle();
        expect(find.byType(AppBar), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '2. RKK, Addendum, Dark Mode, Collapsed Sidebar, and Responsive Desktop Widths have zero overflow & single AppBar',
      (tester) async {
        final widths = [
          const Size(960, 768),
          const Size(1280, 800),
          const Size(1440, 900),
        ];

        for (final size in widths) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final isNarrow = size.width < 1000;
          WebDashboardLayout.isSidebarOpen.value = !isNarrow;

          final userProf = makeKonsultanProfile(
            themeMode: isNarrow ? 'Gelap' : 'Terang',
          );
          final contractProv = ContractProvider(uidProvider: () => 'test-uid');
          await contractProv.addContract(makeSampleContract());

          final router = createAppRouter(userProf, initialLocation: '/kontrak/c-hdr-01/kegiatan/0/rkk');
          await tester.pumpWidget(
            buildRoutedApp(
              userProf: userProf,
              router: router,
              contractProv: contractProv,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(AppBar), findsOneWidget);
          expect(find.byIcon(Icons.arrow_back), findsOneWidget);
          expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);
          expect(find.text('Rincian Kuantitas Kontrak'), findsOneWidget);

          router.go('/kontrak/c-hdr-01/kegiatan/0/addendum');
          await tester.pumpAndSettle();
          expect(find.byType(AppBar), findsOneWidget);
          expect(find.byIcon(Icons.arrow_back), findsOneWidget);
          expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);
          expect(find.text('Addendum & Perhitungan Tambah Kurang'), findsOneWidget);

          router.go('/akun/pengaturan');
          await tester.pumpAndSettle();
          expect(find.byType(AppBar), findsOneWidget);
          expect(find.byIcon(Icons.arrow_back), findsOneWidget);

          expect(tester.takeException(), isNull);
          router.dispose();
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      '3. Mobile (< 900px) Android layout & AppBars remain completely untouched',
      (tester) async {
        tester.view.physicalSize = const Size(400, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final userProf = makeKonsultanProfile();
        final router = createAppRouter(userProf, initialLocation: '/dashboard');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildRoutedApp(userProf: userProf, router: router),
        );
        await tester.pumpAndSettle();

        expect(find.byType(WebDashboardLayout), findsNothing);
        expect(find.byType(SakaFloatingGlassBottomNav), findsOneWidget);

        // Mobile Kontrak preserves its mobile AppBar + Back button + 'Daftar Kontrak'
        router.go('/kontrak');
        await tester.pumpAndSettle();
        expect(find.byType(KontrakScreen), findsOneWidget);
        expect(find.byType(WebDashboardLayout), findsNothing);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(find.text('Daftar Kontrak'), findsOneWidget);

        // Mobile Timeline preserves its mobile AppBar + 'Kronologi Proyek' + count badge
        router.go('/timeline');
        await tester.pumpAndSettle();
        expect(find.byType(TimelineScreen), findsOneWidget);
        expect(find.text('Kronologi Proyek'), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);

        // Mobile Pengaturan preserves its mobile AppBar
        router.push('/akun/pengaturan');
        await tester.pumpAndSettle();
        expect(find.byType(PengaturanScreen), findsOneWidget);
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
        expect(find.text('Pengaturan'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
