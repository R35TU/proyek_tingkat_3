import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/screens/data_laporan_screen.dart';
import 'package:tata_saka_app/screens/buat_laporan_screen.dart';
import 'package:tata_saka_app/screens/laporan_mingguan_screen.dart';
import 'package:tata_saka_app/screens/laporan_bulanan_screen.dart';
import 'package:tata_saka_app/screens/dashboard_screen.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class LaporanScreen extends StatelessWidget {
  final bool isEmbedded;
  const LaporanScreen({super.key, this.isEmbedded = false});

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final userProf = context.watch<UserProfileProvider>();
    final bool isDinas = userProf.isDinas;
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    final Widget mainBody = SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          if (!isDinas) ...[
            _buildMenuCard(
              context: context,
              title: 'Buat Laporan Harian',
              description:
                  'Buku Harian Standar (pekerjaan, material, alat,\npersonil, cuaca & kejadian)',
              icon: Icons.edit_note,
              iconBgColor: semantic.successContainer,
              iconColor: semantic.success,
              onTap: () {
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.go('/laporan/harian');
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BuatLaporanScreen(),
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 16),
          ],
          _buildMenuCard(
            context: context,
            title: 'Laporan Harian',
            description:
                'Lihat daftar proyek dan seluruh data\nlaporan harian yang tersimpan',
            icon: Icons.fact_check_outlined,
            iconBgColor: colorScheme.primaryContainer,
            iconColor: colorScheme.primary,
            onTap: () {
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.go('/laporan/data');
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DataLaporanScreen(),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 16),
          _buildMenuCard(
            context: context,
            title: 'Laporan Mingguan',
            description: isDinas
                ? 'Lihat periode mingguan proyek instansi Anda\n(hanya lihat, tanpa isi/edit)'
                : 'Daftar Periode Mingguan (status berjalan, realisasi\nharian otomatis, bobot BoQ 14 kolom & tanda tangan)',
            icon: Icons.analytics_outlined,
            iconBgColor: semantic.warningContainer,
            iconColor: semantic.warning,
            onTap: () {
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.go('/laporan/mingguan');
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LaporanMingguanScreen(),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 16),
          _buildMenuCard(
            context: context,
            title: 'Laporan Bulanan',
            description: isDinas
                ? 'Lihat rekapitulasi fisik bulanan proyek instansi\nAnda (hanya lihat, tanpa isi/edit)'
                : 'Rekapitulasi Fisik Bulanan (Otomatis per 4 minggu,\nkemajuan fisik CCO, bulan lalu, bulan ini & sisa)',
            icon: Icons.calendar_month_outlined,
            iconBgColor: semantic.infoContainer,
            iconColor: semantic.info,
            onTap: () {
              final router = GoRouter.maybeOf(context);
              if (router != null) {
                router.go('/laporan/bulanan');
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LaporanBulananScreen(),
                  ),
                );
              }
            },
          ),
          if (isDinas) ...[
            const SizedBox(height: 16),
            _buildInfoCardDinas(context),
          ],
        ],
      ),
    );

    if (isEmbedded) {
      return mainBody;
    }

    if (isDesktop) {
      return WebDashboardLayout(
        title: 'Laporan Proyek',
        activeMenu: 'laporan',
        showBackButton: false,
        child: mainBody,
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: colorScheme.outline)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => goBackWithShellHistory(context),
        ),
        title: Text(
          'Laporan Proyek',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: mainBody,
    );
  }

  Widget _buildMenuCard({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outline),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: colorScheme.onSurface.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(
                          color: semantic.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: semantic.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

  /// Kartu info untuk role Dinas: akses terbatas pada pembacaan laporan.
  Widget _buildInfoCardDinas(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: semantic.accentContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: semantic.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.visibility_outlined,
              color: semantic.accent, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Role Dinas bersifat pemantau: Anda dapat melihat laporan harian, '
              'mingguan, dan bulanan dari kontrak yang melibatkan instansi Anda.',
              style: TextStyle(fontSize: 12.5, color: colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
