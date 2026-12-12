import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/screens/dashboard_screen.dart';
import 'package:tata_saka_app/screens/kontrak_screen.dart';
import 'package:tata_saka_app/screens/laporan_screen.dart';
import 'package:tata_saka_app/screens/setting_screen.dart';
import 'package:tata_saka_app/screens/timeline_screen.dart';
import 'package:tata_saka_app/services/auth_service.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/floating_glass_bottom_nav.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';

class MainLayout extends StatefulWidget {
  final String? initialMenu;
  const MainLayout({super.key, this.initialMenu});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;
  final List<int> _tabHistory = [0];

  void _onTabTapped(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _tabHistory.add(index);
      _currentIndex = index;
    });
  }

  Future<void> _handleDashboardBack() async {
    // 1. Cek apakah ada halaman tertumpuk di Navigator (detail kontrak, buat laporan, dsb)
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    // 2. Cek apakah ada riwayat tab navigasi di dashboard
    if (_tabHistory.length > 1) {
      setState(() {
        _tabHistory.removeLast();
        _currentIndex = _tabHistory.last;
      });
      return;
    }

    // 3. Pengguna berada di halaman utama dashboard (index 0).
    // DILARANG mengembalikan pengguna yang sudah login ke Login / Landing Page!
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda berada di halaman utama Dashboard.'),
          duration: Duration(milliseconds: 1200),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!kIsWeb) {
      final exit = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text(
            'Keluar Aplikasi',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: const Text(
            'Apakah Anda yakin ingin keluar dari aplikasi?',
            style: TextStyle(fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: dialogCtx.semantic.danger,
                foregroundColor: dialogCtx.semantic.onDanger,
              ),
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Keluar'),
            ),
          ],
        ),
      );
      if (exit == true) {
        SystemNavigator.pop();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userProf = context.read<UserProfileProvider>();
      if (!userProf.isInitialized) return;
      if (!userProf.isAuthenticated) {
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          Router.neglect(context, () => router.go('/login'));
        } else {
          Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
        }
        return;
      }
      if (userProf.role.toLowerCase() == 'admin') {
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          Router.neglect(context, () => router.go('/admin'));
        } else {
          Navigator.pushNamedAndRemoveUntil(context, '/admin', (route) => false);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final userProf = context.watch<UserProfileProvider>();
    final isKontraktor = userProf.isKontraktor;

    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final navBg = colorScheme.surface;
    final navBorder = colorScheme.outline;
    final selectedColor = colorScheme.primary;
    final unselectedColor = semantic.textSecondary;

    final lblDashboard = userProf.tr('nav_dashboard');
    final lblKontrak = userProf.tr('nav_kontrak');
    final lblKegiatanSaya = userProf.tr('nav_kegiatan_saya');
    final lblLaporan = userProf.tr('nav_laporan');
    final lblTimeline = userProf.tr('nav_timeline');
    final lblAkun = userProf.tr('nav_akun');

    // Layar & item navbar disesuaikan secara dinamis berdasarkan Role
    final List<Widget> screens;
    final List<BottomNavigationBarItem> navItems;

    if (isKontraktor) {
      // Role Kontraktor: 4 Tab (Tab Laporan DITUTUP TOTAL sesuai Opsi A)
      screens = [
        DashboardScreen(initialMenu: widget.initialMenu),
        const KontrakScreen(), // Beroperasi dalam mode 'Kegiatan Saya'
        const TimelineScreen(),
        const SettingScreen(),
      ];
      navItems = [
        BottomNavigationBarItem(
          icon: const Icon(Icons.home_filled),
          label: lblDashboard,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.assignment_outlined),
          activeIcon: const Icon(Icons.assignment),
          label: lblKegiatanSaya,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.show_chart),
          label: lblTimeline,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.person_outline),
          activeIcon: const Icon(Icons.person),
          label: lblAkun,
        ),
      ];
    } else {
      // Role Konsultan & Dinas: 5 Tab
      screens = [
        DashboardScreen(initialMenu: widget.initialMenu),
        const KontrakScreen(),
        const LaporanScreen(),
        const TimelineScreen(),
        const SettingScreen(),
      ];
      navItems = [
        BottomNavigationBarItem(
          icon: const Icon(Icons.home_filled),
          label: lblDashboard,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.folder_outlined),
          activeIcon: const Icon(Icons.folder),
          label: lblKontrak,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.description_outlined),
          activeIcon: const Icon(Icons.description),
          label: lblLaporan,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.show_chart),
          label: lblTimeline,
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.person_outline),
          activeIcon: const Icon(Icons.person),
          label: lblAkun,
        ),
      ];
    }

    if (_currentIndex >= screens.length) {
      _currentIndex = 0;
    }

    final bool isWeb = ResponsiveBreakpoints.isDesktop(context);
    final bool isFloatingAndroid = !isWeb && useAndroidFloatingGlassNav(context);
    final double floatingClearance = isFloatingAndroid
        ? MediaQuery.viewPaddingOf(context).bottom + 94.0
        : 0.0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleDashboardBack();
      },
      child: Scaffold(
        extendBody: isFloatingAndroid,
        body: SakaFloatingNavScope(
          isActive: isFloatingAndroid,
          bottomClearance: floatingClearance,
          child: isFloatingAndroid
              ? MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: screens[_currentIndex],
                )
              : screens[_currentIndex],
        ),
        bottomNavigationBar: isWeb
            ? null
            : (isFloatingAndroid
                ? SakaFloatingGlassBottomNav(
                    key: const ValueKey('saka_mobile_bottom_nav'),
                    currentIndex: _currentIndex,
                    items: navItems,
                    onTap: _onTabTapped,
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: navBg,
                      border: Border(top: BorderSide(color: navBorder, width: 1)),
                    ),
                    child: BottomNavigationBar(
                      elevation: 0,
                      currentIndex: _currentIndex,
                      onTap: _onTabTapped,
                      type: BottomNavigationBarType.fixed,
                      backgroundColor: navBg,
                      selectedItemColor: selectedColor,
                      unselectedItemColor: unselectedColor,
                      selectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                      items: navItems,
                    ),
                  )),
      ),
    );
  }
}
