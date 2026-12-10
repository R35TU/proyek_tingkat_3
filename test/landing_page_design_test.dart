import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/screens/landing_screen.dart';
import 'package:tata_saka_app/widgets/landing_backgrounds.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpLanding(
    WidgetTester tester, {
    required Size viewport,
    ThemeData? theme,
    Future<void> Function()? verify,
  }) async {
    final List<FlutterErrorDetails> errors = [];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details);

    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;

    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme ?? AppTheme.lightTheme,
          home: const LandingScreen(),
        ),
      );
      await tester.pumpAndSettle();

      if (verify != null) {
        await verify();
      }
    } finally {
      FlutterError.onError = prevOnError;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }

    expect(
      errors,
      isEmpty,
      reason:
          'Unexpected layout errors on viewport $viewport: ${errors.map((e) => e.exceptionAsString()).join('\n')}',
    );
  }

  group('LandingScreen Redesign Verification', () {
    testWidgets(
      'Renders all sections, role cards, road timeline milestones, portfolio captions, and footer across Light & Dark Desktop',
      (tester) async {
        for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
          await pumpLanding(
            tester,
            viewport: const Size(1440, 900),
            theme: theme,
            verify: () async {
              // Sticky pill header nav links visible on desktop
              expect(find.text('SAKA-REP'), findsOneWidget);
              expect(find.text('TATA SAKA-REPORTING SYSTEM'), findsOneWidget);
              expect(find.text('Home'), findsOneWidget);
              expect(find.text('Sistem'), findsOneWidget);
              expect(find.text('Perjalanan'), findsOneWidget);
              expect(find.text('Kontak'), findsOneWidget);
              expect(find.text('Login Portal'), findsOneWidget);

              // Hero copy & CTA buttons
              final headlineFinder = find.text(
                'Ngrancang\nKanthi Titi.\nNgawal\nNganti Tutug.',
              );
              expect(headlineFinder, findsOneWidget);
              final headlineWidget = tester.widget<Text>(headlineFinder);
              final spans =
                  (headlineWidget.textSpan! as TextSpan).children!.cast<TextSpan>();
              final kanthiTitiSpan = spans.firstWhere(
                (s) => s.text == 'Kanthi Titi.',
              );
              expect(
                kanthiTitiSpan.style?.color,
                theme.brightness == Brightness.dark
                    ? const Color(0xFF6085FF)
                    : const Color(0xFF09239C),
              );
              expect(find.text('Mulai'), findsOneWidget);
              expect(find.text('Panduan & FAQ'), findsOneWidget);
              expect(find.text('Download Aplikasi'), findsOneWidget);

              // Roles section
              expect(find.text('Satu proyek, tiga peran.'), findsOneWidget);
              expect(find.text('Konsultan'), findsOneWidget);
              expect(find.text('Kontraktor'), findsOneWidget);
              expect(find.text('Dinas'), findsOneWidget);

              // Road timeline milestones
              expect(find.text('Ikuti jalan kami.'), findsOneWidget);
              for (final year in [
                '2018',
                '2019',
                '2021',
                '2022–23',
                '2024',
                '2025',
              ]) {
                expect(find.text(year), findsOneWidget);
              }
              expect(find.text('GOR Arsayudha'), findsOneWidget);
              expect(find.text('Jembatan Wotan'), findsOneWidget);
              expect(find.text('DED Alun-Alun Purbalingga'), findsOneWidget);
              expect(find.text('Perencanaan Perpustakaan'), findsOneWidget);
              expect(find.text('Mal Pelayanan Publik'), findsOneWidget);
              expect(find.text('City Walk'), findsOneWidget);
              expect(find.text('Lapangan Dulang Jaya'), findsOneWidget);

              // Footer contact
              expect(
                find.text('Punya rencana?\nAyo dirancang.'),
                findsOneWidget,
              );
              expect(find.text('WhatsApp 0813-2744-2266'), findsOneWidget);
              expect(
                find.text('tatasaka.consultant@gmail.com'),
                findsOneWidget,
              );
            },
          );
        }
      },
    );

    testWidgets(
      'Renders without overflow on Desktop 900px, Tablet 800px, and narrow Mobile (390px, 320px)',
      (tester) async {
        for (final viewport in [
          const Size(900, 800),
          const Size(800, 600),
          const Size(390, 844),
          const Size(320, 640),
        ]) {
          await pumpLanding(
            tester,
            viewport: viewport,
            verify: () async {
              expect(find.text('Login Portal'), findsOneWidget);
              expect(find.text('Mulai'), findsOneWidget);
              if (viewport.width < 900) {
                expect(find.text('Home'), findsNothing);
                expect(find.text('Perjalanan'), findsNothing);
              } else {
                expect(find.text('Home'), findsOneWidget);
                expect(find.text('Perjalanan'), findsOneWidget);
              }
              final roadSize = tester.getSize(
                find.byKey(const ValueKey('road_asphalt_track')),
              );
              expect(roadSize.width, 34.0);
              expect(roadSize.height, greaterThan(1500));
            },
          );
        }
      },
    );

    testWidgets(
      'Header navigation scrolls cleanly and tapping a portfolio card opens preview dialog',
      (tester) async {
        await pumpLanding(
          tester,
          viewport: const Size(1280, 900),
          verify: () async {
            final initialMulaiTop = tester.getTopLeft(find.text('Mulai')).dy;

            await tester.tap(find.text('Kontak'));
            await tester.pumpAndSettle();
            expect(
              tester.getTopLeft(find.text('Mulai')).dy,
              lessThan(initialMulaiTop),
            );

            // Tap Home on floating navbar to scroll back to the top hero
            await tester.tap(find.text('Home'));
            await tester.pumpAndSettle();
            expect(
              tester.getTopLeft(find.text('Mulai')).dy,
              closeTo(initialMulaiTop, 1.0),
            );

            // Tap portfolio card caption / image to open preview modal
            await tester.tap(find.text('Perjalanan'));
            await tester.pumpAndSettle();
            final gorPhoto = find.byWidgetPredicate((w) {
              if (w is! Image) return false;
              final provider = w.image;
              final inner = provider is ResizeImage
                  ? provider.imageProvider
                  : provider;
              return inner is AssetImage &&
                  inner.assetName.contains('gor_arsayudha');
            });
            await tester.ensureVisible(gorPhoto);
            await tester.tap(gorPhoto);
            await tester.pumpAndSettle();

            expect(find.byType(Dialog), findsOneWidget);
            expect(find.text('Tutup'), findsOneWidget);

            await tester.tap(find.text('Tutup'));
            await tester.pumpAndSettle();
            expect(find.byType(Dialog), findsNothing);
          },
        );
      },
    );

    testWidgets(
      'Single road traveler red dot stays sticky at viewport center while scrolling through milestones',
      (tester) async {
        await pumpLanding(
          tester,
          viewport: const Size(1280, 900),
          verify: () async {
            final roadFinder = find.byKey(const ValueKey('road_asphalt_track'));
            final dotFinder = find.byKey(const ValueKey('road_traveler_dot'));
            expect(roadFinder, findsOneWidget);
            expect(dotFinder, findsOneWidget);

            // Asphalt road track must stretch across all 6 milestones (non-zero height!)
            final roadSize = tester.getSize(roadFinder);
            expect(roadSize.width, 34.0);
            expect(roadSize.height, greaterThan(1500));

            // Dot stays horizontally centered on the road track
            expect(
              tester.getCenter(dotFinder).dx,
              closeTo(tester.getCenter(roadFinder).dx, 1.0),
            );

            // Initially above the timeline -> dot is parked near top of road
            final double initialDotScreenY = tester.getCenter(dotFinder).dy;
            expect(initialDotScreenY, greaterThan(900));

            // Scroll into middle of the road timeline (e.g., year 2021 milestone)
            await tester.ensureVisible(find.text('2021'));
            await tester.pumpAndSettle();
            final double midDotScreenY = tester.getCenter(dotFinder).dy;
            expect(midDotScreenY, closeTo(450, 24));

            // Scroll further down (2024 milestone) -> dot moves relative to timeline & remains centered on screen
            final double year2021Before =
                tester.getCenter(find.text('2021')).dy;
            await tester.ensureVisible(find.text('2024'));
            await tester.pumpAndSettle();
            final double lateDotScreenY = tester.getCenter(dotFinder).dy;
            final double year2021After =
                tester.getCenter(find.text('2021')).dy;
            expect(year2021After, lessThan(year2021Before));
            expect(lateDotScreenY, closeTo(450, 24));
          },
        );
      },
    );

    testWidgets(
      'Section backgrounds (grid + crosshairs, topographic contours, aerial footer + bridge + watermark) render cleanly in Light & Dark Mode',
      (tester) async {
        for (final entry in <(Size, ThemeData)>[
          (const Size(1440, 900), AppTheme.lightTheme),
          (const Size(1440, 900), AppTheme.darkTheme),
          (const Size(390, 844), AppTheme.lightTheme),
          (const Size(390, 844), AppTheme.darkTheme),
        ]) {
          await pumpLanding(
            tester,
            viewport: entry.$1,
            theme: entry.$2,
            verify: () async {
              expect(find.byType(LandingSystemBackground), findsOneWidget);
              expect(
                find.byType(LandingTopographicBackground),
                findsOneWidget,
              );
              expect(find.byType(LandingFooterBackground), findsOneWidget);
              final watermarkFinder = find.text('CV.TATA SAKA CONSULTANT');
              expect(watermarkFinder, findsOneWidget);

              final aerialBg = find.byWidgetPredicate((w) {
                if (w is! Image) return false;
                final provider = w.image;
                final inner = provider is ResizeImage
                    ? provider.imageProvider
                    : provider;
                return inner is AssetImage &&
                    inner.assetName == 'assets/images/landing/udara_kawasan.jpg';
              });
              expect(aerialBg, findsOneWidget);

              // Scroll to footer so watermark & bridge silhouette lay out inside viewport
              final headlineFinder = find.text('Punya rencana?\nAyo dirancang.');
              await tester.ensureVisible(headlineFinder);
              await tester.pumpAndSettle();

              // Verify watermark stays completely within horizontal bounds and above headline
              final wmRect = tester.getRect(watermarkFinder);
              final headlineRect = tester.getRect(headlineFinder);
              expect(wmRect.left, greaterThanOrEqualTo(0));
              expect(wmRect.right, lessThanOrEqualTo(entry.$1.width));
              expect(wmRect.bottom, lessThanOrEqualTo(headlineRect.top));
            },
          );
        }
      },
    );
  });
}
