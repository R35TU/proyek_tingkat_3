import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/screens/dashboard_screen.dart';
import 'package:tata_saka_app/screens/kontrak_screen.dart';
import 'package:tata_saka_app/screens/laporan_screen.dart';
import 'package:tata_saka_app/screens/setting_screen.dart';
import 'package:tata_saka_app/screens/timeline_screen.dart';
import 'package:tata_saka_app/widgets/floating_glass_bottom_nav.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  UserProfileProvider makeProfile({
    required String role,
    String themeMode = 'Terang',
  }) {
    final prof = UserProfileProvider()
      ..loginAs(
        RegisteredUser(
          username: role.toLowerCase(),
          password: 'password123',
          role: role,
          namaLengkap: 'User $role Test',
          companyOrAgency: role == 'Konsultan'
              ? 'CV. Tata Saka Consultant'
              : 'Instansi $role Test',
        ),
      );
    prof.setThemeMode(themeMode);
    return prof;
  }

  Widget buildRoutedApp({
    required UserProfileProvider userProf,
    required GoRouter router,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<UserProfileProvider>.value(value: userProf),
        ChangeNotifierProvider<ContractProvider>.value(
          value: ContractProvider(),
        ),
        ChangeNotifierProvider<TimelineProvider>.value(
          value: TimelineProvider(),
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

  group('Android Floating Glassmorphism Bottom Navigation', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      resetShellRouteHistory();
    });

    testWidgets(
      '1. Konsultan & Dinas: 5 tabs render with BackdropFilter, SafeArea, and full navigation',
      (tester) async {
        for (final role in ['Konsultan', 'Dinas']) {
          tester.view.physicalSize = const Size(400, 844);
          tester.view.devicePixelRatio = 1.0;

          final userProf = makeProfile(role: role);
          final router =
              createAppRouter(userProf, initialLocation: '/dashboard');

          await tester.pumpWidget(
            buildRoutedApp(userProf: userProf, router: router),
          );
          await tester.pumpAndSettle();

          final navFinder = find.byType(SakaFloatingGlassBottomNav);
          expect(navFinder, findsOneWidget);
          expect(
            find.descendant(
              of: navFinder,
              matching: find.byType(BackdropFilter),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(of: navFinder, matching: find.byType(SafeArea)),
            findsOneWidget,
          );

          // Exact 5 tab labels in order
          expect(
            find.descendant(of: navFinder, matching: find.text('Dashboard')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: navFinder, matching: find.text('Kontrak')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: navFinder, matching: find.text('Laporan')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: navFinder, matching: find.text('Timeline')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: navFinder, matching: find.text('Akun')),
            findsOneWidget,
          );

          // Navigate through all 5 tabs via taps
          await tester.tap(
            find.descendant(of: navFinder, matching: find.text('Kontrak')),
          );
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, '/kontrak');
          expect(find.byType(KontrakScreen), findsOneWidget);

          await tester.tap(
            find.descendant(of: navFinder, matching: find.text('Laporan')),
          );
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, '/laporan');
          expect(find.byType(LaporanScreen), findsOneWidget);

          await tester.tap(
            find.descendant(of: navFinder, matching: find.text('Timeline')),
          );
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, '/timeline');
          expect(find.byType(TimelineScreen), findsOneWidget);

          await tester.tap(
            find.descendant(of: navFinder, matching: find.text('Akun')),
          );
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, '/akun');
          expect(find.byType(SettingScreen), findsOneWidget);

          await tester.tap(
            find.descendant(of: navFinder, matching: find.text('Dashboard')),
          );
          await tester.pumpAndSettle();
          expect(router.routeInformationProvider.value.uri.path, '/dashboard');
          expect(find.byType(DashboardScreen), findsOneWidget);

          expect(tester.takeException(), isNull);
          router.dispose();
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      '2. Kontraktor: 4 tabs without Laporan render and navigate accurately',
      (tester) async {
        tester.view.physicalSize = const Size(400, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final userProf = makeProfile(role: 'Kontraktor');
        final router = createAppRouter(userProf, initialLocation: '/dashboard');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildRoutedApp(userProf: userProf, router: router),
        );
        await tester.pumpAndSettle();

        final navFinder = find.byType(SakaFloatingGlassBottomNav);
        expect(navFinder, findsOneWidget);
        expect(
          find.descendant(of: navFinder, matching: find.text('Dashboard')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navFinder, matching: find.text('Kegiatan Saya')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navFinder, matching: find.text('Timeline')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navFinder, matching: find.text('Akun')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: navFinder, matching: find.text('Laporan')),
          findsNothing,
        );

        await tester.tap(
          find.descendant(of: navFinder, matching: find.text('Kegiatan Saya')),
        );
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/kegiatan');

        await tester.tap(
          find.descendant(of: navFinder, matching: find.text('Timeline')),
        );
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/timeline');

        await tester.tap(
          find.descendant(of: navFinder, matching: find.text('Akun')),
        );
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/akun');

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '3. Light & Dark Mode, SafeArea gesture insets, and small/large Android screens have zero overflow',
      (tester) async {
        // Standalone capsule stress-test on ultra-narrow 320x568 screen (5 tabs)
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.view.viewPadding = const FakeViewPadding(bottom: 24.0);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              extendBody: true,
              body: const SizedBox.expand(),
              bottomNavigationBar: SakaFloatingGlassBottomNav(
                key: const ValueKey('saka_mobile_bottom_nav'),
                currentIndex: 0,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home_filled),
                    label: 'Dashboard',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.folder_outlined),
                    label: 'Kontrak',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.description_outlined),
                    label: 'Laporan',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.show_chart),
                    label: 'Timeline',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.person_outline),
                    label: 'Akun',
                  ),
                ],
                onTap: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SakaFloatingGlassBottomNav), findsOneWidget);
        expect(tester.takeException(), isNull);

        final configs = [
          (size: const Size(360, 640), theme: 'Terang', bottomPad: 24.0),
          (size: const Size(360, 640), theme: 'Gelap', bottomPad: 34.0),
          (size: const Size(430, 932), theme: 'Gelap', bottomPad: 34.0),
        ];

        for (final cfg in configs) {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;
          tester.view.viewPadding = FakeViewPadding(bottom: cfg.bottomPad);

          final userProf =
              makeProfile(role: 'Konsultan', themeMode: cfg.theme);
          final router =
              createAppRouter(userProf, initialLocation: '/dashboard');

          await tester.pumpWidget(
            buildRoutedApp(userProf: userProf, router: router),
          );
          await tester.pumpAndSettle();

          final navFinder = find.byType(SakaFloatingGlassBottomNav);
          expect(navFinder, findsOneWidget);

          final rect = tester.getRect(navFinder);
          expect(rect.height, greaterThanOrEqualTo(70));
          expect(rect.bottom, lessThanOrEqualTo(cfg.size.height));

          // Verify SakaFloatingNavScope injects non-zero clearance on Android mobile
          final scopeCtx = tester.element(find.byType(DashboardScreen));
          expect(SakaFloatingNavScope.isActiveOf(scopeCtx), isTrue);
          expect(SakaFloatingNavScope.bottomInsetOf(scopeCtx), greaterThan(90));

          expect(tester.takeException(), isNull);
          router.dispose();
        }

        tester.view.resetViewPadding();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      '4. Desktop Web (>= 900px) uses sidebar and NEVER renders SakaFloatingGlassBottomNav',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final userProf = makeProfile(role: 'Konsultan');
        final router = createAppRouter(userProf, initialLocation: '/dashboard');
        addTearDown(router.dispose);

        await tester.pumpWidget(
          buildRoutedApp(userProf: userProf, router: router),
        );
        await tester.pumpAndSettle();

        expect(find.byType(WebDashboardLayout), findsOneWidget);
        expect(find.byType(SakaFloatingGlassBottomNav), findsNothing);
        expect(find.byType(BottomNavigationBar), findsNothing);

        final dashCtx = tester.element(find.byType(DashboardScreen));
        expect(SakaFloatingNavScope.isActiveOf(dashCtx), isFalse);
        expect(SakaFloatingNavScope.bottomInsetOf(dashCtx), 0.0);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
