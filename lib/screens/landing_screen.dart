import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/services/file_downloader.dart';
import 'package:tata_saka_app/widgets/landing_backgrounds.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';

/// Halaman Landing Page resmi SAKA-REP (Tata Saka-Reporting System).
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  static const String _apkDownloadUrl =
      'https://kencana.basic.box.cloudeka.id/tatasaka-media-rw4mpj/SAKA-REP.apk';
  static const String _whatsappUrl = 'https://wa.me/6281327442266';
  static const String _whatsappNumber = '0813-2744-2266';
  static const String _contactEmail = 'tatasaka.consultant@gmail.com';
  static const double _maxContentWidth = 1200;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _peranSectionKey = GlobalKey();
  final GlobalKey _jalurSectionKey = GlobalKey();
  final GlobalKey _kontakSectionKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _navigateTo(BuildContext context, String route) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(route);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  Future<void> _scrollToTop() async {
    if (!_scrollController.hasClients) return;
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _scrollToSection(GlobalKey key) async {
    final targetContext = key.currentContext;
    if (targetContext == null) return;
    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      alignment: 0.06,
    );
  }

  Future<void> _downloadApk(BuildContext context) async {
    try {
      if (kIsWeb) {
        await openRemoteInNewTab(_apkDownloadUrl);
      } else {
        await downloadAndOpenRemote(_apkDownloadUrl, 'SAKA-REP.apk');
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memulai unduhan aplikasi. Silakan coba lagi.'),
        ),
      );
    }
  }

  Future<void> _openExternalContact(
    BuildContext context, {
    required String url,
    required String copyValue,
    required String copiedLabel,
  }) async {
    if (kIsWeb) {
      try {
        await openRemoteInNewTab(url);
        return;
      } catch (_) {}
    }
    await Clipboard.setData(ClipboardData(text: copyValue));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(copiedLabel)),
    );
  }

  Color _brandRed(BuildContext context) =>
      context.isDarkMode ? const Color(0xFFF87171) : const Color(0xFFC4121A);

  Color _brandBlue(BuildContext context) =>
      context.isDarkMode ? const Color(0xFF6085FF) : const Color(0xFF09239C);

  Color _canvasBg(BuildContext context) => context.isDarkMode
      ? context.colorScheme.surfaceContainerLowest
      : const Color(0xFFF3F4F6);

  Color _secondaryInk(BuildContext context) => context.isDarkMode
      ? context.semantic.textSecondary
      : const Color(0xFF4B576A);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final isWide = width >= 1040;
    final showTopNav = isDesktop;
    final colorScheme = context.colorScheme;

    return Scaffold(
      backgroundColor: _canvasBg(context),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeroSection(
                    context,
                    isDesktop: isDesktop,
                    isWide: isWide,
                    width: width,
                  ),
                  _buildPeranSection(context, isDesktop: isDesktop, width: width),
                  _buildTimelineSection(context, width: width),
                  SizedBox(height: isDesktop ? 88 : 56),
                  _buildKontakFooter(context, isDesktop: isDesktop),
                ],
              ),
            ),
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _buildFloatingHeader(
                      context,
                      isDesktop: isDesktop,
                      showTopNav: showTopNav,
                      width: width,
                      colorScheme: colorScheme,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingHeader(
    BuildContext context, {
    required bool isDesktop,
    required bool showTopNav,
    required double width,
    required ColorScheme colorScheme,
  }) {
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final compactMobile = width < 440;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.12),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compactMobile ? 10 : 14,
              vertical: compactMobile ? 8 : 10,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        colorScheme.surface.withValues(alpha: 0.72),
                        colorScheme.surface.withValues(alpha: 0.50),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.72),
                        Colors.white.withValues(alpha: 0.48),
                      ],
              ),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                width: 1.2,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.85),
              ),
            ),
            child: Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: compactMobile ? 36 : 44,
                      height: compactMobile ? 36 : 44,
                      child: Image.asset(
                        'assets/images/logoRev.png',
                        fit: BoxFit.contain,
                        cacheWidth: 144,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.business,
                          color: colorScheme.onSurface,
                          size: 24,
                        ),
                      ),
                    ),
                    SizedBox(width: compactMobile ? 8 : 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'SAKA-REP',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compactMobile ? 14.5 : 16,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                              letterSpacing: -0.2,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            'TATA SAKA-REPORTING SYSTEM',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compactMobile ? 8.5 : 10,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? semantic.textSecondary
                                  : const Color(0xFF556275),
                              letterSpacing: 0.4,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (showTopNav) ...[
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _HeaderNavLink(
                      label: 'Home',
                      onTap: _scrollToTop,
                    ),
                    const SizedBox(width: 2),
                    _HeaderNavLink(
                      label: 'Sistem',
                      onTap: () => _scrollToSection(_peranSectionKey),
                    ),
                    const SizedBox(width: 2),
                    _HeaderNavLink(
                      label: 'Perjalanan',
                      onTap: () => _scrollToSection(_jalurSectionKey),
                    ),
                    const SizedBox(width: 2),
                    _HeaderNavLink(
                      label: 'Kontak',
                      onTap: () => _scrollToSection(_kontakSectionKey),
                    ),
                  ],
                ),
                if (width >= 1120)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _PillButton(
                        label: 'Login Portal',
                        trailingIcon: Icons.arrow_forward_rounded,
                        isPrimary: true,
                        compact: compactMobile,
                        onPressed: () => _navigateTo(context, '/login'),
                      ),
                    ),
                  )
                else ...[
                  const SizedBox(width: 12),
                  _PillButton(
                    label: 'Login Portal',
                    trailingIcon: Icons.arrow_forward_rounded,
                    isPrimary: true,
                    compact: true,
                    onPressed: () => _navigateTo(context, '/login'),
                  ),
                ],
              ] else ...[
                const SizedBox(width: 8),
                _PillButton(
                  label: 'Login Portal',
                  trailingIcon: Icons.arrow_forward_rounded,
                  isPrimary: true,
                  compact: compactMobile,
                  onPressed: () => _navigateTo(context, '/login'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildHeroSection(
    BuildContext context, {
    required bool isDesktop,
    required bool isWide,
    required double width,
  }) {
    final colorScheme = context.colorScheme;
    final isDark = context.isDarkMode;
    final horizontalPad = isDesktop ? 24.0 : 20.0;
    final topInset = isDesktop ? 132.0 : 104.0;
    final bottomInset = isDesktop ? 96.0 : 56.0;

    return CustomPaint(
      painter: LandingGridPainter(
        lineColor: colorScheme.onSurface.withValues(alpha: isDark ? 0.05 : 0.045),
        gridSize: 48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              topInset,
              horizontalPad,
              bottomInset,
            ),
            child: width >= 860
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _buildHeroCopy(
                          context,
                          isDesktop: true,
                          isWide: isWide,
                          centered: false,
                        ),
                      ),
                      const SizedBox(width: 48),
                      Expanded(
                        flex: 5,
                        child: _buildHeroOrbLogo(
                          context,
                          diameter: isWide ? 360 : 290,
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      _buildHeroOrbLogo(
                        context,
                        diameter: width < 400 ? 180 : 220,
                      ),
                      const SizedBox(height: 28),
                      _buildHeroCopy(
                        context,
                        isDesktop: false,
                        isWide: false,
                        centered: width < 520,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCopy(
    BuildContext context, {
    required bool isDesktop,
    required bool isWide,
    required bool centered,
  }) {
    final colorScheme = context.colorScheme;
    final red = _brandRed(context);
    final blue = _brandBlue(context);
    final align = centered ? TextAlign.center : TextAlign.left;
    final crossAlign =
        centered ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final headlineSize = isWide ? 72.0 : (isDesktop ? 56.0 : 42.0);

    return Column(
      crossAxisAlignment: crossAlign,
      children: [
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: headlineSize,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
              height: 0.99,
              letterSpacing: isDesktop ? -2.2 : -1.1,
            ),
            children: [
              const TextSpan(text: 'Ngrancang\n'),
              TextSpan(
                text: 'Kanthi Titi.',
                style: TextStyle(color: const Color(0xFF09239C)),
              ),
              const TextSpan(text: '\nNgawal\n'),
              TextSpan(
                text: 'Nganti Tutug.',
                style: TextStyle(color: red),
              ),
            ],
          ),
          textAlign: align,
        ),
        const SizedBox(height: 26),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Text(
            'Pengawasan proyek infrastruktur, monitoring, dan pelaporan terintegrasi dengan koordinasi transparan antara konsultan, kontraktor, dan dinas.',
            textAlign: align,
            style: TextStyle(
              fontSize: isDesktop ? 18.5 : 15.5,
              height: 1.7,
              color: _secondaryInk(context),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          children: [
            _PillButton(
              label: 'Mulai',
              trailingIcon: Icons.arrow_forward_rounded,
              isPrimary: true,
              onPressed: () => _navigateTo(context, '/login'),
            ),
            _PillButton(
              label: 'Panduan & FAQ',
              isPrimary: false,
              onPressed: () => _navigateTo(context, '/panduan-umum'),
            ),
            _PillButton(
              label: 'Download Aplikasi',
              leadingIcon: Icons.arrow_downward_rounded,
              isPrimary: false,
              onPressed: () => _downloadApk(context),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroOrbLogo(BuildContext context, {required double diameter}) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final haloWidth = diameter * 0.12;
    final outerSize = diameter + haloWidth * 2;

    return Center(
      child: SizedBox(
        width: outerSize,
        height: outerSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: outerSize,
              height: outerSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (isDark ? colorScheme.surface : Colors.white)
                    .withValues(alpha: isDark ? 0.35 : 0.60),
                border: isDark
                    ? Border.all(
                        color: colorScheme.outline.withValues(alpha: 0.5),
                      )
                    : null,
              ),
            ),
            Container(
              width: diameter,
              height: diameter,
              padding: EdgeInsets.all(diameter * 0.11),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: semantic.documentPaper,
                border: Border.all(
                  color: colorScheme.outline.withValues(alpha: isDark ? 0.8 : 0.4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F1626)
                        .withValues(alpha: isDark ? 0.45 : 0.14),
                    blurRadius: 60,
                    offset: const Offset(0, 24),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/logoRev.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.business,
                  size: diameter * 0.4,
                  color: semantic.documentInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeranSection(
    BuildContext context, {
    required bool isDesktop,
    required double width,
  }) {
    final colorScheme = context.colorScheme;
    final isDark = context.isDarkMode;
    final red = _brandRed(context);
    final horizontalPad = isDesktop ? 24.0 : 20.0;
    final headingSize = isDesktop ? 50.0 : 34.0;
    final cards = [
      (
        title: 'Konsultan',
        desc: 'Mengawasi pekerjaan dan menyusun pelaporan.',
      ),
      (
        title: 'Kontraktor',
        desc: 'Melaksanakan pekerjaan dan berkoordinasi soal progres.',
      ),
      (
        title: 'Dinas',
        desc: 'Memantau proyek secara transparan.',
      ),
    ];

    return LandingSystemBackground(
      key: _peranSectionKey,
      gridColor: colorScheme.onSurface.withValues(alpha: isDark ? 0.065 : 0.06),
      crosshairColor:
          colorScheme.onSurface.withValues(alpha: isDark ? 0.22 : 0.25),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPad,
              isDesktop ? 88 : 56,
              horizontalPad,
              isDesktop ? 44 : 32,
            ),
            child: Column(
              children: [
                Text(
                  'Satu proyek, tiga peran.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: headingSize,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                    height: 1.04,
                    letterSpacing: -1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'SAKA-REP mempertemukan semuanya dalam satu sistem pelaporan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isDesktop ? 18 : 15.5,
                    color: _secondaryInk(context),
                  ),
                ),
                const SizedBox(height: 40),
                if (width >= 820)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < cards.length; i++) ...[
                          if (i > 0) const SizedBox(width: 16),
                          Expanded(
                            child: _RoleHighlightCard(
                              title: cards[i].title,
                              description: cards[i].desc,
                              accentColor: red,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  Column(
                    children: [
                      for (int i = 0; i < cards.length; i++) ...[
                        if (i > 0) const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: _RoleHighlightCard(
                            title: cards[i].title,
                            description: cards[i].desc,
                            accentColor: red,
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineSection(BuildContext context, {required double width}) {
    final colorScheme = context.colorScheme;
    final isDark = context.isDarkMode;
    final isDesktop = width >= 800;
    final headingSize = isDesktop ? 50.0 : 34.0;
    final red = _brandRed(context);

    final List<_TimelineMilestoneData> milestones = [
      const _TimelineMilestoneData(
        year: '2018',
        title: 'Gedung olahraga dan jembatan',
        description: 'Perencanaan GOR Arsayudha dan Jembatan Wotan.',
        photos: [
          _ProjectPhoto(
            assetPath: 'assets/images/landing/gor_arsayudha.jpg',
            caption: 'GOR Arsayudha',
          ),
          _ProjectPhoto(
            assetPath: 'assets/images/landing/jembatan_wotan.jpg',
            caption: 'Jembatan Wotan',
          ),
        ],
      ),
      const _TimelineMilestoneData(
        year: '2019',
        title: 'Merancang ruang kota',
        description: 'DED Alun-Alun Purbalingga, Depo Arsip, dan Golaga.',
        photos: [
          _ProjectPhoto(
            assetPath: 'assets/images/landing/alun_alun_purbalingga.jpg',
            caption: 'DED Alun-Alun Purbalingga',
          ),
        ],
      ),
      const _TimelineMilestoneData(
        year: '2021',
        title: 'Pendidikan, kesehatan, dan pemetaan',
        description:
            'Perpustakaan, peta ruas jalan kabupaten, hingga review DED Rawat Jalan RSUD Banyumas.',
        photos: [
          _ProjectPhoto(
            assetPath: 'assets/images/landing/perpustakaan.jpg',
            caption: 'Perencanaan Perpustakaan',
          ),
        ],
      ),
      const _TimelineMilestoneData(
        year: '2022–23',
        title: 'Jalan dan jembatan',
        description: 'Perencanaan dan review infrastruktur transportasi.',
        bulletItems: [
          'Review Jembatan Kalikajar – Wirasana',
          'Jalan Keliling GOR Susilo Sudarman, Unsoed',
          'Rekonstruksi Jalan Kasih – Krangean',
        ],
      ),
      const _TimelineMilestoneData(
        year: '2024',
        title: 'Wajah baru Purbalingga',
        description: 'Masterplan dan DED fasilitas publik.',
        heroPhoto: _ProjectPhoto(
          assetPath: 'assets/images/landing/mal_pelayanan_publik.jpg',
          caption: 'Mal Pelayanan Publik',
        ),
        miniGridPhotos: [
          _ProjectPhoto(
            assetPath: 'assets/images/landing/city_walk.jpg',
            caption: 'City Walk',
          ),
          _ProjectPhoto(
            assetPath: 'assets/images/landing/lapangan_dulang_jaya.jpg',
            caption: 'Lapangan Dulang Jaya',
          ),
        ],
      ),
      const _TimelineMilestoneData(
        year: '2025',
        title: 'Perencanaan dan pengawasan',
        description:
            'Perencanaan dan pengawasan bersama dinas di Purbalingga.',
        bulletItems: [
          'Penggantian Jembatan Kali Mati',
          'Kajian Jembatan Anak Sungai Karang',
          'Pengawasan Jalan Kalikajar – Sidanegara',
        ],
      ),
    ];

    return Column(
      children: [
        Container(
          key: _jalurSectionKey,
          padding: EdgeInsets.fromLTRB(24, isDesktop ? 100 : 72, 24, 48),
          child: Column(
            children: [
              Text(
                'Ikuti jalan kami.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: headingSize,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                  height: 1.04,
                  letterSpacing: -1.4,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Sorotan sebagian proyek kami dari tahun ke tahun.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isDesktop ? 18 : 15.5,
                  color: _secondaryInk(context),
                ),
              ),
            ],
          ),
        ),
        LandingTopographicBackground(
          contourColor:
              colorScheme.onSurface.withValues(alpha: isDark ? 0.075 : 0.085),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _RoadTimeline(
                  milestones: milestones,
                  scrollController: _scrollController,
                  isDesktop: isDesktop,
                  accentColor: red,
                  secondaryInk: _secondaryInk(context),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKontakFooter(
    BuildContext context, {
    required bool isDesktop,
  }) {
    final isDark = context.isDarkMode;
    final colorScheme = context.colorScheme;
    final footerBg =
        isDark ? const Color(0xFF0F172A) : const Color(0xFF1F2937);
    final footerScrim = isDark
        ? const [Color(0xE00F172A), Color(0xF50F172A)]
        : const [Color(0xE01F2937), Color(0xF21F2937)];
    const footerMutedText = Color(0xFFB8C1D1);

    return LandingFooterBackground(
      key: _kontakSectionKey,
      baseColor: footerBg,
      scrimColors: footerScrim,
      topBorder: isDark
          ? Border(top: BorderSide(color: colorScheme.outline))
          : null,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              isDesktop ? 148 : 76,
              24,
              isDesktop ? 196 : 156,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Punya rencana?\nAyo dirancang.',
                  style: TextStyle(
                    fontSize: isDesktop ? 52 : 34,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.04,
                    letterSpacing: -1.4,
                  ),
                ),
                const SizedBox(height: 32),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    ElevatedButton(
                      onPressed: () => _openExternalContact(
                        context,
                        url: _whatsappUrl,
                        copyValue: _whatsappNumber,
                        copiedLabel:
                            'Nomor WhatsApp disalin: $_whatsappNumber',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF1F2937),
                        elevation: 0,
                        minimumSize: const Size(0, 48),
                        padding: EdgeInsets.symmetric(
                          horizontal: MediaQuery.of(context).size.width < 380
                              ? 18
                              : 26,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'WhatsApp 0813-2744-2266',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => _openExternalContact(
                        context,
                        url: 'mailto:$_contactEmail',
                        copyValue: _contactEmail,
                        copiedLabel: 'Email disalin: $_contactEmail',
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: const Color(0xFF1F2937),
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white),
                        minimumSize: const Size(0, 48),
                        padding: EdgeInsets.symmetric(
                          horizontal: MediaQuery.of(context).size.width < 380
                              ? 18
                              : 26,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        _contactEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 48),
                const Text(
                  'Kantor: Perum Wirasana Regency Blok F No. 6, Purbalingga\n'
                  'Studio: Jl. S. Parman RT 02/RW 04, Bancar, Purbalingga\n'
                  'Telepon: (0281) 892843',
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.75,
                    color: footerMutedText,
                  ),
                ),
                const SizedBox(height: 36),
                const Text(
                  'Tata Saka Consultant © 2026 Seluruh hak cipta dilindungi.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: footerMutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderNavLink extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _HeaderNavLink({required this.label, required this.onTap});

  @override
  State<_HeaderNavLink> createState() => _HeaderNavLinkState();
}

class _HeaderNavLinkState extends State<_HeaderNavLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: TextButton(
        onPressed: widget.onTap,
        style: TextButton.styleFrom(
          foregroundColor: _hovered ? cs.primary : cs.onSurface,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: const StadiumBorder(),
        ),
        child: Text(
          widget.label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _PillButton extends StatefulWidget {
  final String label;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isPrimary;
  final bool compact;
  final VoidCallback onPressed;

  const _PillButton({
    required this.label,
    this.leadingIcon,
    this.trailingIcon,
    required this.isPrimary,
    this.compact = false,
    required this.onPressed,
  });

  @override
  State<_PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<_PillButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final isDark = context.isDarkMode;
    final bool effectiveCompact =
        widget.compact || MediaQuery.of(context).size.width < 380;

    final Widget inner = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.leadingIcon != null) ...[
          Icon(widget.leadingIcon, size: effectiveCompact ? 14 : 16),
          SizedBox(width: effectiveCompact ? 5 : 7),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: effectiveCompact ? 12.5 : 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (widget.trailingIcon != null) ...[
          SizedBox(width: effectiveCompact ? 5 : 7),
          Icon(widget.trailingIcon, size: effectiveCompact ? 14 : 16),
        ],
      ],
    );

    final double minHeight = effectiveCompact ? 40 : 48;
    final EdgeInsets padding = effectiveCompact
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 24, vertical: 12);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        child: widget.isPrimary
            ? ElevatedButton(
                onPressed: widget.onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark
                      ? cs.primary
                      : (_hovered
                            ? const Color(0xFF374151)
                            : const Color(0xFF1F2937)),
                  foregroundColor: isDark ? cs.onPrimary : Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  minimumSize: Size(0, minHeight),
                  padding: padding,
                  shape: const StadiumBorder(),
                ),
                child: inner,
              )
            : OutlinedButton(
                onPressed: widget.onPressed,
                style: OutlinedButton.styleFrom(
                  backgroundColor: isDark ? cs.surface : Colors.white,
                  foregroundColor:
                      isDark ? cs.onSurface : const Color(0xFF1F2937),
                  side: BorderSide(
                    color: _hovered
                        ? cs.primary
                        : (isDark ? cs.outline : const Color(0xFFD8DCE3)),
                  ),
                  minimumSize: Size(0, minHeight),
                  padding: padding,
                  shape: const StadiumBorder(),
                ),
                child: inner,
              ),
      ),
    );
  }
}

class _RoleHighlightCard extends StatelessWidget {
  final String title;
  final String description;
  final Color accentColor;

  const _RoleHighlightCard({
    required this.title,
    required this.description,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? cs.surface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? cs.outline : const Color(0xFFE2E8F0),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 4, color: accentColor),
          Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: isDark
                        ? context.semantic.textSecondary
                        : const Color(0xFF4B576A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectPhoto {
  final String assetPath;
  final String caption;

  const _ProjectPhoto({required this.assetPath, required this.caption});
}

class _TimelineMilestoneData {
  final String year;
  final String title;
  final String description;
  final List<_ProjectPhoto> photos;
  final _ProjectPhoto? heroPhoto;
  final List<_ProjectPhoto> miniGridPhotos;
  final List<String> bulletItems;

  const _TimelineMilestoneData({
    required this.year,
    required this.title,
    required this.description,
    this.photos = const [],
    this.heroPhoto,
    this.miniGridPhotos = const [],
    this.bulletItems = const [],
  });
}

class _RoadTimeline extends StatefulWidget {
  final List<_TimelineMilestoneData> milestones;
  final ScrollController scrollController;
  final bool isDesktop;
  final Color accentColor;
  final Color secondaryInk;

  const _RoadTimeline({
    required this.milestones,
    required this.scrollController,
    required this.isDesktop,
    required this.accentColor,
    required this.secondaryInk,
  });

  @override
  State<_RoadTimeline> createState() => _RoadTimelineState();
}

class _RoadTimelineState extends State<_RoadTimeline> {
  static const double _roadWidth = 34;
  static const double _dotHaloSize = 46;
  static const double _minTopOffset = -4;

  final GlobalKey _trackKey = GlobalKey();
  final ValueNotifier<int> _layoutTick = ValueNotifier<int>(0);
  double _lastRenderedDotTop = _minTopOffset;
  bool _postFrameScheduled = false;

  @override
  void initState() {
    super.initState();
    _scheduleSyncCheck();
  }

  void _scheduleSyncCheck() {
    if (_postFrameScheduled) return;
    _postFrameScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _postFrameScheduled = false;
      if (!mounted) return;
      final freshTop = _computeStickyDotTop(context);
      if ((freshTop - _lastRenderedDotTop).abs() > 0.5) {
        _layoutTick.value++;
      }
    });
  }

  @override
  void dispose() {
    _layoutTick.dispose();
    super.dispose();
  }

  double _computeStickyDotTop(BuildContext context) {
    final renderObj = _trackKey.currentContext?.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize) {
      return _minTopOffset;
    }

    final double trackHeight = renderObj.size.height;
    final double maxTopOffset =
        math.max(_minTopOffset, trackHeight - _dotHaloSize + 4.0);

    final media = MediaQuery.of(context);
    final double viewportCenterY = media.size.height * 0.50;
    final double trackTopOnScreen = renderObj.localToGlobal(Offset.zero).dy;
    final double desiredTop =
        (viewportCenterY - trackTopOnScreen) - (_dotHaloSize / 2);

    return desiredTop.clamp(_minTopOffset, maxTopOffset);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final isDark = context.isDarkMode;
    final roadBg = isDark ? const Color(0xFF1E293B) : const Color(0xFF1F2937);
    final Color borderColor = isDark ? cs.surface : Colors.white;

    return Stack(
      key: _trackKey,
      clipBehavior: Clip.none,
      children: [
        if (widget.isDesktop)
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            right: 0,
            child: Center(
              child: _RoadTrack(
                key: const ValueKey('road_asphalt_track'),
                width: _roadWidth,
                color: roadBg,
                isDark: isDark,
              ),
            ),
          )
        else
          Positioned(
            top: 0,
            bottom: 0,
            left: 9,
            child: _RoadTrack(
              key: const ValueKey('road_asphalt_track'),
              width: _roadWidth,
              color: roadBg,
              isDark: isDark,
            ),
          ),
        Column(
          children: [
            for (int i = 0; i < widget.milestones.length; i++)
              _MilestoneRow(
                data: widget.milestones[i],
                index: i,
                isDesktop: widget.isDesktop,
                secondaryInk: widget.secondaryInk,
              ),
          ],
        ),
        AnimatedBuilder(
          animation: Listenable.merge([widget.scrollController, _layoutTick]),
          builder: (context, child) {
            final double dotTop = _computeStickyDotTop(context);
            _lastRenderedDotTop = dotTop;
            _scheduleSyncCheck();
            if (widget.isDesktop) {
              return Positioned(
                top: dotTop,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(child: child!),
                ),
              );
            }
            return Positioned(
              top: dotTop,
              left: 3, // Center 46px dot over road center x = 9 + 17 = 26px
              child: IgnorePointer(child: child!),
            );
          },
          child: _RoadMarkerDot(
            key: const ValueKey('road_traveler_dot'),
            accentColor: widget.accentColor,
            borderColor: borderColor,
          ),
        ),
      ],
    );
  }
}

class _RoadTrack extends StatelessWidget {
  final double width;
  final Color color;
  final bool isDark;

  const _RoadTrack({
    super.key,
    required this.width,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: double.infinity,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: isDark ? Border.all(color: context.colorScheme.outline) : null,
      ),
      child: CustomPaint(
        painter: _DashedRoadLinePainter(
          dashColor: Colors.white.withValues(alpha: isDark ? 0.72 : 0.95),
        ),
      ),
    );
  }
}

class _RoadMarkerDot extends StatelessWidget {
  final Color accentColor;
  final Color borderColor;

  const _RoadMarkerDot({
    super.key,
    required this.accentColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accentColor.withValues(alpha: 0.22),
      ),
      child: Center(
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accentColor,
            border: Border.all(color: borderColor, width: 4),
          ),
        ),
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  final _TimelineMilestoneData data;
  final int index;
  final bool isDesktop;
  final Color secondaryInk;

  const _MilestoneRow({
    required this.data,
    required this.index,
    required this.isDesktop,
    required this.secondaryInk,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          data.year,
          style: TextStyle(
            fontSize: isDesktop ? 80 : 48,
            fontWeight: FontWeight.w800,
            color: cs.onSurface,
            letterSpacing: -3,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          data.title,
          style: TextStyle(
            fontSize: isDesktop ? 25 : 21,
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          data.description,
          style: TextStyle(
            fontSize: 15,
            height: 1.7,
            color: secondaryInk,
          ),
        ),
      ],
    );

    final mediaBlock = _MilestoneMedia(
      data: data,
      secondaryInk: secondaryInk,
    );

    if (!isDesktop) {
      return Padding(
        padding: const EdgeInsets.only(left: 58, top: 28, bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            textBlock,
            const SizedBox(height: 20),
            mediaBlock,
          ],
        ),
      );
    }

    final bool textFirst = index.isEven;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 52),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: textFirst ? textBlock : mediaBlock),
          const SizedBox(width: 110),
          Expanded(child: textFirst ? mediaBlock : textBlock),
        ],
      ),
    );
  }
}

class _MilestoneMedia extends StatelessWidget {
  final _TimelineMilestoneData data;
  final Color secondaryInk;

  const _MilestoneMedia({required this.data, required this.secondaryInk});

  @override
  Widget build(BuildContext context) {
    if (data.bulletItems.isNotEmpty) {
      return _BulletProjectCard(items: data.bulletItems);
    }

    if (data.heroPhoto != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ProjectPhotoCard(
            photo: data.heroPhoto!,
            captionColor: secondaryInk,
          ),
          if (data.miniGridPhotos.length == 2) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _ProjectPhotoCard(
                    photo: data.miniGridPhotos[0],
                    captionColor: secondaryInk,
                    cacheWidth: 460,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ProjectPhotoCard(
                    photo: data.miniGridPhotos[1],
                    captionColor: secondaryInk,
                    cacheWidth: 460,
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < data.photos.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          _ProjectPhotoCard(
            photo: data.photos[i],
            captionColor: secondaryInk,
          ),
        ],
      ],
    );
  }
}

class _ProjectPhotoCard extends StatefulWidget {
  final _ProjectPhoto photo;
  final Color captionColor;
  final int cacheWidth;

  const _ProjectPhotoCard({
    required this.photo,
    required this.captionColor,
    this.cacheWidth = 760,
  });

  @override
  State<_ProjectPhotoCard> createState() => _ProjectPhotoCardState();
}

class _ProjectPhotoCardState extends State<_ProjectPhotoCard> {
  bool _hovered = false;

  void _openPreview(BuildContext context) {
    final cs = context.colorScheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: cs.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.asset(
                  widget.photo.assetPath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Center(
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: cs.outline,
                      size: 48,
                    ),
                  ),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.photo.caption,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Tutup'),
                    ),
                  ],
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
    final isDark = context.isDarkMode;
    final cs = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: () => _openPreview(context),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: cs.outline.withValues(alpha: isDark ? 0.8 : 0.35),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1F2937)
                        .withValues(alpha: isDark ? 0.35 : 0.18),
                    blurRadius: 36,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: AnimatedScale(
                  scale: _hovered ? 1.05 : 1.0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  child: Image.asset(
                    widget.photo.assetPath,
                    fit: BoxFit.cover,
                    cacheWidth: widget.cacheWidth,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, __, ___) => Container(
                      color: cs.surface,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.apartment_rounded,
                        size: 40,
                        color: cs.outline,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          widget.photo.caption,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: widget.captionColor,
          ),
        ),
      ],
    );
  }
}

class _BulletProjectCard extends StatelessWidget {
  final List<String> items;

  const _BulletProjectCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final isDark = context.isDarkMode;
    final dividerColor = isDark ? cs.outline : const Color(0xFFEEF0F4);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? cs.surface : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? cs.outline : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < items.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: i < items.length - 1
                  ? BoxDecoration(
                      border: Border(bottom: BorderSide(color: dividerColor)),
                    )
                  : null,
              child: Text(
                items[i],
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                  color: cs.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashedRoadLinePainter extends CustomPainter {
  final Color dashColor;

  const _DashedRoadLinePainter({required this.dashColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = dashColor
      ..strokeWidth = 2;

    const double dashHeight = 10;
    const double dashGap = 8;
    final double centerX = size.width / 2;

    double y = 12;
    while (y < size.height - 12) {
      final double endY = (y + dashHeight).clamp(0, size.height - 12);
      canvas.drawLine(Offset(centerX, y), Offset(centerX, endY), paint);
      y += dashHeight + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoadLinePainter oldDelegate) =>
      oldDelegate.dashColor != dashColor;
}
