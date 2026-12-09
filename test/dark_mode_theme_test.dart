import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/screens/dashboard_screen.dart';
import 'package:tata_saka_app/screens/kontrak_screen.dart';
import 'package:tata_saka_app/screens/laporan_screen.dart';
import 'package:tata_saka_app/screens/login_screen.dart';
import 'package:tata_saka_app/screens/pengaturan_screen.dart';
import 'package:tata_saka_app/screens/setting_screen.dart';
import 'package:tata_saka_app/screens/splash_screen.dart';
import 'package:tata_saka_app/screens/timeline_screen.dart';
import 'package:tata_saka_app/utils/sample_contract_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  UserProfileProvider makeKonsultan({String initialTheme = 'Gelap'}) {
    return UserProfileProvider(initialThemeMode: initialTheme)
      ..loginAs(const RegisteredUser(
        username: 'konsultan_dark',
        password: 'password123',
        role: 'Konsultan',
        namaLengkap: 'CV. Tata Saka Consultant',
        companyOrAgency: 'CV. Tata Saka Consultant',
      ));
  }

  Widget wrapDarkApp({
    required Widget child,
    UserProfileProvider? userProf,
    ContractProvider? contractProv,
    TimelineProvider? timelineProv,
    ThemeMode themeMode = ThemeMode.dark,
  }) {
    final up = userProf ?? makeKonsultan();
    final cp = contractProv ??
        (ContractProvider()..addContract(SampleContractData.getDemoContract()));
    final tp = timelineProv ?? TimelineProvider();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<UserProfileProvider>.value(value: up),
        ChangeNotifierProvider<ContractProvider>.value(value: cp),
        ChangeNotifierProvider<TimelineProvider>.value(value: tp),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: child,
      ),
    );
  }

  group('1. Verifikasi Token Palet Resmi Dark & Light Mode', () {
    test('AppTheme.darkTheme memakai palet Dark Mode persis sesuai spesifikasi',
        () {
      final dark = AppTheme.darkTheme;
      final cs = dark.colorScheme;
      final sem = dark.extension<AppSemanticColors>()!;

      expect(dark.useMaterial3, isTrue);
      expect(dark.brightness, Brightness.dark);
      expect(dark.scaffoldBackgroundColor, const Color(0xFF0B1220));
      expect(cs.surfaceContainerLowest, const Color(0xFF0B1220));
      expect(cs.surface, const Color(0xFF161F32));
      expect(sem.surfaceVariant, const Color(0xFF1F2A42));
      expect(cs.outline, const Color(0xFF2A3754));
      expect(cs.onSurface, const Color(0xFFEAF0FA));
      expect(sem.textSecondary, const Color(0xFF9AA7C0));
      expect(cs.primary, const Color(0xFF38BDF8));
      expect(cs.onPrimary, const Color(0xFF0B1220));
      expect(sem.success, const Color(0xFF34D399));
      expect(sem.successContainer, const Color(0xFF12332F));
      expect(sem.warning, const Color(0xFFFBBF24));
      expect(sem.warningContainer, const Color(0xFF3A2F14));
      expect(sem.info, const Color(0xFFA78BFA));
      expect(sem.infoContainer, const Color(0xFF2B2250));
      expect(sem.danger, const Color(0xFFFB7185));
      expect(sem.dangerContainer, const Color(0xFF3B1A26));
    });

    test('AppTheme.lightTheme mempertahankan palet Corporate Slate mode terang',
        () {
      final light = AppTheme.lightTheme;
      final cs = light.colorScheme;
      final sem = light.extension<AppSemanticColors>()!;

      expect(light.useMaterial3, isTrue);
      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, const Color(0xFFF3F4F6));
      expect(cs.surface, const Color(0xFFFFFFFF));
      expect(cs.primary, const Color(0xFF202938));
      expect(cs.outline, const Color(0xFFE2E8F0));
      expect(sem.surfaceVariant, const Color(0xFFF1F5F9));
    });
  });

  group('2. Persistensi ThemeMode di SharedPreferences sejak App Start', () {
    test('loadSavedThemeMode membaca Gelap/Terang/Mengikuti Sistem dari storage',
        () async {
      for (final mode in ['Gelap', 'Terang', 'Mengikuti Sistem']) {
        SharedPreferences.setMockInitialValues({
          'app_settings_data': jsonEncode({'themeMode': mode}),
        });
        final loaded = await UserProfileProvider.loadSavedThemeMode();
        expect(loaded, mode);

        final provider = UserProfileProvider(initialThemeMode: loaded);
        expect(provider.themeMode, mode);
        if (mode == 'Gelap') {
          expect(provider.flutterThemeMode, ThemeMode.dark);
        } else if (mode == 'Terang') {
          expect(provider.flutterThemeMode, ThemeMode.light);
        } else {
          expect(provider.flutterThemeMode, ThemeMode.system);
        }
      }
    });

    test('updateTheme menyimpan pilihan Gelap dan langsung terbaca ulang',
        () async {
      SharedPreferences.setMockInitialValues({});
      final provider = UserProfileProvider();
      provider.updateTheme('Gelap');

      await Future<void>.delayed(const Duration(milliseconds: 50));
      final restored = await UserProfileProvider.loadSavedThemeMode();
      expect(restored, 'Gelap');
    });
  });

  group('3. Smoke Widget Tests Layar Utama pada Dark Mode', () {
    testWidgets('DashboardScreen + Mobile Drawer render Dark Mode (#0B1220 / #161F32)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapDarkApp(child: const DashboardScreen()));
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF0B1220));

      // Buka Mobile Drawer dan cek surface #161F32
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      final drawerFinder = find.byKey(const ValueKey('mobile_dark_drawer'));
      expect(drawerFinder, findsOneWidget);
      expect(
        tester.widget<Container>(drawerFinder).color,
        const Color(0xFF161F32),
      );
    });

    testWidgets('KontrakScreen, LaporanScreen, TimelineScreen, SettingScreen render bersih di Dark Mode',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final screen in const <Widget>[
        KontrakScreen(),
        LaporanScreen(),
        TimelineScreen(),
        SettingScreen(),
        LoginScreen(),
      ]) {
        await tester.pumpWidget(wrapDarkApp(child: screen));
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byWidget(screen));
        expect(ctx.isDarkMode, isTrue);
        expect(ctx.colorScheme.surface, const Color(0xFF161F32));
        expect(ctx.colorScheme.surfaceContainerLowest, const Color(0xFF0B1220));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('PengaturanScreen quick toggle bar & bottom sheet mengubah ThemeMode ke Gelap/Terang/Sistem',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final userProf = makeKonsultan(initialTheme: 'Terang');

      await tester.pumpWidget(
        wrapDarkApp(
          userProf: userProf,
          themeMode: userProf.flutterThemeMode,
          child: const PengaturanScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // 1-click quick toggle icon Gelap
      await tester.tap(find.byTooltip('Gelap'));
      await tester.pumpAndSettle();
      expect(userProf.themeMode, 'Gelap');
      expect(userProf.flutterThemeMode, ThemeMode.dark);

      // Buka bottom sheet Tema Aplikasi dan pilih Mengikuti Sistem
      await tester.tap(find.text('Tema Aplikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Tema Aplikasi'), findsOneWidget);
      await tester.tap(find.text('Mengikuti Sistem').last);
      await tester.pumpAndSettle();
      expect(userProf.themeMode, 'Mengikuti Sistem');
      expect(userProf.flutterThemeMode, ThemeMode.system);
    });

    testWidgets('SplashScreen render bersih di Dark Mode tanpa error',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapDarkApp(child: const SplashScreen()));
      await tester.pump(const Duration(milliseconds: 100));

      final ctx = tester.element(find.byType(SplashScreen));
      expect(ctx.isDarkMode, isTrue);
      expect(tester.takeException(), isNull);

      // Dispose sebelum timer 1500ms agar tidak menyisakan pending timer
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
