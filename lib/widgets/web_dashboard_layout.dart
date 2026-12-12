import 'dart:io' show File;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

/// Deskripsi satu item menu navigasi yang digunakan bersama oleh Sidebar Web
/// dan Drawer Mobile agar struktur, label, dan batasan role selalu sinkron.
class SidebarMenuEntry {
  final String key;
  final String label;
  final IconData webIcon;
  final IconData mobileIcon;

  const SidebarMenuEntry({
    required this.key,
    required this.label,
    required this.webIcon,
    required this.mobileIcon,
  });
}

/// Kelompok kategori menu sidebar beserta daftar item di dalamnya.
class SidebarMenuSection {
  final String title;
  final List<SidebarMenuEntry> items;

  const SidebarMenuSection({
    required this.title,
    required this.items,
  });
}

/// Penanda bahwa subtree sudah berada di dalam `ShellRoute` WebDashboardLayout,
/// mencegah double sidebar jika child screen masih memanggil WebDashboardLayout.
class WebShellScope extends InheritedWidget {
  final bool isInsideShell;
  final String? currentTitle;

  const WebShellScope({
    super.key,
    required this.isInsideShell,
    this.currentTitle,
    required super.child,
  });

  static bool isInside(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<WebShellScope>();
    return scope?.isInsideShell ?? false;
  }

  static String? titleOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<WebShellScope>();
    return scope?.currentTitle;
  }

  @override
  bool updateShouldNotify(WebShellScope oldWidget) =>
      isInsideShell != oldWidget.isInsideShell ||
      currentTitle != oldWidget.currentTitle;
}

/// Reusable Web Dashboard Layout Shell for Tata Saka Consultant.
///
/// Features:
/// - Clean white Corporate Sidebar with light-blue hover and distinct dark-navy active pill.
/// - Persistent clean white Header with dedicated Back button and Sidebar minimize toggle.
/// - Smooth animated expand/collapse for the sidebar.
/// - Notification button omitted until notification features are ready.
/// - Fully responsive: keeps mobile Drawer untouched on screens < 900px.
class WebDashboardLayout extends StatefulWidget {
  final Widget child;
  final String title;
  final String activeMenu;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool showBackButton;
  final VoidCallback? onBack;
  final void Function(String menuKey)? onMenuSelected;

  /// Global notifier so collapse/expand state is remembered across all screens.
  static final ValueNotifier<bool> isSidebarOpen = ValueNotifier<bool>(true);

  /// Menentukan key menu aktif langsung dari URL GoRouter aktif.
  static String menuKeyFromPath(String path) {
    final clean = path.split('?').first;
    if (clean.startsWith('/kontrak')) return 'kontrak';
    if (clean.startsWith('/kegiatan')) return 'kegiatan';
    if (clean.startsWith('/laporan/data')) return 'laporan_harian';
    if (clean.startsWith('/laporan/harian')) return 'buat_laporan';
    if (clean.startsWith('/laporan/mingguan')) return 'laporan_mingguan';
    if (clean.startsWith('/laporan/bulanan')) return 'laporan_bulanan';
    if (clean.startsWith('/laporan')) return 'laporan';
    if (clean.startsWith('/timeline')) return 'timeline';
    if (clean.startsWith('/akun/keamanan')) return 'keamanan';
    if (clean.startsWith('/akun/profil')) return 'edit_profil';
    if (clean.startsWith('/akun/pengaturan')) return 'pengaturan';
    if (clean.startsWith('/akun')) return 'akun';
    if (clean.startsWith('/panduan')) return 'panduan_faq';
    return 'dashboard';
  }

  /// Pemetaan menuKey sidebar ke path URL deklaratif GoRouter.
  static String routeForMenu(String menuKey) {
    switch (menuKey) {
      case 'kontrak':
        return '/kontrak';
      case 'kegiatan':
        return '/kegiatan';
      case 'laporan':
        return '/laporan';
      case 'buat_laporan':
        return '/laporan/harian';
      case 'data_laporan':
      case 'laporan_harian':
        return '/laporan/data';
      case 'laporan_mingguan':
        return '/laporan/mingguan';
      case 'laporan_bulanan':
        return '/laporan/bulanan';
      case 'timeline':
        return '/timeline';
      case 'akun':
        return '/akun';
      case 'pengaturan':
        return '/akun/pengaturan';
      case 'keamanan':
        return '/akun/keamanan';
      case 'edit_profil':
        return '/akun/profil';
      case 'panduan_faq':
        return '/panduan';
      case 'dashboard':
      default:
        return '/dashboard';
    }
  }

  /// Menentukan menu key aktif dari `GoRouterState` bila tersedia,
  /// atau kembali ke [fallback] bila dirender tanpa GoRouter.
  static String resolveActiveMenuKey(
    BuildContext context, {
    String fallback = 'dashboard',
  }) {
    try {
      final uriStr = GoRouterState.of(context).uri.toString();
      return menuKeyFromPath(uriStr);
    } catch (_) {
      return fallback;
    }
  }

  /// Daftar kategori & submenu sidebar kanonik sesuai peran [userProf],
  /// dijadikan sumber tunggal untuk Sidebar Web dan Drawer Mobile.
  static List<SidebarMenuSection> sidebarSectionsFor(
    UserProfileProvider userProf,
  ) {
    final bool isKontraktor = userProf.isKontraktor;
    final bool isDinas = userProf.isDinas;

    return [
      SidebarMenuSection(
        title: 'UTAMA',
        items: [
          SidebarMenuEntry(
            key: 'dashboard',
            label: userProf.tr('nav_dashboard'),
            webIcon: Icons.dashboard,
            mobileIcon: Icons.dashboard_rounded,
          ),
          if (!isKontraktor)
            SidebarMenuEntry(
              key: 'kontrak',
              label: userProf.tr('nav_kontrak'),
              webIcon: Icons.folder_outlined,
              mobileIcon: Icons.folder_shared_rounded,
            )
          else
            SidebarMenuEntry(
              key: 'kegiatan',
              label: userProf.tr('nav_kegiatan_saya'),
              webIcon: Icons.assignment_outlined,
              mobileIcon: Icons.assignment_rounded,
            ),
        ],
      ),
      if (!isKontraktor)
        SidebarMenuSection(
          title: 'PELAPORAN',
          items: [
            const SidebarMenuEntry(
              key: 'laporan',
              label: 'Laporan',
              webIcon: Icons.description_outlined,
              mobileIcon: Icons.folder_outlined,
            ),
            // Menu buat laporan & ringkasan periode disembunyikan untuk Dinas (view-only)
            if (!isDinas)
              const SidebarMenuEntry(
                key: 'buat_laporan',
                label: 'Buat Laporan',
                webIcon: Icons.edit_note_outlined,
                mobileIcon: Icons.edit_note_rounded,
              ),
            const SidebarMenuEntry(
              key: 'laporan_harian',
              label: 'Laporan Harian',
              webIcon: Icons.today_outlined,
              mobileIcon: Icons.today_rounded,
            ),
            // Laporan mingguan & bulanan tetap tampil untuk Dinas, tetapi
            // hanya bersifat lihat (tanpa tombol buat/edit/tanda tangan).
            const SidebarMenuEntry(
              key: 'laporan_mingguan',
              label: 'Laporan Mingguan',
              webIcon: Icons.date_range_outlined,
              mobileIcon: Icons.date_range_rounded,
            ),
            const SidebarMenuEntry(
              key: 'laporan_bulanan',
              label: 'Laporan Bulanan',
              webIcon: Icons.calendar_month_outlined,
              mobileIcon: Icons.calendar_month_rounded,
            ),
          ],
        ),
      const SidebarMenuSection(
        title: 'DOKUMEN & HISTORI',
        items: [
          SidebarMenuEntry(
            key: 'timeline',
            label: 'Timeline & Histori',
            webIcon: Icons.timeline,
            mobileIcon: Icons.timeline_rounded,
          ),
        ],
      ),
      const SidebarMenuSection(
        title: 'AKUN & PENGATURAN',
        items: [
          SidebarMenuEntry(
            key: 'akun',
            label: 'Akun',
            webIcon: Icons.account_circle_outlined,
            mobileIcon: Icons.account_circle_rounded,
          ),
          SidebarMenuEntry(
            key: 'pengaturan',
            label: 'Pengaturan Akun',
            webIcon: Icons.settings_outlined,
            mobileIcon: Icons.settings_rounded,
          ),
          SidebarMenuEntry(
            key: 'keamanan',
            label: 'Keamanan & Sandi',
            webIcon: Icons.security_outlined,
            mobileIcon: Icons.security_rounded,
          ),
          SidebarMenuEntry(
            key: 'edit_profil',
            label: 'Edit Profil',
            webIcon: Icons.person_outline_rounded,
            mobileIcon: Icons.person_outline_rounded,
          ),
        ],
      ),
      const SidebarMenuSection(
        title: 'BANTUAN',
        items: [
          SidebarMenuEntry(
            key: 'panduan_faq',
            label: 'Panduan & FAQ',
            webIcon: Icons.help_outline,
            mobileIcon: Icons.help_outline_rounded,
          ),
        ],
      ),
    ];
  }

  /// Daftar konstanta ikon eksplisit agar Flutter font tree-shaker tidak pernah
  /// membuang glyph Material Icons yang digunakan di Web Dashboard saat release build.
  static const List<Icon> retainedWebIcons = [
    Icon(Icons.menu),
    Icon(Icons.menu_open),
    Icon(Icons.arrow_back),
    Icon(Icons.dashboard),
    Icon(Icons.folder_outlined),
    Icon(Icons.assignment_outlined),
    Icon(Icons.description_outlined),
    Icon(Icons.edit_note_outlined),
    Icon(Icons.edit_note_rounded),
    Icon(Icons.folder_open),
    Icon(Icons.today_outlined),
    Icon(Icons.date_range_outlined),
    Icon(Icons.calendar_month_outlined),
    Icon(Icons.timeline),
    Icon(Icons.account_circle_outlined),
    Icon(Icons.account_circle_rounded),
    Icon(Icons.settings_outlined),
    Icon(Icons.security_outlined),
    Icon(Icons.person_outline_rounded),
    Icon(Icons.help_outline),
    Icon(Icons.logout_rounded),
    Icon(Icons.chevron_left),
    Icon(Icons.chevron_right),
    Icon(Icons.business_center_outlined),
    Icon(Icons.alt_route_outlined),
    Icon(Icons.table_chart_outlined),
    Icon(Icons.difference_outlined),
    Icon(Icons.folder_shared_outlined),
    Icon(Icons.history_outlined),
  ];

  const WebDashboardLayout({
    super.key,
    required this.child,
    required this.title,
    this.activeMenu = 'dashboard',
    this.actions,
    this.floatingActionButton,
    this.showBackButton = false,
    this.onBack,
    this.onMenuSelected,
  });

  @override
  State<WebDashboardLayout> createState() => _WebDashboardLayoutState();
}

class _WebDashboardLayoutState extends State<WebDashboardLayout> {
  String _resolveActiveMenu(BuildContext context) =>
      WebDashboardLayout.resolveActiveMenuKey(
        context,
        fallback: widget.activeMenu,
      );

  void _handleMenuClick(String menuKey) {
    if (widget.onMenuSelected != null) {
      widget.onMenuSelected!(menuKey);
      return;
    }
    final targetRoute = WebDashboardLayout.routeForMenu(menuKey);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      try {
        final current = GoRouterState.of(context).uri.toString();
        if (current != targetRoute) {
          router.go(targetRoute);
        }
      } catch (_) {
        router.go(targetRoute);
      }
    } else if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  void _handleLogout(BuildContext context, {bool isDrawer = false}) {
    if (isDrawer) Navigator.pop(context);
    showDialog(
      context: context,
      builder: (dialogCtx) {
        final cs = dialogCtx.colorScheme;
        final semantic = dialogCtx.semantic;
        return AlertDialog(
          backgroundColor: cs.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: cs.outline),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: semantic.dangerContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: semantic.danger,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Konfirmasi Keluar',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin keluar dari akun ini?',
            style: TextStyle(fontSize: 13.5, color: semantic.textSecondary),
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
                      backgroundColor: semantic.danger,
                      foregroundColor: semantic.onDanger,
                    ),
              onPressed: () async {
                Navigator.pop(dialogCtx);
                try {
                  final userProf = context.read<UserProfileProvider>();
                  await userProf.logout();
                } catch (_) {}
                if (!context.mounted) return;
                try {
                  Router.neglect(context, () => context.go('/login'));
                } catch (_) {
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);

    // On mobile screens (< 900px), return the child directly
    if (!isDesktop) {
      return widget.child;
    }

    final colorScheme = context.colorScheme;

    // Jika sudah berada di dalam ShellRoute WebDashboardLayout, hindari double sidebar
    // maupun header putih kedua yang bertumpuk di bawah Global Header.
    if (WebShellScope.isInside(context)) {
      final hasActions = widget.actions != null && widget.actions!.isNotEmpty;
      final hasFab = widget.floatingActionButton != null;
      if (!hasActions && !hasFab) {
        return widget.child;
      }
      final shellTitle = (WebShellScope.titleOf(context) ?? '').trim().toLowerCase();
      final childTitle = widget.title.trim().toLowerCase();
      final isDuplicateTitle =
          childTitle.isEmpty || (shellTitle.isNotEmpty && childTitle == shellTitle);

      return Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: widget.floatingActionButton,
        body: Column(
          children: [
            if (hasActions)
              SakaWebPageHeader(
                maxWidth: 1240,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                title: isDuplicateTitle ? null : widget.title,
                actions: widget.actions,
              ),
            Expanded(child: widget.child),
          ],
        ),
      );
    }

    final activeMenuKey = _resolveActiveMenu(context);

    UserProfileProvider userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context);
    } catch (_) {
      userProf = UserProfileProvider();
    }

    return ValueListenableBuilder<bool>(
      valueListenable: WebDashboardLayout.isSidebarOpen,
      builder: (context, isOpen, _) {
        return Scaffold(
          backgroundColor: colorScheme.surfaceContainerLowest,
          appBar: _buildWebHeading(context, userProf, isOpen),
          floatingActionButton: widget.floatingActionButton,
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                width: isOpen ? 260.0 : 76.0,
                height: double.infinity,
                child: ClipRect(
                  child: OverflowBox(
                    minWidth: 76.0,
                    maxWidth: 260.0,
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: isOpen ? 260.0 : 76.0,
                      child: _buildWebSidebar(
                        context,
                        userProf,
                        activeMenuKey: activeMenuKey,
                        isCollapsed: !isOpen,
                      ),
                    ),
                  ),
                ),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: colorScheme.outline,
              ),
              Expanded(
                child: SakaWorkspaceBackdrop(
                  child: Column(
                    children: [
                      Expanded(
                        child: WebShellScope(
                          isInsideShell: true,
                          currentTitle: widget.title,
                          child: widget.child,
                        ),
                      ),
                      _buildWebFooter(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWebFooter(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
          decoration: BoxDecoration(
            color: isDark
                ? semantic.glassSurface.withValues(alpha: 0.85)
                : semantic.glassSurface.withValues(alpha: 0.90),
            border: Border(
              top: BorderSide(color: colorScheme.outline, width: 1),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '© 2026 CV. Tata Saka Consultant — Sistem Pengelolaan Data Proyek dan Pelaporan Konstruksi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: semantic.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: semantic.brandRed,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'SAKA-REP — CV. Tata Saka Consultant',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colorScheme.onSurface.withValues(alpha: 0.8),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildWebHeading(
    BuildContext context,
    UserProfileProvider userProf,
    bool isSidebarOpen,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    return AppBar(
      toolbarHeight: 60,
      backgroundColor: Colors.transparent,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              color: isDark
                  ? semantic.glassSurface.withValues(alpha: 0.88)
                  : semantic.glassSurface.withValues(alpha: 0.92),
            ),
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 2.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      semantic.brandRed,
                      semantic.brandBlue,
                      colorScheme.primary,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: colorScheme.outline),
      ),
      titleSpacing: 16,
      title: Row(
        children: [
          // 1. Tombol Minimize / Expand Sidebar di Header (sebelah kiri)
          Material(
            color: semantic.surfaceVariant.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              hoverColor: colorScheme.primary.withValues(alpha: 0.08),
              onTap: () {
                WebDashboardLayout.isSidebarOpen.value =
                    !WebDashboardLayout.isSidebarOpen.value;
              },
              child: Tooltip(
                message: isSidebarOpen ? 'Ciutkan Sidebar' : 'Buka Sidebar',
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colorScheme.outline,
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isSidebarOpen ? Icons.menu_open : Icons.menu,
                    color: colorScheme.onSurface,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),

          // 2. Tombol Back: tepat di sebelah kanan tombol toggle sidebar
          if (widget.showBackButton) ...[
            const SizedBox(width: 8),
            Material(
              color: semantic.surfaceVariant.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                hoverColor: colorScheme.primary.withValues(alpha: 0.08),
                onTap:
                    widget.onBack ??
                    () {
                      final router = GoRouter.maybeOf(context);
                      if (router != null) {
                        if (router.canPop()) {
                          router.pop();
                        } else {
                          router.go('/dashboard');
                        }
                        return;
                      }
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    },
                child: Tooltip(
                  message: 'Kembali',
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: colorScheme.outline,
                        width: 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.arrow_back,
                      color: colorScheme.onSurface,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(width: 14),

          // 3. Judul Halaman
          Expanded(
            child: Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (widget.actions != null) ...widget.actions!,
        // NOTE: Tombol notifikasi dihapus dari header per ketentuan user!
        const SizedBox(width: 12),
        _buildUserProfileHeaderPill(context, userProf),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildUserProfileHeaderPill(
    BuildContext context,
    UserProfileProvider userProf,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final roleLower = userProf.role.toLowerCase();
    final Color roleColor = roleLower == 'kontraktor'
        ? semantic.warning
        : (roleLower == 'dinas' ? semantic.success : semantic.accent);
    final Color roleBg = roleLower == 'kontraktor'
        ? semantic.warningContainer
        : (roleLower == 'dinas'
              ? semantic.successContainer
              : semantic.accentContainer);
    final imgPath = userProf.profileImagePath;
    final bool hasLocalImage =
        !kIsWeb && imgPath != null && imgPath.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? semantic.surfaceVariant.withValues(alpha: 0.9)
            : colorScheme.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colorScheme.outline, width: 1),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: semantic.elevatedShadow.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: roleColor.withValues(alpha: 0.45),
                width: 1.2,
              ),
            ),
            child: CircleAvatar(
              radius: 13,
              backgroundColor: roleBg,
              backgroundImage:
                  hasLocalImage ? FileImage(File(imgPath)) : null,
              child: hasLocalImage
                  ? null
                  : Text(
                      userProf.namaLengkap.isNotEmpty
                          ? userProf.namaLengkap[0].toUpperCase()
                          : 'U',
                      style: TextStyle(
                        color: roleColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 9),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  userProf.namaLengkap.isNotEmpty
                      ? userProf.namaLengkap
                      : userProf.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: roleColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    userProf.role.isNotEmpty
                        ? (userProf.role[0].toUpperCase() +
                              userProf.role.substring(1).toLowerCase())
                        : 'User',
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
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildWebSidebar(
    BuildContext context,
    UserProfileProvider userProf, {
    required String activeMenuKey,
    bool isCollapsed = false,
    bool isDrawer = false,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final double sidebarWidth = isDrawer ? 300 : (isCollapsed ? 76 : 260);
    final sidebarBackground = isDark
        ? semantic.glassSurface.withValues(alpha: 0.90)
        : semantic.glassSurface.withValues(alpha: 0.92);
    final headerDividerColor = colorScheme.outline;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: sidebarWidth,
          height: double.infinity,
          color: sidebarBackground,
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
                      ? Center(
                          child: Container(
                            width: 44,
                            height: 44,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: semantic.documentPaper,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colorScheme.outline,
                                width: 1,
                              ),
                              boxShadow: isDark
                                  ? const []
                                  : [
                                      BoxShadow(
                                        color: semantic.elevatedShadow
                                            .withValues(alpha: 0.08),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: Image.asset(
                              'assets/images/logoRev.png',
                              fit: BoxFit.contain,
                              cacheWidth: 144,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.business,
                                color: semantic.documentInk,
                                size: 24,
                              ),
                            ),
                          ),
                        )
                      : Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: semantic.documentPaper,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: colorScheme.outline,
                                  width: 1,
                                ),
                                boxShadow: isDark
                                    ? const []
                                    : [
                                        BoxShadow(
                                          color: semantic.elevatedShadow
                                              .withValues(alpha: 0.08),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                              ),
                              child: Image.asset(
                                'assets/images/logoRev.png',
                                fit: BoxFit.contain,
                                cacheWidth: 144,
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
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          'KONSULTAN TEKNIS',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: semantic.accent,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.3,
                                          ),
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

            // ─── User Profile Section ───
            if (!isCollapsed)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark
                      ? semantic.surfaceVariant.withValues(alpha: 0.7)
                      : colorScheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outline, width: 1),
                ),
                child: Builder(
                  builder: (ctx) {
                    final roleLower = userProf.role.toLowerCase();
                    final Color roleColor = roleLower == 'kontraktor'
                        ? semantic.warning
                        : (roleLower == 'dinas'
                              ? semantic.success
                              : semantic.accent);
                    final Color roleBg = roleLower == 'kontraktor'
                        ? semantic.warningContainer
                        : (roleLower == 'dinas'
                              ? semantic.successContainer
                              : semantic.accentContainer);
                    final imgPath = userProf.profileImagePath;
                    final bool hasLocalImg = !kIsWeb &&
                        imgPath != null &&
                        imgPath.trim().isNotEmpty;
                    return Row(
                      children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor: roleBg,
                          backgroundImage:
                              hasLocalImg ? FileImage(File(imgPath)) : null,
                          child: hasLocalImg
                              ? null
                              : Text(
                                  userProf.namaLengkap.isNotEmpty
                                      ? userProf.namaLengkap[0].toUpperCase()
                                      : 'U',
                                  style: TextStyle(
                                    color: roleColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userProf.namaLengkap.isNotEmpty
                                    ? userProf.namaLengkap
                                    : userProf.username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colorScheme.onSurface,
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              SakaStatusBadge(
                                label: userProf.role.toUpperCase(),
                                foregroundColor: roleColor,
                                backgroundColor: roleBg,
                                fontSize: 9.2,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Tooltip(
                  message: '${userProf.namaLengkap} (${userProf.role})',
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: colorScheme.primaryContainer,
                    child: Text(
                      userProf.namaLengkap.isNotEmpty
                          ? userProf.namaLengkap[0].toUpperCase()
                          : 'U',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),

            // ─── Scrollable Menu Categories ───
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isCollapsed ? 8 : 12,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final section in WebDashboardLayout.sidebarSectionsFor(
                      userProf,
                    )) ...[
                      _buildSidebarCategory(
                        context,
                        section.title,
                        isCollapsed,
                        isDrawer,
                      ),
                      for (final item in section.items)
                        _SidebarItemWidget(
                          key: ValueKey(
                            'sidebar_${isDrawer ? "drawer_" : ""}${item.key}',
                          ),
                          isDrawer: isDrawer,
                          menuKey: item.key,
                          label: item.label,
                          icon: item.webIcon,
                          isActive: activeMenuKey == item.key,
                          isCollapsed: isCollapsed,
                          onTap: () {
                            if (isDrawer) Navigator.pop(context);
                            _handleMenuClick(item.key);
                          },
                        ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),

            // ─── Footer: Keluar Akun & Tombol Minimize Sidebar ───
            Container(
              padding: EdgeInsets.all(isCollapsed ? 8 : 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colorScheme.outline, width: 1),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Tombol Logout / Keluar Akun
                  if (isCollapsed)
                    Tooltip(
                      message: 'Keluar Akun',
                      preferBelow: false,
                      child: InkWell(
                        onTap: () => _handleLogout(context, isDrawer: isDrawer),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          height: 42,
                          width: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: semantic.dangerContainer,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: semantic.danger.withValues(alpha: 0.35),
                              width: 1,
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
                  else
                    InkWell(
                      onTap: () => _handleLogout(context, isDrawer: isDrawer),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              color: semantic.danger,
                              size: 19,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Keluar Akun',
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

                  // Tombol Minimize Sidebar di bawah
                  if (!isDrawer) ...[
                    const SizedBox(height: 6),
                    if (isCollapsed)
                      Tooltip(
                        message: 'Buka Sidebar',
                        preferBelow: false,
                        child: InkWell(
                          onTap: () {
                            WebDashboardLayout.isSidebarOpen.value = true;
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 40,
                            width: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: semantic.surfaceVariant,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: colorScheme.outline,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              Icons.chevron_right,
                              color: semantic.textSecondary,
                              size: 22,
                            ),
                          ),
                        ),
                      )
                    else
                      InkWell(
                        onTap: () {
                          WebDashboardLayout.isSidebarOpen.value = false;
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.chevron_left,
                                color: semantic.textSecondary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Ciutkan Menu',
                                  style: TextStyle(
                                    color: semantic.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
        ),
      ),
    );
  }

  Widget _buildSidebarCategory(
    BuildContext context,
    String title,
    bool isCollapsed,
    bool isDrawer,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Divider(color: colorScheme.outline, height: 1),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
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
}

/// Stateful hover item widget for the Web Sidebar.
/// - Active: Dark Navy Slate (#1E293B) pill with white icon, text, & dot indicator.
/// - Hover: Soft Light Blue (#F0F9FF) with light border & Sky Blue (#0284C7) icon & text.
/// - Inactive: Transparent with Slate icon & text.
class _SidebarItemWidget extends StatefulWidget {
  final bool isDrawer;
  final String menuKey;
  final String label;
  final IconData icon;
  final bool isActive;
  final bool isCollapsed;
  final VoidCallback onTap;

  const _SidebarItemWidget({
    super.key,
    required this.isDrawer,
    required this.menuKey,
    required this.label,
    required this.icon,
    required this.isActive,
    required this.isCollapsed,
    required this.onTap,
  });

  @override
  State<_SidebarItemWidget> createState() => _SidebarItemWidgetState();
}

class _SidebarItemWidgetState extends State<_SidebarItemWidget> {
  bool _isHovered = false;

  @override
  void didUpdateWidget(covariant _SidebarItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive ||
        widget.menuKey != oldWidget.menuKey) {
      _isHovered = false;
    }
  }

  /// Render ikon dengan mapping konstanta Material Icons langsung dan konsisten.
  Widget _buildIcon(Color color, double size) {
    switch (widget.menuKey) {
      case 'dashboard':
        return Icon(Icons.dashboard, size: size, color: color);
      case 'kontrak':
        return Icon(Icons.folder_outlined, size: size, color: color);
      case 'kegiatan':
        return Icon(Icons.assignment_outlined, size: size, color: color);
      case 'laporan':
        return Icon(Icons.description_outlined, size: size, color: color);
      case 'buat_laporan':
        return Icon(Icons.edit_note_outlined, size: size, color: color);
      case 'data_laporan':
        return Icon(Icons.folder_open, size: size, color: color);
      case 'laporan_harian':
        return Icon(Icons.today_outlined, size: size, color: color);
      case 'laporan_mingguan':
        return Icon(Icons.date_range_outlined, size: size, color: color);
      case 'laporan_bulanan':
        return Icon(Icons.calendar_month_outlined, size: size, color: color);
      case 'timeline':
        return Icon(Icons.timeline, size: size, color: color);
      case 'akun':
        return Icon(Icons.account_circle_outlined, size: size, color: color);
      case 'pengaturan':
        return Icon(Icons.settings_outlined, size: size, color: color);
      case 'keamanan':
        return Icon(Icons.security_outlined, size: size, color: color);
      case 'edit_profil':
        return Icon(Icons.person_outline_rounded, size: size, color: color);
      case 'panduan_faq':
        return Icon(Icons.help_outline, size: size, color: color);
      default:
        return Icon(widget.icon, size: size, color: color);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final bool isItemActive = widget.isActive;
    // Efek hover hanya berlaku jika item BUKAN menu yang sedang aktif
    final bool isItemHovered = !isItemActive && _isHovered;

    final Color bgColor;
    final Color iconColor;
    final Color textColor;
    final Color dotColor;
    final Border? border;

    if (isItemActive) {
      if (isDark) {
        bgColor = colorScheme.primaryContainer;
        iconColor = colorScheme.primary;
        textColor = colorScheme.primary;
        dotColor = colorScheme.primary;
        border = Border.all(
          color: colorScheme.primary.withValues(alpha: 0.35),
          width: 1,
        );
      } else {
        bgColor = colorScheme.primary;
        iconColor = colorScheme.onPrimary;
        textColor = colorScheme.onPrimary;
        dotColor = colorScheme.onPrimary;
        border = null;
      }
    } else if (isItemHovered) {
      bgColor = semantic.surfaceVariant;
      iconColor = colorScheme.primary;
      textColor = colorScheme.primary;
      dotColor = colorScheme.primary;
      border = Border.all(color: colorScheme.outline, width: 1);
    } else {
      bgColor = Colors.transparent;
      iconColor = semantic.textSecondary;
      textColor = colorScheme.onSurface;
      dotColor = colorScheme.primary;
      border = Border.all(color: Colors.transparent, width: 1);
    }

    if (widget.isCollapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Tooltip(
          message: widget.label,
          preferBelow: false,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) {
              if (mounted && !widget.isActive) {
                setState(() => _isHovered = true);
              }
            },
            onExit: (_) {
              if (mounted) {
                setState(() => _isHovered = false);
              }
            },
            child: InkWell(
              onHover: (hovering) {
                if (mounted && !widget.isActive) {
                  setState(() => _isHovered = hovering);
                }
              },
              onTap: () {
                if (mounted) setState(() => _isHovered = false);
                widget.onTap();
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 44,
                width: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: border,
                ),
                child: _buildIcon(iconColor, 21),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          if (mounted && !widget.isActive) {
            setState(() => _isHovered = true);
          }
        },
        onExit: (_) {
          if (mounted) {
            setState(() => _isHovered = false);
          }
        },
        child: InkWell(
          onHover: (hovering) {
            if (mounted && !widget.isActive) {
              setState(() => _isHovered = hovering);
            }
          },
          onTap: () {
            if (mounted) setState(() => _isHovered = false);
            widget.onTap();
          },
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
              border: border,
              boxShadow: (isItemActive && !isDark)
                  ? [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.16),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : const [],
            ),
            child: ClipRect(
              child: Row(
                children: [
                  _buildIcon(iconColor, 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13.5,
                        fontWeight: isItemActive
                            ? FontWeight.w700
                            : (isItemHovered
                                  ? FontWeight.w600
                                  : FontWeight.w500),
                      ),
                    ),
                  ),
                  if (isItemActive)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(left: 6),
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
