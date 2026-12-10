import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/core/theme/app_colors.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/screens/dashboard_screen.dart';
import 'package:tata_saka_app/screens/data_laporan_screen.dart';
import 'package:tata_saka_app/screens/detail_data_laporan_screen.dart';
import 'package:tata_saka_app/screens/detail_kegiatan_screen.dart';
import 'package:tata_saka_app/screens/kelola_addendum_screen.dart';
import 'package:tata_saka_app/screens/kontrak_screen.dart';
import 'package:tata_saka_app/screens/laporan_bulanan_screen.dart';
import 'package:tata_saka_app/screens/laporan_mingguan_screen.dart';
import 'package:tata_saka_app/screens/timeline_screen.dart';
import 'package:tata_saka_app/utils/sample_contract_data.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  UserProfileProvider makeProfile({String role = 'Konsultan'}) {
    final prof = UserProfileProvider();
    prof.loginAs(
      RegisteredUser(
        username: role.toLowerCase(),
        password: 'password123',
        role: role,
        namaLengkap: role == 'Dinas' ? 'Dinas PU' : 'CV. Tata Saka Consultant',
        companyOrAgency: role == 'Dinas' ? 'DPU-PR Kab. Purbalingga' : 'CV. Tata Saka Consultant',
      ),
    );
    return prof;
  }

  Widget wrapApp({
    required Widget child,
    required ContractProvider contractProvider,
    required UserProfileProvider userProfile,
    TimelineProvider? timelineProvider,
    ThemeData? theme,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ContractProvider>.value(value: contractProvider),
        ChangeNotifierProvider<UserProfileProvider>.value(value: userProfile),
        ChangeNotifierProvider<TimelineProvider>.value(
          value: timelineProvider ?? TimelineProvider(),
        ),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.lightTheme,
        home: child,
      ),
    );
  }

  Future<void> runWithoutOverflow(
    WidgetTester tester,
    Size viewport,
    Future<void> Function() body,
  ) async {
    final List<FlutterErrorDetails> errors = [];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
    };
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;

    try {
      await body();
    } finally {
      FlutterError.onError = prevOnError;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }

    expect(
      errors,
      isEmpty,
      reason:
          'Unexpected layout/overflow errors at $viewport: ${errors.map((e) => e.exceptionAsString()).join('\n')}',
    );
  }

  group('Web Action Button Proportions - Laporan Mingguan & Bulanan', () {
    testWidgets(
      'LaporanMingguanScreen Desktop (Light & Dark): proportions, right placement, theme contrast, and no metric cramping',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final contract = SampleContractData.getDemoContract();
        final provider = ContractProvider();
        await provider.addContract(contract);
        final userProf = makeProfile();

        for (final entry in {
          'Light': AppTheme.lightTheme,
          'Dark': AppTheme.darkTheme,
        }.entries) {
          final isDark = entry.key == 'Dark';
          await runWithoutOverflow(tester, const Size(1440, 900), () async {
            await tester.pumpWidget(
              wrapApp(
                contractProvider: provider,
                userProfile: userProf,
                theme: entry.value,
                child: LaporanMingguanScreen(initialContract: contract),
              ),
            );
            await tester.pumpAndSettle();

            // Active contract CTA uses Web wording & proportional desktop height
            expect(find.text('Ganti Kontrak'), findsOneWidget);
            expect(find.text('Ganti'), findsNothing);
            final gantiFinder = find.widgetWithText(OutlinedButton, 'Ganti Kontrak');
            expect(gantiFinder, findsOneWidget);
            expect(tester.getSize(gantiFinder).height, greaterThanOrEqualTo(40.0));

            // Weekly cards use Web wording & hierarchical buttons
            expect(find.text('Edit'), findsWidgets);
            expect(find.text('Buka Laporan'), findsWidgets);
            expect(find.text('Buka'), findsNothing);

            final firstEdit = find.widgetWithText(OutlinedButton, 'Edit').first;
            final firstOpen =
                find.widgetWithText(ElevatedButton, 'Buka Laporan').first;
            final editRect = tester.getRect(firstEdit);
            final openRect = tester.getRect(firstOpen);
            expect(editRect.height, greaterThanOrEqualTo(40.0));
            expect(openRect.height, greaterThanOrEqualTo(40.0));

            // Secondary button is to the left of primary CTA on the right side
            expect(editRect.right, lessThanOrEqualTo(openRect.left));

            // Metrics remain to the left with zero collision or overlap
            final rencanaRect = tester.getRect(find.text('Rencana').first);
            final realisasiRect = tester.getRect(find.text('Realisasi').first);
            final deviasiRect = tester.getRect(find.text('Deviasi').first);
            expect(rencanaRect.right, lessThan(realisasiRect.left));
            expect(realisasiRect.right, lessThan(deviasiRect.left));
            expect(deviasiRect.right, lessThan(editRect.left));

            // Theme check: Primary & Secondary button fills respect Light vs Dark theme tokens
            final ElevatedButton openBtnWidget = tester.widget(firstOpen);
            final bgColor = openBtnWidget.style?.backgroundColor?.resolve({});
            expect(
              bgColor,
              equals(isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
              reason: '${entry.key} mode primary button must match theme token',
            );
            final OutlinedButton editBtnWidget = tester.widget(firstEdit);
            final secondaryBg =
                editBtnWidget.style?.backgroundColor?.resolve({});
            expect(
              secondaryBg,
              equals(
                entry.value.extension<AppSemanticColors>()!.surfaceVariant,
              ),
              reason: '${entry.key} mode secondary button must match theme surfaceVariant',
            );
          });
        }
      },
    );

    testWidgets(
      'LaporanMingguanScreen Desktop Tablet/Narrow (900x800): wraps buttons below metrics cleanly without overlap',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final contract = SampleContractData.getDemoContract();
        final provider = ContractProvider();
        await provider.addContract(contract);
        final userProf = makeProfile();

        await runWithoutOverflow(tester, const Size(900, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              child: LaporanMingguanScreen(initialContract: contract),
            ),
          );
          await tester.pumpAndSettle();

          final editRect =
              tester.getRect(find.widgetWithText(OutlinedButton, 'Edit').first);
          final openRect = tester.getRect(
            find.widgetWithText(ElevatedButton, 'Buka Laporan').first,
          );
          final deviasiRect = tester.getRect(find.text('Deviasi').first);

          expect(editRect.top, greaterThanOrEqualTo(deviasiRect.bottom));
          expect(openRect.top, greaterThanOrEqualTo(deviasiRect.bottom));
          expect(editRect.height, greaterThanOrEqualTo(40.0));
          expect(openRect.height, greaterThanOrEqualTo(40.0));
        });
      },
    );

    testWidgets(
      'LaporanBulananScreen Desktop (Light & Dark): Tanda Tangan, Buka Laporan, Ganti Kontrak proportions & Dinas role guard',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final contract = SampleContractData.getDemoContract();
        final provider = ContractProvider();
        await provider.addContract(contract);

        for (final entry in {
          'Light': AppTheme.lightTheme,
          'Dark': AppTheme.darkTheme,
        }.entries) {
          final isDark = entry.key == 'Dark';
          await runWithoutOverflow(tester, const Size(1440, 900), () async {
            await tester.pumpWidget(
              wrapApp(
                contractProvider: provider,
                userProfile: makeProfile(role: 'Konsultan'),
                theme: entry.value,
                child: LaporanBulananScreen(initialContract: contract),
              ),
            );
            await tester.pumpAndSettle();

            final gantiFinder =
                find.widgetWithText(OutlinedButton, 'Ganti Kontrak');
            expect(gantiFinder, findsOneWidget);
            expect(tester.getSize(gantiFinder).height, greaterThanOrEqualTo(40.0));

            final signFinder =
                find.widgetWithText(OutlinedButton, 'Tanda Tangan').first;
            final openFinder =
                find.widgetWithText(ElevatedButton, 'Buka Laporan').first;
            final signRect = tester.getRect(signFinder);
            final openRect = tester.getRect(openFinder);
            expect(signRect.height, greaterThanOrEqualTo(40.0));
            expect(openRect.height, greaterThanOrEqualTo(40.0));
            expect(signRect.right, lessThanOrEqualTo(openRect.left));

            final deviasiRect = tester.getRect(find.text('Deviasi').first);
            expect(deviasiRect.right, lessThan(signRect.left));

            final ElevatedButton openBtnWidget = tester.widget(openFinder);
            final bgColor = openBtnWidget.style?.backgroundColor?.resolve({});
            expect(
              bgColor,
              equals(isDark ? AppColors.darkPrimary : AppColors.lightPrimary),
            );
          });
        }

        // Role Dinas must NOT render Tanda Tangan on desktop either
        await runWithoutOverflow(tester, const Size(1440, 900), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: makeProfile(role: 'Dinas'),
              child: LaporanBulananScreen(initialContract: contract),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Tanda Tangan'), findsNothing);
          expect(find.widgetWithText(ElevatedButton, 'Buka Laporan'), findsWidgets);
        });
      },
    );

    testWidgets(
      'LaporanBulananScreen Desktop Narrow (900x800) & Modal toolbar buttons render cleanly without overlap',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final contract = SampleContractData.getDemoContract();
        final provider = ContractProvider();
        await provider.addContract(contract);
        final userProf = makeProfile(role: 'Konsultan');

        await runWithoutOverflow(tester, const Size(900, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              child: LaporanBulananScreen(initialContract: contract),
            ),
          );
          await tester.pumpAndSettle();

          final signRect = tester.getRect(
            find.widgetWithText(OutlinedButton, 'Tanda Tangan').first,
          );
          final openRect = tester.getRect(
            find.widgetWithText(ElevatedButton, 'Buka Laporan').first,
          );
          final deviasiRect = tester.getRect(find.text('Deviasi').first);

          expect(signRect.top, greaterThanOrEqualTo(deviasiRect.bottom));
          expect(openRect.top, greaterThanOrEqualTo(deviasiRect.bottom));
          expect(signRect.height, greaterThanOrEqualTo(40.0));
          expect(openRect.height, greaterThanOrEqualTo(40.0));

          // Open monthly modal -> check toolbar actions (Tanda Tangan & Export PDF)
          await tester.tap(
            find.widgetWithText(ElevatedButton, 'Buka Laporan').first,
          );
          await tester.pumpAndSettle();
          expect(
            tester
                .getSize(find.widgetWithText(ElevatedButton, 'Export PDF').first)
                .height,
            greaterThanOrEqualTo(36.0),
          );
        });
      },
    );

    testWidgets(
      'Mobile viewport (< 900px): preserves original mobile labels (Ganti, Buka) and excludes WebActionButton',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final contract = SampleContractData.getDemoContract();
        final provider = ContractProvider();
        await provider.addContract(contract);
        final userProf = makeProfile();

        await runWithoutOverflow(tester, const Size(380, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              child: LaporanMingguanScreen(initialContract: contract),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Ganti'), findsOneWidget);
          expect(find.text('Ganti Kontrak'), findsNothing);
          expect(find.text('Buka'), findsWidgets);
          expect(find.text('Buka Laporan'), findsNothing);
          expect(find.byType(WebActionButton), findsNothing);
        });

        await runWithoutOverflow(tester, const Size(380, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              child: LaporanBulananScreen(initialContract: contract),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Ganti'), findsOneWidget);
          expect(find.text('Ganti Kontrak'), findsNothing);
          expect(find.text('Buka'), findsWidgets);
          expect(find.text('Buka Laporan'), findsNothing);
          expect(find.byType(WebActionButton), findsNothing);
        });
      },
    );
  });

  group('Audited Web Pages Action Buttons Consistency', () {
    testWidgets(
      'KontrakScreen Desktop & DataLaporanScreen Desktop render proportional WebActionButtons without overflow',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final contract = SampleContractData.getDemoContract();
        final provider = ContractProvider();
        await provider.addContract(contract);
        final userProf = makeProfile();

        // KontrakScreen Desktop
        await runWithoutOverflow(tester, const Size(1280, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              child: const KontrakScreen(),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Tambah Kontrak Baru'), findsOneWidget);
          expect(find.text('Buka Kontrak'), findsOneWidget);
          expect(find.text('Edit'), findsOneWidget);
          expect(find.byTooltip('Hapus Kontrak'), findsOneWidget);
          expect(find.byIcon(Icons.more_vert), findsNothing);
          expect(
            tester.getSize(find.widgetWithText(ElevatedButton, 'Buka Kontrak')).height,
            greaterThanOrEqualTo(40.0),
          );
        });

        // DataLaporanScreen Desktop
        await runWithoutOverflow(tester, const Size(1280, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              child: const DataLaporanScreen(),
            ),
          );
          await tester.pumpAndSettle();

          final laporanBtn = find.widgetWithText(OutlinedButton, 'Laporan').first;
          expect(laporanBtn, findsOneWidget);
          expect(tester.getSize(laporanBtn).height, greaterThanOrEqualTo(36.0));
        });
      },
    );

    testWidgets(
      'DetailDataLaporanScreen, KelolaAddendumScreen, TimelineScreen render proportional Web buttons on Desktop',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final contract = SampleContractData.getDemoContract();
        final provider = ContractProvider();
        await provider.addContract(contract);
        final userProf = makeProfile();
        final timelineProv = TimelineProvider();

        // DetailDataLaporanScreen
        await runWithoutOverflow(tester, const Size(1280, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              timelineProvider: timelineProv,
              child: DetailDataLaporanScreen(
                contract: contract,
                kegiatanIndex: 0,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final viewBtn = find
              .widgetWithText(ElevatedButton, 'Buka & Lihat Dokumen Laporan');
          if (viewBtn.evaluate().isNotEmpty) {
            expect(
              tester.getSize(viewBtn.first).height,
              greaterThanOrEqualTo(40.0),
            );
            expect(find.widgetWithText(OutlinedButton, 'Edit'), findsWidgets);
            expect(find.byTooltip('Hapus Laporan'), findsWidgets);
          }
        });

        // KelolaAddendumScreen
        await runWithoutOverflow(tester, const Size(1280, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              timelineProvider: timelineProv,
              child: KelolaAddendumScreen(
                contract: contract,
                kegiatanIndex: 0,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final addBtn =
              find.widgetWithText(OutlinedButton, 'Buat Addendum Baru');
          expect(addBtn, findsOneWidget);
          expect(tester.getSize(addBtn).height, greaterThanOrEqualTo(36.0));
        });

        // TimelineScreen
        await runWithoutOverflow(tester, const Size(1280, 800), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              timelineProvider: timelineProv,
              child: const TimelineScreen(),
            ),
          );
          await tester.pumpAndSettle();
        });

        // DetailKegiatanScreen
        await runWithoutOverflow(tester, const Size(1280, 3200), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: userProf,
              timelineProvider: timelineProv,
              child: DetailKegiatanScreen(
                contract: contract,
                kegiatanIndex: 0,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Kelola Rincian Pekerjaan (RKK)'), findsOneWidget);
          final rkkBtn = find.ancestor(
            of: find.text('Kelola Rincian Pekerjaan (RKK)'),
            matching: find.byWidgetPredicate((w) => w is OutlinedButton),
          );
          expect(rkkBtn, findsOneWidget);
          expect(tester.getSize(rkkBtn).height, greaterThanOrEqualTo(40.0));
        });

        // DashboardScreen for Kontraktor ('Lihat Detail Kegiatan' CTA)
        final kontraktorProf = UserProfileProvider();
        kontraktorProf.loginAs(
          const RegisteredUser(
            username: 'kontraktor',
            password: 'password123',
            role: 'Kontraktor',
            namaLengkap: 'CV. DIVAN INSAN CEMERLANG',
            companyOrAgency: 'CV. DIVAN INSAN CEMERLANG',
          ),
        );
        await runWithoutOverflow(tester, const Size(1280, 1400), () async {
          await tester.pumpWidget(
            wrapApp(
              contractProvider: provider,
              userProfile: kontraktorProf,
              timelineProvider: timelineProv,
              child: const DashboardScreen(),
            ),
          );
          await tester.pumpAndSettle();

          final kegBtn = find.widgetWithText(
            OutlinedButton,
            'Lihat Detail Kegiatan',
          );
          expect(kegBtn, findsWidgets);
          expect(tester.getSize(kegBtn.first).height, greaterThanOrEqualTo(36.0));
        });
      },
    );
  });
}
