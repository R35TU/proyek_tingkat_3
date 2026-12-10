import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/services/app_update_checker.dart';
import 'package:tata_saka_app/services/local_storage_migration.dart';
import 'package:tata_saka_app/widgets/app_update_banner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalStorageMigration', () {
    test('versi awal ditulis sebagai baseline tanpa menyentuh data pengguna',
        () async {
      SharedPreferences.setMockInitialValues({
        'user_profile_data': '{"uid":"uid-a","username":"budi"}',
        'app_settings_data': '{"themeMode":"Gelap"}',
        'contracts_uid-a': '[{"id":"k1"}]',
      });
      final prefs = await SharedPreferences.getInstance();

      final result = await LocalStorageMigration(prefs: prefs).run();

      expect(result.failed, isFalse);
      expect(result.fromVersion, 0);
      expect(result.toVersion, LocalStorageMigration.defaultCurrentVersion);
      expect(prefs.getInt(LocalStorageMigration.versionKey),
          LocalStorageMigration.defaultCurrentVersion);
      // v4 memindahkan profil ke kunci per akun; kunci lama dibersihkan.
      expect(prefs.getString(LocalStorageMigration.profileKey), isNull);
      expect(
        prefs.getString(LocalStorageMigration.profileKeyForUid('uid-a')),
        contains('uid-a'),
      );
      expect(prefs.getString('app_settings_data'), contains('Gelap'));
      expect(prefs.getString('contracts_uid-a'), contains('k1'));
    });

    test('dijalankan dua kali tidak mengulang langkah (idempotent)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var runs = 0;

      Map<int, MigrationStep> steps = {
        1: (_) async => runs++,
      };

      final first = await LocalStorageMigration(prefs: prefs, steps: steps).run();
      final second = await LocalStorageMigration(prefs: prefs, steps: steps).run();

      expect(first.appliedSteps, [1]);
      expect(second.alreadyUpToDate, isTrue);
      expect(runs, 1);
    });

    test('aplikasi ditutup di tengah migrasi: langkah selesai tidak diulang',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 1,
      });
      final prefs = await SharedPreferences.getInstance();
      var step2Runs = 0;
      var step3Runs = 0;

      final result = await LocalStorageMigration(
        prefs: prefs,
        currentVersion: 3,
        steps: {
          2: (_) async => step2Runs++,
          3: (_) async => step3Runs++,
        },
      ).run();

      expect(result.appliedSteps, [2, 3]);
      expect(step2Runs, 1);
      expect(step3Runs, 1);
      expect(prefs.getInt(LocalStorageMigration.versionKey), 3);
    });

    test('migrasi gagal tidak menaikkan versi dan tidak menghapus data',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 1,
        'user_profile_data': '{"uid":"uid-a"}',
        'contracts_uid-a': '[{"id":"k1"}]',
      });
      final prefs = await SharedPreferences.getInstance();

      final result = await LocalStorageMigration(
        prefs: prefs,
        currentVersion: 3,
        steps: {
          2: (_) async => throw StateError('gagal sengaja'),
        },
      ).run();

      expect(result.failed, isTrue);
      expect(result.failedStep, 2);
      expect(prefs.getInt(LocalStorageMigration.versionKey), 1);
      expect(prefs.getString('user_profile_data'), contains('uid-a'));
      expect(prefs.getString('contracts_uid-a'), contains('k1'));

      // Percobaan berikutnya mengulang langkah yang gagal saja.
      var retried = false;
      final retry = await LocalStorageMigration(
        prefs: prefs,
        currentVersion: 3,
        steps: {
          2: (_) async => retried = true,
        },
      ).run();
      expect(retry.failed, isFalse);
      expect(retried, isTrue);
      expect(prefs.getInt(LocalStorageMigration.versionKey), 3);
    });

    test('versi lebih baru dari build ini tidak menurunkan versi tersimpan',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 9,
      });
      final prefs = await SharedPreferences.getInstance();

      final result = await LocalStorageMigration(prefs: prefs).run();

      expect(result.alreadyUpToDate, isTrue);
      expect(prefs.getInt(LocalStorageMigration.versionKey), 9);
    });

    test('kunci profil dan preferensi ditandai terlindungi', () {
      expect(LocalStorageMigration.isProtectedKey('user_profile_data'), isTrue);
      expect(
        LocalStorageMigration.isProtectedKey('user_profile_data_uid-a'),
        isTrue,
      );
      expect(LocalStorageMigration.isProtectedKey('app_settings_data'), isTrue);
      expect(LocalStorageMigration.isProtectedKey('saka_local_storage_version'),
          isFalse);
    });
  });

  group('AppUpdateChecker', () {
    AppUpdateChecker build({
      required int current,
      required http.Response response,
      Duration minInterval = const Duration(minutes: 10),
    }) {
      return AppUpdateChecker(
        httpClient: MockClient((_) async => response),
        currentBuild: current,
        versionUri: Uri.parse('https://contoh.test/version.json'),
        minInterval: minInterval,
      );
    }

    test('build lokal tanpa APP_BUILD mematikan pemeriksaan', () async {
      final checker = build(
        current: 0,
        response: http.Response(jsonEncode({'build': 99}), 200),
      );

      final result = await checker.check();

      expect(result.updateAvailable, isFalse);
      expect(result.error, 'disabled');
    });

    test('build di server lebih baru → update tersedia', () async {
      final checker = build(
        current: 12,
        response: http.Response(jsonEncode({'build': 13}), 200),
      );

      final result = await checker.check();

      expect(result.updateAvailable, isTrue);
      expect(result.latestBuild, 13);
    });

    test('build sama atau lebih lama → tidak ada pemberitahuan', () async {
      final same = build(
        current: 12,
        response: http.Response(jsonEncode({'build': 12}), 200),
      );
      final older = build(
        current: 12,
        response: http.Response(jsonEncode({'build': 11}), 200),
      );

      expect((await same.check()).updateAvailable, isFalse);
      expect((await older.check()).updateAvailable, isFalse);
    });

    test('server 404 / payload rusak / offline tidak memaksa reload',
        () async {
      final notFound = build(current: 5, response: http.Response('hilang', 404));
      final invalid = build(current: 5, response: http.Response('bukan json', 200));
      final offline = AppUpdateChecker(
        httpClient: MockClient((_) async => throw http.ClientException('offline')),
        currentBuild: 5,
        versionUri: Uri.parse('https://contoh.test/version.json'),
      );

      expect((await notFound.check()).updateAvailable, isFalse);
      expect((await notFound.check()).error, 'http-404');
      expect((await invalid.check()).updateAvailable, isFalse);
      expect((await invalid.check()).error, isNotNull);
      expect((await offline.check()).updateAvailable, isFalse);
      expect((await offline.check()).error, 'offline');
    });

    test('pemeriksaan berulang dalam jeda singkat memakai hasil terakhir',
        () async {
      var requests = 0;
      final checker = AppUpdateChecker(
        httpClient: MockClient((_) async {
          requests++;
          return http.Response(jsonEncode({'build': 2}), 200);
        }),
        currentBuild: 1,
        versionUri: Uri.parse('https://contoh.test/version.json'),
        minInterval: const Duration(minutes: 10),
      );
      final start = DateTime(2026, 12, 10, 9);

      await checker.check(now: start);
      await checker.check(now: start.add(const Duration(minutes: 1)));

      expect(requests, 1);
    });

    test('setelah jeda lewat, pemeriksaan berjalan lagi', () async {
      var requests = 0;
      final checker = AppUpdateChecker(
        httpClient: MockClient((_) async {
          requests++;
          return http.Response(jsonEncode({'build': 2}), 200);
        }),
        currentBuild: 1,
        versionUri: Uri.parse('https://contoh.test/version.json'),
        minInterval: const Duration(minutes: 10),
      );
      final start = DateTime(2026, 12, 10, 9);

      await checker.check(now: start);
      await checker.check(now: start.add(const Duration(minutes: 11)));

      expect(requests, 2);
    });
  });

  group('AppUpdateBanner (widget)', () {
    AppUpdateChecker newChecker({int serverBuild = 2}) => AppUpdateChecker(
          httpClient: MockClient(
            (_) async => http.Response(jsonEncode({'build': serverBuild}), 200),
          ),
          currentBuild: 1,
          versionUri: Uri.parse('https://contoh.test/version.json'),
        );

    Widget buildBanner(AppUpdateChecker checker) => MaterialApp(
          home: AppUpdateBanner(
            checker: checker,
            initialDelay: const Duration(milliseconds: 10),
            interval: const Duration(hours: 1),
            child: const Scaffold(body: Center(child: Text('ISI APLIKASI'))),
          ),
        );

    testWidgets('tampil tanpa overflow di lebar ponsel dan desktop',
        (tester) async {
      for (final size in const [Size(360, 640), Size(1100, 700)]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(buildBanner(newChecker()));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump();

        expect(find.text('Versi baru aplikasi tersedia.'), findsOneWidget);
        expect(find.text('Muat ulang'), findsOneWidget);
        expect(find.text('Nanti'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(find.text('ISI APLIKASI'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
      }
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('tidak tampil saat build server sama dengan build aplikasi',
        (tester) async {
      await tester.pumpWidget(buildBanner(newChecker(serverBuild: 1)));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();

      expect(find.text('Versi baru aplikasi tersedia.'), findsNothing);
      expect(find.text('ISI APLIKASI'), findsOneWidget);
    });

    testWidgets('Muat ulang meminta konfirmasi dulu, bukan reload paksa',
        (tester) async {
      await tester.pumpWidget(buildBanner(newChecker()));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();

      await tester.tap(find.text('Muat ulang'));
      await tester.pumpAndSettle();

      expect(find.text('Muat ulang aplikasi?'), findsOneWidget);
      expect(find.textContaining('belum '), findsWidgets);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Dialog tertutup, bilah tetap ada, aplikasi tetap berjalan.
      expect(find.text('Muat ulang aplikasi?'), findsNothing);
      expect(find.text('ISI APLIKASI'), findsOneWidget);
    });

    testWidgets('Nanti menyembunyikan bilah tanpa memuat ulang halaman',
        (tester) async {
      await tester.pumpWidget(buildBanner(newChecker()));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();

      await tester.tap(find.text('Nanti'));
      await tester.pumpAndSettle();

      expect(find.text('Versi baru aplikasi tersedia.'), findsNothing);
      expect(find.text('ISI APLIKASI'), findsOneWidget);
    });
  });
}
