import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/screens/buat_laporan_screen.dart';
import 'package:tata_saka_app/screens/dashboard_screen.dart';
import 'package:tata_saka_app/screens/detail_kegiatan_screen.dart';
import 'package:tata_saka_app/screens/laporan_screen.dart';
import 'package:tata_saka_app/screens/login_screen.dart';
import 'package:tata_saka_app/screens/tambah_kontrak_screen.dart';
import 'package:tata_saka_app/utils/role_access.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const konsultanRole = 'Konsultan';
  const kontraktorRole = 'Kontraktor';
  const dinasRole = 'Dinas';

  group('RoleAccess — matriks Kontraktor', () {
    test('Kontraktor tidak boleh membuka halaman pelaporan', () {
      for (final path in [
        '/laporan',
        '/laporan/harian',
        '/laporan/data',
        '/laporan/data/kontrak1/0',
        '/laporan/mingguan',
        '/laporan/bulanan',
      ]) {
        expect(RoleAccess.canAccess(kontraktorRole, path), isFalse,
            reason: '$path harus ditolak untuk Kontraktor');
      }
    });

    test('Kontraktor tidak boleh membuka halaman kontrak', () {
      for (final path in [
        '/kontrak',
        '/kontrak/kontrak1',
        '/kontrak/tambah',
        '/kontrak/kontrak1/edit',
      ]) {
        expect(RoleAccess.canAccess(kontraktorRole, path), isFalse,
            reason: '$path harus ditolak untuk Kontraktor');
      }
    });

    test('Kontraktor tidak boleh membuka sub-halaman laporan/RKK kegiatan', () {
      for (final path in [
        '/kegiatan/kontrak1/0/laporan',
        '/kegiatan/kontrak1/0/rkk',
        '/kegiatan/kontrak1/0/addendum',
      ]) {
        expect(RoleAccess.canAccess(kontraktorRole, path), isFalse,
            reason: '$path harus ditolak untuk Kontraktor');
      }
    });

    test('Menu Kontraktor tetap boleh dibuka', () {
      for (final path in [
        '/dashboard',
        '/kegiatan',
        '/kegiatan/kontrak1',
        '/kegiatan/kontrak1/0',
        '/timeline',
        '/akun',
        '/akun/profil',
        '/akun/pengaturan',
        '/akun/keamanan',
        '/panduan',
      ]) {
        expect(RoleAccess.canAccess(kontraktorRole, path), isTrue,
            reason: '$path harus tetap boleh untuk Kontraktor');
      }
    });
  });

  group('RoleAccess — matriks Dinas', () {
    test('Dinas tidak boleh membuka halaman pembuatan/pengubahan', () {
      for (final path in [
        '/laporan/harian',
        '/kontrak/tambah',
        '/kontrak/kontrak1/edit',
        '/kontrak/kontrak1/kegiatan/0/rkk',
        '/kontrak/kontrak1/kegiatan/0/addendum',
        '/kegiatan/kontrak1/0/rkk',
        '/kegiatan/kontrak1/0/addendum',
      ]) {
        expect(RoleAccess.canAccess(dinasRole, path), isFalse,
            reason: '$path harus ditolak untuk Dinas');
      }
    });

    test('Dinas tetap boleh melihat data kontrak, kegiatan, dan laporan', () {
      for (final path in [
        '/dashboard',
        '/kontrak',
        '/kontrak/kontrak1',
        '/kontrak/kontrak1/kegiatan/0',
        '/kegiatan',
        '/kegiatan/kontrak1/0',
        '/laporan',
        '/laporan/data',
        '/laporan/data/kontrak1/0',
        '/laporan/mingguan',
        '/laporan/bulanan',
        '/timeline',
        '/akun/keamanan',
        '/panduan',
      ]) {
        expect(RoleAccess.canAccess(dinasRole, path), isTrue,
            reason: '$path harus tetap boleh untuk Dinas');
      }
    });
  });

  group('RoleAccess — peran lain tidak berubah', () {
    test('Konsultan tetap boleh membuka semua halaman aplikasi', () {
      for (final path in [
        '/dashboard',
        '/kontrak',
        '/kontrak/tambah',
        '/kontrak/kontrak1/edit',
        '/kontrak/kontrak1/kegiatan/0/rkk',
        '/laporan',
        '/laporan/harian',
        '/laporan/data/kontrak1/0',
        '/laporan/mingguan',
        '/laporan/bulanan',
      ]) {
        expect(RoleAccess.canAccess(konsultanRole, path), isTrue,
            reason: '$path harus tetap boleh untuk Konsultan');
      }
    });

    test('Peran Eksternal dan Admin tidak dibatasi oleh matriks ini', () {
      expect(RoleAccess.canAccess('Eksternal', '/laporan/harian'), isTrue);
      expect(RoleAccess.canAccess('Admin', '/laporan/harian'), isTrue);
    });

    test('Query string dan garis miring di akhir tidak mengubah hasil', () {
      expect(RoleAccess.canAccess(kontraktorRole, '/laporan/data?tab=1'),
          isFalse);
      expect(RoleAccess.canAccess(dinasRole, '/laporan/harian/'), isFalse);
    });
  });

  group('Router guard — akses langsung lewat URL', () {
    Widget buildApp(UserProfileProvider userProf, GoRouter router) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<UserProfileProvider>.value(value: userProf),
          ChangeNotifierProvider<ContractProvider>(
              create: (_) => ContractProvider()),
          ChangeNotifierProvider<TimelineProvider>(
              create: (_) => TimelineProvider()),
        ],
        child: MaterialApp.router(routerConfig: router),
      );
    }

    Future<UserProfileProvider> profileFor(
      WidgetTester tester,
      String username,
      String role,
    ) async {
      SharedPreferences.setMockInitialValues({
        'user_profile_data': jsonEncode({
          'uid': 'u-$username',
          'username': username,
          'role': role,
          'namaLengkap': 'Akun $username',
          'companyOrAgency': 'Instansi $username',
        }),
      });
      final userProf = UserProfileProvider();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      return userProf;
    }

    testWidgets('Kontraktor yang mengetik URL /laporan diarahkan ke Dashboard',
        (tester) async {
      final userProf = await profileFor(tester, 'kontraktor', kontraktorRole);
      final router = createAppRouter(userProf, initialLocation: '/laporan');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/dashboard');
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(LaporanScreen), findsNothing);
    });

    testWidgets('Kontraktor yang mengetik URL /kontrak diarahkan ke Dashboard',
        (tester) async {
      final userProf = await profileFor(tester, 'kontraktor', kontraktorRole);
      final router = createAppRouter(userProf, initialLocation: '/kontrak');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/dashboard');
    });

    testWidgets('Kontraktor tidak bisa membuka /laporan/harian lewat URL',
        (tester) async {
      final userProf = await profileFor(tester, 'kontraktor', kontraktorRole);
      final router =
          createAppRouter(userProf, initialLocation: '/laporan/harian');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/dashboard');
      expect(find.byType(BuatLaporanScreen), findsNothing);
    });

    testWidgets('Dinas tidak bisa membuka /laporan/harian lewat URL',
        (tester) async {
      final userProf = await profileFor(tester, 'dinas', dinasRole);
      final router =
          createAppRouter(userProf, initialLocation: '/laporan/harian');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/dashboard');
      expect(find.byType(BuatLaporanScreen), findsNothing);
    });

    testWidgets('Dinas tidak bisa membuka /kontrak/tambah lewat URL',
        (tester) async {
      final userProf = await profileFor(tester, 'dinas', dinasRole);
      final router =
          createAppRouter(userProf, initialLocation: '/kontrak/tambah');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/dashboard');
      expect(find.byType(TambahKontrakScreen), findsNothing);
    });

    testWidgets('Dinas tetap bisa membuka /laporan (lihat saja)',
        (tester) async {
      final userProf = await profileFor(tester, 'dinas', dinasRole);
      final router = createAppRouter(userProf, initialLocation: '/laporan');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/laporan');
      expect(find.byType(LaporanScreen), findsOneWidget);
    });

    testWidgets('Konsultan tetap bisa membuka /laporan/harian',
        (tester) async {
      final userProf = await profileFor(tester, 'konsultan', konsultanRole);
      final router =
          createAppRouter(userProf, initialLocation: '/laporan/harian');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/laporan/harian');
      expect(find.byType(BuatLaporanScreen), findsOneWidget);
    });

    testWidgets('Konsultan tetap bisa membuka /kontrak/tambah',
        (tester) async {
      final userProf = await profileFor(tester, 'konsultan', konsultanRole);
      final router =
          createAppRouter(userProf, initialLocation: '/kontrak/tambah');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, '/kontrak/tambah');
      expect(find.byType(TambahKontrakScreen), findsOneWidget);
    });

    testWidgets('Belum login tetap diarahkan ke LoginScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final userProf = UserProfileProvider();
      final router = createAppRouter(userProf, initialLocation: '/laporan');
      addTearDown(router.dispose);

      await tester.pumpWidget(buildApp(userProf, router));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/login');
    });
  });

  group('DetailKegiatanScreen — kartu RKK sesuai RoleAccess (Web & Mobile)', () {
    ContractModel buildContractWithRkkAndAddendum() {
      final rkkDivisi = [
        {
          'kodeDivisi': 'DIV 1',
          'namaDivisi': 'Umum',
          'items': [
            {
              'nomorMataPembayaran': '1.2',
              'uraianPekerjaan': 'Mobilisasi',
              'satuan': 'Ls',
              'volume': 1.0,
              'hargaSatuan': 1000000.0,
              'totalHarga': 1000000.0,
              'nilaiBobot': 100.0,
            },
          ],
        },
      ];
      return ContractModel(
        id: 'kontrak-rkk-01',
        jenisKegiatan: 'Pengawasan Teknis',
        namaKontrak: 'Paket Uji RKK',
        nomorSpk: '001/SPK/2026',
        tglMulaiSpk: '01 Juli 2026',
        nomorSpmk: '001/SPMK/2026',
        tglMulaiSpmk: '01 Juli 2026',
        tglSelesaiSpmk: '31 Oktober 2026',
        hariKalender: 120,
        nilaiKontrak: 'Rp 1.000.000,00',
        instansiDinas: ['DPU-PR'],
        sumberDana: 'APBD',
        deskripsi: 'Pengawasan Jalan',
        kegiatans: [
          {
            'namaKegiatan': 'Ruas Jalan RKK',
            'lokasi': 'Purbalingga',
            'kontraktor': 'CV Testing',
            'sumberDana': 'APBD',
            'nilaiKontrak': 'Rp 1.000.000,00',
            'rkkDivisiList': rkkDivisi,
            'rkkKontrakAwal': rkkDivisi,
            'addendums': [
              {
                'id': 'add-01',
                'nomorAddendum': '01',
                'judul': 'Addendum 01',
                'rkkDivisiList': rkkDivisi,
              },
            ],
            'laporans': [],
          },
        ],
      );
    }

    Future<void> pumpDetailKegiatan(
      WidgetTester tester, {
      required Size viewport,
      required String role,
      required ContractModel contract,
    }) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;

      SharedPreferences.setMockInitialValues({
        'user_profile_data': jsonEncode({
          'uid': 'u-${role.toLowerCase()}',
          'username': role.toLowerCase(),
          'role': role,
          'namaLengkap': 'Akun $role',
          'companyOrAgency': role == 'Dinas' ? 'DPU-PR' : 'CV Testing',
        }),
      });
      final userProf = UserProfileProvider();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<UserProfileProvider>.value(value: userProf),
            ChangeNotifierProvider<ContractProvider>(
              create: (_) => ContractProvider(),
            ),
            ChangeNotifierProvider<TimelineProvider>(
              create: (_) => TimelineProvider(),
            ),
          ],
          child: MaterialApp(
            home: DetailKegiatanScreen(
              contract: contract,
              kegiatanIndex: 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scrollableFinder = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      await tester.scrollUntilVisible(
        find.text('Rincian Kuantitas & Bobot Pekerjaan'),
        250,
        scrollable: scrollableFinder.last,
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'Kontraktor dan Dinas tidak melihat tombol RKK/Addendum pada Web & Mobile',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final contract = buildContractWithRkkAndAddendum();

        for (final viewport in [const Size(1280, 800), const Size(390, 844)]) {
          for (final role in [kontraktorRole, dinasRole]) {
            await pumpDetailKegiatan(
              tester,
              viewport: viewport,
              role: role,
              contract: contract,
            );

            expect(
              find.text('Rincian Kuantitas & Bobot Pekerjaan'),
              findsOneWidget,
            );
            expect(find.text('Lihat Rincian Pekerjaan (RKK)'), findsNothing);
            expect(find.text('Kelola Rincian Pekerjaan (RKK)'), findsNothing);
            expect(find.text('Lihat Addendum & Tambah Kurang'), findsNothing);
            expect(
              find.text('Kelola Addendum (1) & Tambah Kurang'),
              findsNothing,
            );
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'Konsultan tetap melihat tombol Kelola RKK dan Addendum pada Web & Mobile',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final contract = buildContractWithRkkAndAddendum();

        for (final viewport in [const Size(1280, 800), const Size(390, 844)]) {
          await pumpDetailKegiatan(
            tester,
            viewport: viewport,
            role: konsultanRole,
            contract: contract,
          );

          expect(find.text('Kelola Rincian Pekerjaan (RKK)'), findsOneWidget);
          expect(
            find.text('Kelola Addendum (1) & Tambah Kurang'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
