import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/firebase_options.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/services/local_storage_migration.dart';
import 'package:tata_saka_app/widgets/app_update_banner.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await initializeDateFormatting('id_ID', null);

  // Periksa versi penyimpanan lokal. Tidak menghapus cache, tidak menyentuh
  // sesi Firebase Auth, dan tidak berjalan ulang bila versi sudah terbaru.
  await LocalStorageMigration().run();

  final savedThemeMode = await UserProfileProvider.loadSavedThemeMode();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ContractProvider()),

        ChangeNotifierProvider(
          create: (_) =>
              UserProfileProvider(initialThemeMode: savedThemeMode),
        ),

        ChangeNotifierProvider(create: (_) => TimelineProvider()),
      ],

      child: const TataSakaApp(),
    ),
  );
}

class TataSakaApp extends StatefulWidget {
  const TataSakaApp({super.key});

  @override
  State<TataSakaApp> createState() => _TataSakaAppState();
}

class _TataSakaAppState extends State<TataSakaApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(context.read<UserProfileProvider>());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProfileProvider>(
      builder: (context, userProf, _) {
        return MaterialApp.router(
          title: 'SAKA-REP',
          onGenerateTitle: kIsWeb
              ? (_) => 'SAKA-REP | Sistem Informasi Pengawasan Jalan'
              : null,
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          builder: (context, child) => child == null
              ? const SizedBox.shrink()
              : AppUpdateBanner(
                  child: ResponsiveAppFrame(child: child),
                ),
          themeMode: userProf.flutterThemeMode,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          locale: userProf.language == 'English'
              ? const Locale('en', 'US')
              : const Locale('id', 'ID'),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
        );
      },
    );
  }
}
