import 'dart:async';
import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/services/auth_service.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/screens/buat_laporan_screen.dart';
import 'package:tata_saka_app/screens/detail_kegiatan_screen.dart';
import 'package:tata_saka_app/screens/detail_kontrak_screen.dart';
import 'package:tata_saka_app/screens/kontrak_screen.dart';
import 'package:tata_saka_app/screens/data_laporan_screen.dart';
import 'package:tata_saka_app/screens/laporan_screen.dart';
import 'package:tata_saka_app/screens/login_screen.dart';

import 'laporan_mingguan_screen.dart';

import 'package:tata_saka_app/screens/laporan_bulanan_screen.dart';
import 'package:tata_saka_app/screens/timeline_screen.dart';
import 'package:tata_saka_app/screens/pengaturan_screen.dart';
import 'package:tata_saka_app/screens/setting_screen.dart';
import 'package:tata_saka_app/screens/keamanan_screen.dart';
import 'package:tata_saka_app/screens/edit_profil_screen.dart';
import 'package:tata_saka_app/screens/panduan_faq_screen.dart';
import 'package:tata_saka_app/screens/kelola_addendum_screen.dart';
import 'package:intl/intl.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/models/timeline_event_model.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/floating_glass_bottom_nav.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';
import 'package:tata_saka_app/utils/contract_access.dart';
import 'package:tata_saka_app/utils/progress_calculator.dart';
import 'package:tata_saka_app/utils/web_navigation.dart';

class DashboardScreen extends StatefulWidget {
  final String? initialMenu;
  const DashboardScreen({super.key, this.initialMenu});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Timer? _timer;
  int _currentPage = 0;
  String _activeWebMenu = 'dashboard';
  final List<String> _webMenuHistory = ['dashboard'];

  static String? _normalizeMenuFromUrl(String route) {
    final clean = route.replaceAll('#', '').trim();
    final uri = Uri.tryParse(clean);
    if (uri == null) return null;
    final path = uri.path.replaceAll('/', '').trim();
    if (path.isEmpty || path == 'main' || path == 'dashboard') {
      return 'dashboard';
    }
    const validMenus = {
      'kontrak',
      'kegiatan',
      'laporan',
      'buat_laporan',
      'buat-laporan',
      'data_laporan',
      'data-laporan',
      'laporan_harian',
      'laporan-harian',
      'laporan_mingguan',
      'laporan-mingguan',
      'laporan_bulanan',
      'laporan-bulanan',
      'timeline',
      'akun',
      'pengaturan',
      'keamanan',
      'edit_profil',
      'edit-profil',
      'panduan_faq',
      'panduan-faq',
    };
    if (validMenus.contains(path)) {
      final norm = path.replaceAll('-', '_');
      return norm == 'data_laporan' ? 'laporan_harian' : norm;
    }
    final qMenu = uri.queryParameters['menu'];
    if (qMenu != null && validMenus.contains(qMenu)) {
      final norm = qMenu.replaceAll('-', '_');
      return norm == 'data_laporan' ? 'laporan_harian' : norm;
    }
    return null;
  }

  void _onWebMenuSelected(String menuKey) {
    if (GoRouter.maybeOf(context) != null) {
      goTopLevelRoute(context, WebDashboardLayout.routeForMenu(menuKey));
      return;
    }
    if (_activeWebMenu == menuKey) return;
    setState(() {
      if (_webMenuHistory.isEmpty || _webMenuHistory.last != menuKey) {
        _webMenuHistory.add(menuKey);
      }
      _activeWebMenu = menuKey;
    });
  }

  void _onWebBack() {
    if (GoRouter.maybeOf(context) != null) {
      goBackWithShellHistory(context, fallback: '/dashboard');
      return;
    }
    setState(() {
      if (_webMenuHistory.length > 1) {
        _webMenuHistory.removeLast();
        _activeWebMenu = _webMenuHistory.last;
      } else {
        _activeWebMenu = 'dashboard';
        _webMenuHistory
          ..clear()
          ..add('dashboard');
      }
    });
  }

  Widget? _destinationForMenu(String menuKey, UserProfileProvider userProf) {
    switch (menuKey) {
      case 'kontrak':
      case 'kegiatan':
        return const KontrakScreen();
      case 'laporan':
        return const LaporanScreen();
      case 'buat_laporan':
        return const BuatLaporanScreen();
      case 'data_laporan':
      case 'laporan_harian':
        return const DataLaporanScreen();
      case 'laporan_mingguan':
        return const LaporanMingguanScreen();
      case 'laporan_bulanan':
        return const LaporanBulananScreen();
      case 'timeline':
        return const TimelineScreen();
      case 'akun':
        return const SettingScreen();
      case 'pengaturan':
        return const PengaturanScreen();
      case 'keamanan':
        return const KeamananScreen();
      case 'edit_profil':
        return const EditProfilScreen();
      case 'panduan_faq':
        return PanduanFaqScreen(
          role: userProf.isKontraktor
              ? 'kontraktor'
              : (userProf.isKonsultan
                    ? 'konsultan'
                    : (userProf.isDinas ? 'dinas' : null)),
        );
      case 'dashboard':
      default:
        return null;
    }
  }

  void _navigateFromSidebar(
    String menuKey,
    Widget? destination, {
    bool isDrawer = false,
  }) {
    if (isDrawer) Navigator.pop(context);
    if (GoRouter.maybeOf(context) != null) {
      goTopLevelRoute(context, WebDashboardLayout.routeForMenu(menuKey));
      return;
    }
    if (menuKey == 'dashboard' || ResponsiveBreakpoints.isDesktop(context)) {
      setState(() {
        if (_webMenuHistory.isEmpty || _webMenuHistory.last != menuKey) {
          _webMenuHistory.add(menuKey);
        }
        _activeWebMenu = menuKey;
      });
    } else if (destination != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
    }
  }

  String _getHeaderTitle(UserProfileProvider userProf) {
    switch (_activeWebMenu) {
      case 'kontrak':
        return userProf.tr('nav_kontrak');
      case 'kegiatan':
        return userProf.tr('nav_kegiatan_saya');
      case 'rab':
      case 'rab_boq':
        return 'RAB / BoQ (Rencana Kerja)';
      case 'addendum':
      case 'addendum_cco':
        return 'Addendum CCO & Tambah Kurang';
      case 'laporan':
        return 'Laporan Proyek';
      case 'buat_laporan':
        return 'Buat Laporan Harian';
      case 'data_laporan':
      case 'laporan_harian':
        return 'Laporan Harian';
      case 'laporan_mingguan':
        return 'Laporan Mingguan Proyek';
      case 'laporan_bulanan':
        return 'Laporan Bulanan Supervisi';
      case 'timeline':
        return 'Timeline & Histori Proyek';
      case 'akun':
        return userProf.tr('nav_account');
      case 'pengaturan':
        return 'Pengaturan Akun';
      case 'keamanan':
        return 'Keamanan & Sandi';
      case 'edit_profil':
        return 'Edit Profil Pengguna';
      case 'panduan_faq':
        return 'Panduan & FAQ';
      case 'dashboard':
      default:
        return userProf.isKontraktor
            ? 'Dashboard Kontraktor'
            : userProf.tr('nav_dashboard');
    }
  }

  Widget _buildActiveWebContent(
    BuildContext context,
    UserProfileProvider userProf,
    List<ContractModel> contracts,
    Widget defaultDashboardBody,
  ) {
    switch (_activeWebMenu) {
      case 'kontrak':
      case 'kegiatan':
        return const KontrakScreen(isEmbedded: true);
      case 'rab':
      case 'rab_boq':
        if (contracts.isNotEmpty) {
          return DetailKontrakScreen(
            contract: contracts.first,
            isEmbedded: true,
          );
        }
        return const KontrakScreen(isEmbedded: true);
      case 'addendum':
      case 'addendum_cco':
        if (contracts.isNotEmpty && contracts.first.kegiatans.isNotEmpty) {
          return KelolaAddendumScreen(
            contract: contracts.first,
            kegiatanIndex: 0,
            isEmbedded: true,
          );
        }
        return const KontrakScreen(isEmbedded: true);
      case 'laporan':
        return const LaporanScreen(isEmbedded: true);
      case 'buat_laporan':
        return const BuatLaporanScreen(isEmbedded: true);
      case 'data_laporan':
      case 'laporan_harian':
        return const DataLaporanScreen(isEmbedded: true);
      case 'laporan_mingguan':
        return const LaporanMingguanScreen(isEmbedded: true);
      case 'laporan_bulanan':
        return const LaporanBulananScreen(isEmbedded: true);
      case 'timeline':
        return const TimelineScreen(isEmbedded: true);
      case 'akun':
        return const SettingScreen(isEmbedded: true);
      case 'pengaturan':
        return const PengaturanScreen(isEmbedded: true);
      case 'keamanan':
        return const KeamananScreen(isEmbedded: true);
      case 'edit_profil':
        return const EditProfilScreen(isEmbedded: true);
      case 'panduan_faq':
        return PanduanFaqScreen(
          role: userProf.isKontraktor
              ? 'kontraktor'
              : (userProf.role.toLowerCase() == 'konsultan'
                    ? 'konsultan'
                    : (userProf.isDinas ? 'dinas' : null)),
        );
      case 'dashboard':
      default:
        return defaultDashboardBody;
    }
  }

  void _handleLogout(BuildContext context, {bool isDrawer = false}) {
    if (isDrawer) Navigator.pop(context);
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text(
          'Konfirmasi Keluar',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun ini?',
          style: TextStyle(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            style: ResponsiveBreakpoints.isDesktop(dialogCtx)
                ? WebButtonStyles.secondary(
                    dialogCtx,
                    size: WebButtonSize.dialog,
                  )
                : null,
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ResponsiveBreakpoints.isDesktop(dialogCtx)
                ? WebButtonStyles.danger(
                    dialogCtx,
                    size: WebButtonSize.dialog,
                  )
                : ElevatedButton.styleFrom(
                    backgroundColor: dialogCtx.semantic.danger,
                    foregroundColor: dialogCtx.semantic.onDanger,
                  ),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              try {
                final userProf = context.read<UserProfileProvider>();
                await userProf.logout();
              } catch (_) {}
              if (!context.mounted) return;
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                Router.neglect(context, () => router.go('/login'));
              } else {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              }
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _startTimer();
    final hasRouter = GoRouter.maybeOf(context) != null;
    final startMenu =
        widget.initialMenu ??
        (kIsWeb && hasRouter ? _normalizeMenuFromUrl(getInitialWebRoute()) : null) ??
        'dashboard';
    _activeWebMenu = startMenu;
    _webMenuHistory.clear();
    _webMenuHistory.add(startMenu);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final contracts = context.read<ContractProvider>().contracts;
        context.read<TimelineProvider>().syncWithContracts(contracts);
      } catch (_) {}
    });
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMenu != null &&
        widget.initialMenu != oldWidget.initialMenu) {
      final newMenu = _normalizeMenuFromUrl(widget.initialMenu!) ?? 'dashboard';
      if (_activeWebMenu != newMenu) {
        _activeWebMenu = newMenu;
      }
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (!mounted) return;
      final contractCount = Provider.of<ContractProvider>(
        context,
        listen: false,
      ).contracts.length;
      if (contractCount > 1) {
        setState(() {
          _currentPage = (_currentPage + 1) % contractCount;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Architectural corporate key-value tag for displaying account role cleanly
  /// in the Welcome Card without generic rounded pastel dot-pills.
  Widget _buildRoleTag(BuildContext context, String roleLabel) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? semantic.surfaceVariant : colorScheme.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark
              ? colorScheme.outline
              : colorScheme.primary.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: isDark ? semantic.brandBlue : colorScheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                alignment: Alignment.center,
                child: Text(
                  'ROLE',
                  style: TextStyle(
                    color: isDark ? Colors.white : colorScheme.onPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    height: 1.1,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                child: Text(
                  roleLabel,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context);
    } catch (_) {
      userProf = null;
    }
    final safeUserProf = userProf ?? UserProfileProvider();
    final provider = Provider.of<ContractProvider>(context);
    final allContracts = provider.contracts;
    TimelineProvider? timelineProv;
    try {
      timelineProv = Provider.of<TimelineProvider>(context);
    } catch (_) {
      timelineProv = null;
    }

    // ─── ROLE KONTRAKTOR: TAMPILAN KHUSUS KEGIATAN TANPA DATA KONTRAK LAIN ───
    if (safeUserProf.isKontraktor) {
      return _buildContractorDashboard(
        context,
        safeUserProf,
        allContracts,
        timelineProv,
      );
    }

    // Filter Kontrak untuk Dinas: hanya kontrak terkait dinas tersebut
    final List<ContractModel> contracts;
    if (safeUserProf.isDinas) {
      contracts = allContracts.where((c) {
        return c.isOwnedByDinas(
          dinasUserUid: safeUserProf.uid,
          companyOrAgency: safeUserProf.companyOrAgency,
          userFullName: safeUserProf.namaLengkap,
        );
      }).toList();
    } else {
      contracts = allContracts;
    }

    final int totalKontrak = contracts.length;
    final int kontrakAktif = contracts
        .where((c) => c.status != 'Selesai')
        .length;
    final int kontrakSelesai = contracts
        .where((c) => c.status == 'Selesai')
        .length;

    final bool isWeb = ResponsiveBreakpoints.isDesktop(context);
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final int safePageIndex = contracts.isEmpty
        ? 0
        : _currentPage.clamp(0, contracts.length - 1);
    final String roleLabel = safeUserProf.role.isNotEmpty
        ? (safeUserProf.role[0].toUpperCase() +
              safeUserProf.role.substring(1).toLowerCase())
        : 'Konsultan';
    final String baseSubtitle = safeUserProf.isDinas
        ? safeUserProf.tr('dash_subtitle_dinas')
        : safeUserProf.tr('dash_subtitle_konsultan');

    final double basePad = isWeb ? 24.0 : 18.0;
    final Widget mainBody = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        basePad,
        basePad,
        basePad,
        basePad + SakaFloatingNavScope.bottomInsetOf(context),
      ),
      child: SakaCenteredContent(
        maxWidth: 1240,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Structured Welcome Hero Section
            SakaSurfaceCard(
              borderRadius: 18,
              accentTopColor: semantic.brandBlue,
              accentTopHeight: 3.5,
              padding: EdgeInsets.all(isWeb ? 24 : 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          safeUserProf.tr('dash_welcome'),
                          style: TextStyle(
                            color: semantic.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          safeUserProf.namaLengkap,
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: isWeb ? 24 : 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _buildRoleTag(context, roleLabel),
                            Text(
                              baseSubtitle,
                              style: TextStyle(
                                color: semantic.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (safeUserProf.companyOrAgency.trim().isNotEmpty) ...[
                              Text(
                                '·',
                                style: TextStyle(
                                  color: semantic.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                safeUserProf.companyOrAgency.trim(),
                                style: TextStyle(
                                  color: semantic.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    width: isWeb ? 60 : 52,
                    height: isWeb ? 60 : 52,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: semantic.documentPaper,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colorScheme.outline,
                        width: 1,
                      ),
                      boxShadow: isDark
                          ? const []
                          : [
                              BoxShadow(
                                color: semantic.elevatedShadow.withValues(
                                  alpha: 0.08,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Image.asset(
                      'assets/images/logoRev.png',
                      fit: BoxFit.contain,
                      cacheWidth: 160,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.business,
                        color: semantic.documentInk,
                        size: 26,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 2. 3 Grid Stats (SAKA-REP KPI Cards)
            Row(
              children: [
                Expanded(
                  child: SakaStatCard(
                    title: safeUserProf.tr('dash_total_kontrak'),
                    value: totalKontrak.toString(),
                    icon: Icons.folder_outlined,
                    iconBgColor: colorScheme.primaryContainer,
                    iconColor: colorScheme.primary,
                    compact: !isWeb,
                  ),
                ),
                SizedBox(width: isWeb ? 16 : 10),
                Expanded(
                  child: SakaStatCard(
                    title: safeUserProf.tr('dash_kontrak_aktif'),
                    value: kontrakAktif.toString(),
                    icon: Icons.trending_up_rounded,
                    iconBgColor: semantic.successContainer,
                    iconColor: semantic.success,
                    compact: !isWeb,
                  ),
                ),
                SizedBox(width: isWeb ? 16 : 10),
                Expanded(
                  child: SakaStatCard(
                    title: safeUserProf.tr('dash_kontrak_selesai'),
                    value: kontrakSelesai.toString(),
                    icon: Icons.check_circle_outline_rounded,
                    iconBgColor: semantic.surfaceVariant,
                    iconColor: semantic.textSecondary,
                    compact: !isWeb,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 26),

            // 3. Contract Progress Showcase (Adaptive Height, No Truncation)
            if (contracts.isNotEmpty) ...[
              SakaSectionHeader(
                title: 'Progres Kontrak',
                badgeText: '${contracts.length} Kontrak',
                accentColor: colorScheme.primary,
                trailing: contracts.length > 1
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Kontrak Sebelumnya',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setState(() {
                                _currentPage =
                                    (safePageIndex - 1 + contracts.length) %
                                    contracts.length;
                              });
                            },
                            icon: Icon(
                              Icons.chevron_left_rounded,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            '${safePageIndex + 1} / ${contracts.length}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: semantic.textSecondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Kontrak Berikutnya',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              setState(() {
                                _currentPage =
                                    (safePageIndex + 1) % contracts.length;
                              });
                            },
                            icon: Icon(
                              Icons.chevron_right_rounded,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onHorizontalDragEnd: contracts.length > 1
                    ? (details) {
                        final vx = details.primaryVelocity ?? 0;
                        if (vx < -150) {
                          setState(() {
                            _currentPage =
                                (safePageIndex + 1) % contracts.length;
                          });
                        } else if (vx > 150) {
                          setState(() {
                            _currentPage =
                                (safePageIndex - 1 + contracts.length) %
                                contracts.length;
                          });
                        }
                      }
                    : null,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: KeyedSubtree(
                    key: ValueKey('dash_contract_${contracts[safePageIndex].id}'),
                    child: _buildCarouselCard(contracts[safePageIndex]),
                  ),
                ),
              ),
              if (contracts.length > 1) ...[
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    contracts.length,
                    (index) => InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _currentPage = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        width: safePageIndex == index ? 26 : 8,
                        height: 6,
                        decoration: BoxDecoration(
                          color: safePageIndex == index
                              ? colorScheme.primary
                              : colorScheme.outline,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ] else ...[
              const SakaEmptyState(
                icon: Icons.inbox_outlined,
                title: 'Belum ada kontrak',
                description:
                    'Data kontrak pengawasan atau perencanaan yang aktif akan tampil di sini.',
              ),
            ],

            const SizedBox(height: 30),
            _buildRecentActivitiesSection(
              context,
              safeUserProf,
              timelineProv,
              contracts,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );

    if (isWeb) {
      if (WebShellScope.isInside(context)) {
        return mainBody;
      }
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
            return;
          }
          if (_activeWebMenu != 'dashboard') {
            _onWebBack();
          }
        },
        child: WebDashboardLayout(
          title: _activeWebMenu != 'dashboard'
              ? _getHeaderTitle(safeUserProf)
              : safeUserProf.tr('nav_dashboard'),
          activeMenu: _activeWebMenu,
          showBackButton: _activeWebMenu != 'dashboard',
          onBack: _onWebBack,
          onMenuSelected: _onWebMenuSelected,
          child: _buildActiveWebContent(
            context,
            safeUserProf,
            contracts,
            mainBody,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colorScheme.outline),
        ),
        leading: Builder(
          builder: (scaffoldCtx) => IconButton(
            icon: Icon(Icons.menu, color: colorScheme.onSurface),
            tooltip: 'Buka Menu',
            onPressed: () {
              Scaffold.of(scaffoldCtx).openDrawer();
            },
          ),
        ),
        title: Text(
          safeUserProf.tr('nav_dashboard'),
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      drawer: _buildWebSidebar(context, userProf: safeUserProf, isDrawer: true),
      body: mainBody,
    );
  }

  /// Label waktu relatif yang benar: Hari ini / Kemarin / tanggal lengkap.
  static String _relativeTimeLabel(String? tglStr, String? jam) {
    final tgl = DateTime.tryParse(tglStr ?? '');
    if (tgl == null) return (jam != null && jam.isNotEmpty) ? jam : '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(tgl.year, tgl.month, tgl.day);
    if (day == today) {
      return (jam != null && jam.isNotEmpty) ? 'Hari ini • $jam' : 'Hari ini';
    }
    if (day == today.subtract(const Duration(days: 1))) {
      return (jam != null && jam.isNotEmpty) ? 'Kemarin • $jam' : 'Kemarin';
    }
    return tglStr ?? '';
  }

  List<Map<String, String>> _extractRecentActivities(
    List<ContractModel> contracts, {
    UserProfileProvider? userProfile,
  }) {
    final List<Map<String, dynamic>> list = [];
    // Jalur cadangan ini dipakai saat timeline kosong; tetap harus mengikuti
    // aturan akses supaya proyek yang tidak ditugaskan tidak bocor.
    final visibleContracts = userProfile == null
        ? contracts
        : ContractAccess.visibleContracts(contracts, userProfile);
    for (final c in visibleContracts) {
      for (final keg in c.kegiatans) {
        if (userProfile != null &&
            userProfile.isKontraktor &&
            !ContractAccess.kegiatanOwnedByKontraktor(
              keg,
              contractorUid: userProfile.uid,
              fullName: userProfile.namaLengkap,
              companyOrAgency: userProfile.companyOrAgency,
              username: userProfile.username,
            )) {
          continue;
        }
        final laporans = keg['laporans'] as List? ?? [];
        for (final rep in laporans) {
          if (rep is Map) {
            final tglStr = rep['tanggal']?.toString() ?? '';
            list.add({
              'title': 'Laporan Harian Ditambahkan',
              'desc':
                  '${rep['tanggalFormatted'] ?? rep['tanggal'] ?? 'Laporan'} - ${keg['namaKegiatan'] ?? c.namaKontrak}',
              'time': _relativeTimeLabel(tglStr, rep['jam']?.toString()),
              'sortTs': DateTime.tryParse(tglStr)?.millisecondsSinceEpoch ?? 0,
            });
          }
        }
        final mingguan = keg['laporanMingguan'] as List? ?? [];
        for (final m in mingguan) {
          if (m is Map) {
            final periode = m['periodeAkhir']?.toString() ?? '';
            final periodeTs =
                DateTime.tryParse(periode)?.millisecondsSinceEpoch ??
                (DateTime.tryParse(m['docCreateTime']?.toString() ?? '')
                        ?.millisecondsSinceEpoch ??
                    0);
            list.add({
              'title': 'Laporan Mingguan Dibuat',
              'desc':
                  'Minggu ke-${m['mingguKe']} - ${keg['namaKegiatan'] ?? c.namaKontrak}',
              'time': periode.isNotEmpty ? periode : 'Minggu ini',
              'sortTs': periodeTs,
            });
          }
        }
        final folders = keg['folders'] as List? ?? [];
        for (final f in folders) {
          if (f is Map) {
            final docs = f['documents'] as List? ?? [];
            for (final d in docs) {
              if (d is Map) {
                final upTs =
                    DateTime.tryParse(d['uploadDate']?.toString() ?? '')
                        ?.millisecondsSinceEpoch ??
                    (d['sortTs'] as num?)?.toInt() ??
                    0;
                list.add({
                  'title': 'Dokumen Diunggah',
                  'desc': 'File "${d['name']}" pada ${f['name']}',
                  'time': (d['uploadDate'] ?? '-').toString(),
                  'sortTs': upTs,
                });
              }
            }
          }
        }
      }
    }
    // Urutkan: terbaru di atas (konsisten dengan Timeline & Histori).
    list.sort(
      (a, b) =>
          ((b['sortTs'] as num?) ?? 0).compareTo((a['sortTs'] as num?) ?? 0),
    );
    return list
        .map(
          (e) => {
            'title': e['title']?.toString() ?? '',
            'desc': e['desc']?.toString() ?? '',
            'time': e['time']?.toString() ?? '',
          },
        )
        .toList();
  }

  Widget _buildCarouselCard(ContractModel contract) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isWeb = ResponsiveBreakpoints.isDesktop(context);
    final int totalKegiatan = contract.kegiatans.length;
    final bool isSelesai = contract.status == 'Selesai';
    final bool isPengawasan = contract.jenisKegiatan.toLowerCase().contains(
      'pengawasan',
    );

    final Color badgeBgColor = isPengawasan
        ? colorScheme.primaryContainer
        : semantic.warningContainer;
    final Color badgeTextColor = isPengawasan
        ? colorScheme.primary
        : semantic.warning;

    final String progressLabel =
        '${contract.progressPercent.toStringAsFixed(contract.progressPercent % 1 == 0 ? 0 : 1)}%';

    void openContractDetail() {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.go('/kontrak/${contract.id}?tab=0', extra: contract);
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailKontrakScreen(contract: contract),
          ),
        );
      }
    }

    return SakaSurfaceCard(
      enableHover: isWeb,
      borderRadius: 18,
      accentTopColor: isPengawasan ? semantic.brandBlue : semantic.warning,
      accentTopHeight: 3.5,
      padding: EdgeInsets.all(isWeb ? 22 : 18),
      onTap: openContractDetail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Full wrapping contract title + status/category badges
          LayoutBuilder(
            builder: (context, constraints) {
              final bool sideBySide = constraints.maxWidth >= 560;
              final titleWidget = Text(
                contract.namaKontrak,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: isWeb ? 17 : 15.5,
                  height: 1.35,
                  letterSpacing: -0.25,
                  color: colorScheme.onSurface,
                ),
              );
              final badgesWidget = Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  SakaStatusBadge(
                    label: contract.jenisKegiatan,
                    foregroundColor: badgeTextColor,
                    backgroundColor: badgeBgColor,
                    fontSize: 11,
                  ),
                  SakaStatusBadge(
                    label: isSelesai ? 'Selesai' : 'Aktif',
                    foregroundColor:
                        isSelesai ? semantic.success : semantic.accent,
                    backgroundColor: isSelesai
                        ? semantic.successContainer
                        : semantic.accentContainer,
                    showDot: true,
                    fontSize: 11,
                  ),
                ],
              );

              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: titleWidget),
                    const SizedBox(width: 14),
                    badgesWidget,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleWidget,
                  const SizedBox(height: 10),
                  badgesWidget,
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: colorScheme.outline),
          const SizedBox(height: 16),
          // Progress & Contract Metrics Row
          LayoutBuilder(
            builder: (context, constraints) {
              final progressRing = Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: semantic.surfaceVariant.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.outline),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 82,
                      width: 82,
                      child: CircularProgressIndicator(
                        value: contract.progressFisik,
                        strokeWidth: 8,
                        backgroundColor: colorScheme.outline.withValues(
                          alpha: 0.45,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colorScheme.primary,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          progressLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                            color: colorScheme.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'Progres',
                          style: TextStyle(
                            color: semantic.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );

              final metricsGrid = Wrap(
                spacing: isWeb ? 26 : 18,
                runSpacing: 12,
                children: [
                  _buildContractMetricItem(
                    context,
                    icon: Icons.assignment_outlined,
                    label: 'Total Kegiatan',
                    value: totalKegiatan.toString(),
                    highlight: true,
                  ),
                  if (contract.nomorSpk.trim().isNotEmpty)
                    _buildContractMetricItem(
                      context,
                      icon: Icons.description_outlined,
                      label: 'Nomor SPK',
                      value: contract.nomorSpk,
                    ),
                  if (contract.sumberDana.trim().isNotEmpty)
                    _buildContractMetricItem(
                      context,
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Sumber Dana',
                      value: contract.sumberDana,
                    ),
                  if (contract.nilaiKontrak.trim().isNotEmpty)
                    _buildContractMetricItem(
                      context,
                      icon: Icons.payments_outlined,
                      label: 'Nilai Kontrak',
                      value: contract.nilaiKontrak,
                    ),
                ],
              );

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  progressRing,
                  SizedBox(width: isWeb ? 24 : 16),
                  Expanded(child: metricsGrid),
                  if (isWeb) ...[
                    const SizedBox(width: 12),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: semantic.textSecondary,
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContractMetricItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    bool highlight = false,
  }) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: sem.textSecondary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: sem.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: cs.onSurface,
            fontWeight: highlight ? FontWeight.w900 : FontWeight.w700,
            fontSize: highlight ? 20 : 13.5,
            fontFeatures: highlight
                ? const [FontFeature.tabularFigures()]
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color bgColor,
    Color iconColor,
  ) {
    return SakaStatCard(
      title: title,
      value: value,
      icon: icon,
      iconBgColor: bgColor,
      iconColor: iconColor,
      compact: !ResponsiveBreakpoints.isDesktop(context),
    );
  }

  ({Color fg, Color bg}) _timelineActionColors(
    BuildContext context,
    String actionType,
  ) {
    final semantic = context.semantic;
    final colorScheme = context.colorScheme;
    switch (actionType.toUpperCase()) {
      case 'CREATE':
        return (fg: semantic.success, bg: semantic.successContainer);
      case 'UPDATE':
        return (fg: semantic.warning, bg: semantic.warningContainer);
      case 'DELETE':
        return (fg: semantic.danger, bg: semantic.dangerContainer);
      case 'APPROVE':
        return (fg: semantic.accent, bg: semantic.accentContainer);
      case 'UPLOAD':
        return (fg: semantic.info, bg: semantic.infoContainer);
      default:
        return (fg: colorScheme.primary, bg: colorScheme.primaryContainer);
    }
  }

  String _formatTimelineEventTime(TimelineEventModel event) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDay = DateTime(
      event.timestamp.year,
      event.timestamp.month,
      event.timestamp.day,
    );
    final timeStr = DateFormat('HH:mm').format(event.timestamp);

    if (eventDay == today) {
      return 'Hari ini • $timeStr WIB';
    } else if (eventDay == today.subtract(const Duration(days: 1))) {
      return 'Kemarin • $timeStr WIB';
    } else {
      return '${event.formattedDate} • $timeStr WIB';
    }
  }

  Widget _buildActivityCardFromEvent(
    BuildContext context,
    TimelineEventModel event,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isWeb = ResponsiveBreakpoints.isDesktop(context);
    final actionColors = _timelineActionColors(context, event.actionType);
    final timeLabel = _formatTimelineEventTime(event);
    // Nama pelaku mengikuti profil terbaru (lewat UID), bukan nama lama yang
    // dibekukan saat event dibuat.
    final actorName = Provider.of<TimelineProvider>(context, listen: false)
        .actorDisplayName(event);
    final actorLabel = event.actorRole.isNotEmpty
        ? 'Oleh: $actorName (${event.actorRole})'
        : 'Oleh: $actorName';

    return SakaSurfaceCard(
      enableHover: isWeb,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Timeline node & vertical rail accent
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: actionColors.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: actionColors.fg.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Icon(event.icon, color: actionColors.fg, size: 19),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Container(
                    width: 2,
                    decoration: BoxDecoration(
                      color: actionColors.fg.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: colorScheme.onSurface,
                            fontSize: 13.8,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.surfaceVariant,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: colorScheme.outline),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 12,
                              color: semantic.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              timeLabel,
                              style: TextStyle(
                                color: semantic.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    event.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: semantic.textSecondary,
                      fontSize: 12.8,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.surfaceVariant.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              size: 13,
                              color: semantic.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                actorLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colorScheme.onSurface.withValues(
                                    alpha: 0.85,
                                  ),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (event.entityType.isNotEmpty)
                        SakaStatusBadge(
                          label: event.entityType.replaceAll('_', ' '),
                          foregroundColor: actionColors.fg,
                          backgroundColor: actionColors.bg,
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivitiesSection(
    BuildContext context,
    UserProfileProvider userProf,
    TimelineProvider? timelineProv,
    List<ContractModel> contracts,
  ) {
    final semantic = context.semantic;
    final timelineEvents = timelineProv != null
        ? timelineProv.getFilteredEvents(userProfile: userProf)
        : <TimelineEventModel>[];

    // Samakan urutan dengan Timeline & Histori: event yang tanggalnya masih
    // di depan (mis. laporan bertanggal besok) tidak boleh menimpa aktivitas
    // hari ini di posisi teratas. Di timeline event tersebut jatuh ke grup
    // bulannya, di bawah "HARI INI".
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    final recentEvents = List<TimelineEventModel>.from(timelineEvents)
      ..sort((a, b) {
        final aFuture = a.timestamp.isAfter(endOfToday);
        final bFuture = b.timestamp.isAfter(endOfToday);
        if (aFuture != bFuture) return aFuture ? 1 : -1;
        return b.timestamp.compareTo(a.timestamp);
      });

    final hasTimelineEvents = recentEvents.isNotEmpty;
    final fallbackActivities = !hasTimelineEvents
        ? _extractRecentActivities(contracts, userProfile: userProf)
        : <Map<String, String>>[];

    final hasActivities = hasTimelineEvents || fallbackActivities.isNotEmpty;

    void openTimeline() {
      if (GoRouter.maybeOf(context) != null) {
        goTopLevelRoute(context, '/timeline');
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const TimelineScreen(),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SakaSectionHeader(
          title: 'Aktivitas Terkini',
          accentColor: semantic.brandRed,
          trailing: hasActivities
              ? (ResponsiveBreakpoints.isDesktop(context)
                    ? WebActionButton(
                        label: 'Lihat Semua',
                        trailingIcon: Icons.chevron_right_rounded,
                        variant: WebButtonVariant.subtleText,
                        size: WebButtonSize.toolbar,
                        onPressed: openTimeline,
                      )
                    : InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: openTimeline,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Text(
                            'Lihat Semua',
                            style: TextStyle(
                              color: semantic.accent,
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ))
              : null,
        ),
        const SizedBox(height: 14),
        if (hasTimelineEvents)
          Column(
            children: recentEvents
                .take(5)
                .map(
                  (ev) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildActivityCardFromEvent(context, ev),
                  ),
                )
                .toList(),
          )
        else if (fallbackActivities.isNotEmpty)
          Column(
            children: fallbackActivities
                .take(5)
                .map(
                  (act) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildActivityItem(
                      act['title']!,
                      act['desc']!,
                      act['time']!,
                    ),
                  ),
                )
                .toList(),
          )
        else
          const SakaEmptyState(
            icon: Icons.history_toggle_off,
            title: 'Belum Ada Aktivitas Terkini',
            description:
                'Aktivitas pembuatan laporan dan dokumen akan tercatat di sini secara otomatis.',
          ),
      ],
    );
  }

  Widget _buildActivityItem(String title, String desc, String time) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isWeb = ResponsiveBreakpoints.isDesktop(context);

    return SakaSurfaceCard(
      enableHover: isWeb,
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.folder, color: colorScheme.primary, size: 19),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurface,
                          fontSize: 13.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      time,
                      style: TextStyle(
                        color: semantic.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  desc,
                  style: TextStyle(
                    color: semantic.textSecondary,
                    fontSize: 12.8,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Oleh: CV. Tata Saka Consultant (Konsultan)',
                  style: TextStyle(
                    color: semantic.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DASHBOARD EKSKLUSIF KONTRAKTOR: HANYA MENAMPILKAN KEGIATAN MEREKA SENDIRI
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildContractorDashboard(
    BuildContext context,
    UserProfileProvider userProf,
    List<ContractModel> contracts, [
    TimelineProvider? timelineProv,
  ]) {
    final currentUserUid = AuthService.currentUser?.uid ?? '';
    final List<Map<String, dynamic>> myKegiatans = [];
    final List<int> kegIndices = [];
    final List<ContractModel> parentContracts = [];

    for (final c in contracts) {
      for (int i = 0; i < c.kegiatans.length; i++) {
        final k = c.kegiatans[i];
        if (!ContractAccess.kegiatanOwnedByKontraktor(
          k,
          contractorUid: currentUserUid,
          fullName: userProf.namaLengkap,
          companyOrAgency: userProf.companyOrAgency,
          username: userProf.username,
        )) {
          continue;
        }
        myKegiatans.add(k);
        kegIndices.add(i);
        parentContracts.add(c);
      }
    }

    double sumProgress = 0.0;
    for (int i = 0; i < myKegiatans.length; i++) {
      sumProgress += _calcKegiatanProgress(
        myKegiatans[i],
        contract: parentContracts[i],
      );
    }
    final double avgProgress = myKegiatans.isNotEmpty
        ? (sumProgress / myKegiatans.length)
        : 0.0;

    final bool isWeb = ResponsiveBreakpoints.isDesktop(context);
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    final double contractorBasePad = isWeb ? 24.0 : 18.0;
    final Widget contractorBody = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        contractorBasePad,
        contractorBasePad,
        contractorBasePad,
        contractorBasePad + SakaFloatingNavScope.bottomInsetOf(context),
      ),
      child: SakaCenteredContent(
        maxWidth: 1240,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Section
            SakaSurfaceCard(
              borderRadius: 18,
              accentTopColor: semantic.warning,
              accentTopHeight: 3.5,
              padding: EdgeInsets.all(isWeb ? 22 : 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selamat Datang,',
                          style: TextStyle(
                            color: semantic.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          userProf.namaLengkap,
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: isWeb ? 22 : 18.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _buildRoleTag(context, 'Kontraktor'),
                            Text(
                              'Penyedia Jasa / Kontraktor Pelaksana',
                              style: TextStyle(
                                color: semantic.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (userProf.companyOrAgency.trim().isNotEmpty) ...[
                              Text(
                                '·',
                                style: TextStyle(
                                  color: semantic.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                userProf.companyOrAgency.trim(),
                                style: TextStyle(
                                  color: semantic.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: semantic.accentContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: semantic.accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Icon(
                      Icons.engineering_outlined,
                      color: semantic.accent,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 3 Stat Cards Khusus Kegiatan
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Kegiatan Saya',
                    myKegiatans.length.toString(),
                    Icons.assignment_outlined,
                    colorScheme.primaryContainer,
                    colorScheme.primary,
                  ),
                ),
                SizedBox(width: isWeb ? 16 : 10),
                Expanded(
                  child: _buildStatCard(
                    'Rata-rata Progres',
                    '${avgProgress.toStringAsFixed(1)}%',
                    Icons.trending_up,
                    semantic.successContainer,
                    semantic.success,
                  ),
                ),
                SizedBox(width: isWeb ? 16 : 10),
                Expanded(
                  child: _buildStatCard(
                    'Status',
                    'Aktif',
                    Icons.check_circle_outline,
                    semantic.surfaceVariant,
                    semantic.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),

            // Daftar Kegiatan Pelaksanaan Saya
            SakaSectionHeader(
              title: 'Kegiatan Pelaksanaan Saya',
              badgeText: '${myKegiatans.length} Kegiatan',
              accentColor: semantic.warning,
            ),
            const SizedBox(height: 14),

            if (myKegiatans.isEmpty)
              SakaEmptyState(
                icon: Icons.assignment_late_outlined,
                title: 'Belum Ada Kegiatan Ditugaskan',
                description:
                    'Kegiatan pelaksanaan yang ditugaskan kepada ${userProf.namaLengkap} akan tampil di sini.',
              )
            else
              Column(
                children: List.generate(myKegiatans.length, (idx) {
                  final k = myKegiatans[idx];
                  final parentContract = parentContracts[idx];
                  final kIndex = kegIndices[idx];
                  final prog = _calcKegiatanProgress(
                    k,
                    contract: parentContract,
                  );

                  return SakaSurfaceCard(
                    enableHover: isWeb,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: semantic.accentContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.assignment,
                                color: semantic.accent,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    k['namaKegiatan'] ?? 'Nama Kegiatan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: colorScheme.onSurface,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${k['lokasi'] ?? '-'} • ${k['sumberDana'] ?? 'APBD'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: semantic.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Nilai Kontrak Kegiatan:',
                              style: TextStyle(
                                fontSize: 12,
                                color: semantic.textSecondary,
                              ),
                            ),
                            Text(
                              (k['nilaiKontrak'] ?? '-').toString(),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Progress Bar
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: prog / 100.0,
                                  minHeight: 8,
                                  backgroundColor: semantic.surfaceVariant,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    colorScheme.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '${prog.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: colorScheme.onSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Divider(height: 1, color: colorScheme.outline),
                        const SizedBox(height: 10),
                        if (ResponsiveBreakpoints.isDesktop(context))
                          Align(
                            alignment: Alignment.centerRight,
                            child: WebActionButton(
                              label: 'Lihat Detail Kegiatan',
                              trailingIcon: Icons.arrow_forward_rounded,
                              variant: WebButtonVariant.accentOutlined,
                              size: WebButtonSize.toolbar,
                              onPressed: () {
                                final router = GoRouter.maybeOf(context);
                                if (router != null) {
                                  router.go(
                                    '/kegiatan/${parentContract.id}/$kIndex',
                                    extra: parentContract,
                                  );
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => DetailKegiatanScreen(
                                        contract: parentContract,
                                        kegiatanIndex: kIndex,
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          )
                        else
                          InkWell(
                            onTap: () {
                              final router = GoRouter.maybeOf(context);
                              if (router != null) {
                                router.go(
                                  '/kegiatan/${parentContract.id}/$kIndex',
                                  extra: parentContract,
                                );
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DetailKegiatanScreen(
                                      contract: parentContract,
                                      kegiatanIndex: kIndex,
                                    ),
                                  ),
                                );
                              }
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  'Lihat Detail Kegiatan',
                                  style: TextStyle(
                                    color: semantic.accent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_forward_ios,
                                  size: 12,
                                  color: semantic.accent,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ),
            const SizedBox(height: 24),
            _buildRecentActivitiesSection(
              context,
              userProf,
              timelineProv,
              contracts,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );

    if (isWeb) {
      if (WebShellScope.isInside(context)) {
        return contractorBody;
      }
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
            return;
          }
          if (_activeWebMenu != 'dashboard') {
            _onWebBack();
          }
        },
        child: WebDashboardLayout(
          title: _activeWebMenu != 'dashboard'
              ? _getHeaderTitle(userProf)
              : 'Dashboard Kontraktor',
          activeMenu: _activeWebMenu,
          showBackButton: _activeWebMenu != 'dashboard',
          onBack: _onWebBack,
          onMenuSelected: _onWebMenuSelected,
          child: _buildActiveWebContent(
            context,
            userProf,
            contracts,
            contractorBody,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colorScheme.outline),
        ),
        leading: Builder(
          builder: (scaffoldCtx) => IconButton(
            icon: Icon(Icons.menu, color: colorScheme.onSurface),
            tooltip: 'Buka Menu',
            onPressed: () {
              Scaffold.of(scaffoldCtx).openDrawer();
            },
          ),
        ),
        title: Column(
          children: [
            Text(
              'Dashboard Kontraktor',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              userProf.namaLengkap,
              style: TextStyle(color: semantic.textSecondary, fontSize: 11),
            ),
          ],
        ),
        centerTitle: true,
      ),
      drawer: _buildWebSidebar(context, userProf: userProf, isDrawer: true),
      body: contractorBody,
    );
  }

  double _calcKegiatanProgress(
    Map<String, dynamic> keg, {
    ContractModel? contract,
  }) => ProgressCalculator.calculateKegiatanProgress(keg, contract: contract);

  // ═══════════════════════════════════════════════════════════════════════════
  // ─── SIDEBAR DASHBOARD WEB & MOBILE DRAWER ───
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildWebSidebar(
    BuildContext context, {
    required UserProfileProvider userProf,
    bool isCollapsed = false,
    bool isDrawer = false,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final double sidebarWidth = isDrawer ? 300 : (isCollapsed ? 76 : 260);
    final sidebarBackground = colorScheme.surface;
    final headerDividerColor = colorScheme.outline;
    final mutedIconColor = semantic.textSecondary;
    final activeMenuKey = WebDashboardLayout.resolveActiveMenuKey(
      context,
      fallback: _activeWebMenu,
    );
    final sidebarSections = WebDashboardLayout.sidebarSectionsFor(userProf);

    final Color roleBadgeBg = userProf.isKontraktor
        ? semantic.warningContainer
        : (userProf.isDinas
              ? semantic.successContainer
              : semantic.accentContainer);
    final Color roleBadgeFg = userProf.isKontraktor
        ? semantic.warning
        : (userProf.isDinas ? semantic.success : semantic.accent);

    return Container(
      key: isDrawer ? const ValueKey('mobile_dark_drawer') : null,
      width: sidebarWidth,
      height: double.infinity,
      color: sidebarBackground,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: headerDividerColor, width: 1),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ─── Header: Branding Tata Saka & Collapse Action ───
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCollapsed ? 12 : 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: headerDividerColor, width: 1),
                  ),
                ),
                child: isCollapsed
                    ? Column(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: semantic.documentPaper,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colorScheme.outline,
                                width: 1,
                              ),
                            ),
                            child: Image.asset(
                              'assets/images/logoRev.png',
                              fit: BoxFit.contain,
                              cacheWidth: 160,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.business,
                                color: semantic.documentInk,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          IconButton(
                            icon: Icon(
                              Icons.chevron_right,
                              color: mutedIconColor,
                              size: 20,
                            ),
                            tooltip: 'Buka Sidebar',
                            onPressed: () {
                              WebDashboardLayout.isSidebarOpen.value = true;
                            },
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: semantic.documentPaper,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colorScheme.outline,
                                width: 1,
                              ),
                              boxShadow: isDark
                                  ? const []
                                  : [
                                      BoxShadow(
                                        color: colorScheme.onSurface
                                            .withValues(alpha: 0.06),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: Image.asset(
                              'assets/images/logoRev.png',
                              fit: BoxFit.contain,
                              cacheWidth: 160,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.business,
                                color: semantic.documentInk,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CV. TATA SAKA CONSULTANT',
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'KONSULTAN TEKNIS',
                                  style: TextStyle(
                                    color: semantic.accent,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isDrawer)
                            IconButton(
                              icon: Icon(
                                Icons.chevron_left,
                                color: mutedIconColor,
                                size: 22,
                              ),
                              tooltip: 'Ciutkan Sidebar',
                              onPressed: () {
                                WebDashboardLayout.isSidebarOpen.value = false;
                              },
                            ),
                        ],
                      ),
              ),

              // ─── User Profile Banner ───
              if (!isCollapsed)
                Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: semantic.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.outline,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: colorScheme.primaryContainer,
                        backgroundImage: (!kIsWeb &&
                                userProf.profileImagePath != null &&
                                userProf.profileImagePath!.trim().isNotEmpty)
                            ? FileImage(File(userProf.profileImagePath!))
                            : null,
                        child: (!kIsWeb &&
                                userProf.profileImagePath != null &&
                                userProf.profileImagePath!.trim().isNotEmpty)
                            ? null
                            : Text(
                                userProf.namaLengkap.isNotEmpty
                                    ? userProf.namaLengkap[0].toUpperCase()
                                    : 'U',
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userProf.namaLengkap,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colorScheme.onSurface,
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: roleBadgeBg,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                userProf.role.toUpperCase(),
                                style: TextStyle(
                                  color: roleBadgeFg,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Tooltip(
                    message: '${userProf.namaLengkap} (${userProf.role})',
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: colorScheme.primaryContainer,
                      child: Text(
                        userProf.namaLengkap.isNotEmpty
                            ? userProf.namaLengkap[0].toUpperCase()
                            : 'U',
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),

              // ─── Scrollable Menu Categories ───
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCollapsed ? 8 : 12,
                    vertical: 8,
                  ),
                  children: [
                    for (final section in sidebarSections) ...[
                      _buildSidebarCategory(
                        section.title,
                        isCollapsed,
                        isDrawer,
                      ),
                      for (final item in section.items)
                        _buildSidebarItem(
                          isDrawer: isDrawer,
                          key: item.key,
                          label: item.label,
                          icon: item.mobileIcon,
                          isActive: activeMenuKey == item.key,
                          isCollapsed: isCollapsed,
                          onTap: () => _navigateFromSidebar(
                            item.key,
                            _destinationForMenu(item.key, userProf),
                            isDrawer: isDrawer,
                          ),
                        ),
                      const SizedBox(height: 14),
                    ],
                    const SizedBox(height: 10),
                  ],
                ),
              ),
              // ─── Footer: Tombol Logout ───
              Container(
                padding: EdgeInsets.all(isCollapsed ? 8 : 12),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: headerDividerColor, width: 1),
                  ),
                ),
                child: isCollapsed
                    ? Tooltip(
                        message: 'Keluar / Logout',
                        preferBelow: false,
                        child: InkWell(
                          onTap: () => _handleLogout(context, isDrawer: isDrawer),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 44,
                            width: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: semantic.dangerContainer,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: semantic.danger.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Icon(
                              Icons.logout_rounded,
                              color: semantic.danger,
                              size: 20,
                            ),
                          ),
                        ),
                      )
                    : InkWell(
                        onTap: () => _handleLogout(context, isDrawer: isDrawer),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.dangerContainer,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: semantic.danger.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                color: semantic.danger,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Keluar / Logout',
                                  style: TextStyle(
                                    color: semantic.danger,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarCategory(String title, bool isCollapsed, bool isDrawer) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Divider(
          color: colorScheme.outline,
          height: 1,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 10, top: 10, bottom: 6),
      child: Text(
        title,
        style: TextStyle(
          color: semantic.textSecondary,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildSidebarItem({
    required bool isDrawer,
    required String key,
    required String label,
    required IconData icon,
    required bool isActive,
    required bool isCollapsed,
    required VoidCallback onTap,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final activeBg = colorScheme.primaryContainer;
    final activeBorder = colorScheme.primary;
    final activeIconColor = colorScheme.primary;
    final activeTextColor = colorScheme.primary;
    final inactiveIconColor = semantic.textSecondary;
    final inactiveTextColor = colorScheme.onSurface;

    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Tooltip(
          message: label,
          preferBelow: false,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 44,
              width: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive ? activeBg : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: isActive
                    ? Border.all(
                        color: activeBorder.withValues(alpha: 0.45),
                        width: 1,
                      )
                    : null,
              ),
              child: Icon(
                icon,
                color: isActive ? activeIconColor : inactiveIconColor,
                size: 21,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: isActive
                ? Border.all(
                    color: activeBorder.withValues(alpha: 0.45),
                    width: 1,
                  )
                : null,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isActive ? activeIconColor : inactiveIconColor,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isActive ? activeTextColor : inactiveTextColor,
                    fontSize: 13,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isActive)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
