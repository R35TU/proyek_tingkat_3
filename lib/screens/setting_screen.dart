import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/screens/detail_kontrak_screen.dart';
import 'package:tata_saka_app/screens/edit_profil_screen.dart';
import 'package:tata_saka_app/screens/keamanan_screen.dart';
import 'package:tata_saka_app/screens/panduan_faq_screen.dart';
import 'package:tata_saka_app/screens/pengaturan_screen.dart';
import 'package:tata_saka_app/utils/contract_access.dart';
import 'package:tata_saka_app/widgets/floating_glass_bottom_nav.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class SettingScreen extends StatefulWidget {
  final bool isEmbedded;
  const SettingScreen({super.key, this.isEmbedded = false});

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (pickedFile != null && mounted) {
        final semantic = context.semantic;
        context.read<UserProfileProvider>().updateProfileImage(pickedFile.path);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Foto profil berhasil diperbarui.',
              style: TextStyle(color: semantic.onSuccess),
            ),
            backgroundColor: semantic.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final semantic = context.semantic;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal memilih gambar: $e',
              style: TextStyle(color: semantic.onDanger),
            ),
            backgroundColor: semantic.danger,
          ),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    final hasPhoto = context.read<UserProfileProvider>().profileImagePath != null;
    final outerColorScheme = context.colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: outerColorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: outerColorScheme.outline),
      ),
      builder: (ctx) {
        final colorScheme = ctx.colorScheme;
        final semantic = ctx.semantic;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    'Ubah Foto Profil',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: semantic.accentContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.camera_alt, color: semantic.accent),
                  ),
                  title: Text(
                    'Ambil Foto Kamera',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: semantic.accentContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.photo_library, color: semantic.accent),
                  ),
                  title: Text(
                    'Pilih dari Galeri',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (hasPhoto)
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: semantic.dangerContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.delete_outline, color: semantic.danger),
                    ),
                    title: Text(
                      'Hapus Foto Profil',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: semantic.danger,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      context.read<UserProfileProvider>().updateProfileImage(null);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Foto profil berhasil dihapus.',
                            style: TextStyle(color: semantic.onSuccess),
                          ),
                          backgroundColor: semantic.success,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFaqDialog() {
    final outerColorScheme = context.colorScheme;
    final userProf = context.read<UserProfileProvider>();
    final List<(String, String)> faqItems;
    final String? roleKey;

    if (userProf.isKontraktor) {
      roleKey = 'kontraktor';
      faqItems = const [
        (
          'Mengapa kegiatan saya belum muncul di Kegiatan Saya?',
          'Pastikan Konsultan Pengawas telah menautkan akun Kontraktor Anda pada formulir kegiatan terkait.',
        ),
        (
          'Bagaimana cara melihat detail pekerjaan & RAB kegiatan saya?',
          'Buka menu Kegiatan Saya > pilih kegiatan > tinjau informasi kegiatan, Tabel Rincian Kuantitas Kontrak (RAB), dan Folder Administrasi dalam mode lihat (read-only). Pengelolaan kontrak, RKK, Addendum, dan laporan dilakukan oleh Konsultan.',
        ),
        (
          'Bagaimana cara mengubah kata sandi akun?',
          'Masuk ke Akun & Pengaturan > Keamanan & Sandi, lalu masukkan password saat ini dan password baru (min. 8 karakter, huruf besar/kecil, angka, simbol).',
        ),
        (
          'Kontak Bantuan & Layanan Teknis',
          'Email: tatasaka.consultant@gmail.com\nTelepon/WA: +62 813-2744-2266 (Hari Kerja 08:00 - 17:00 WIB)',
        ),
      ];
    } else if (userProf.isDinas) {
      roleKey = 'dinas';
      faqItems = const [
        (
          'Mengapa kontrak instansi saya belum muncul?',
          'Pastikan Konsultan Pengawas telah menautkan akun Dinas Anda melalui dropdown tautan akun Dinas pada formulir kontrak terkait.',
        ),
        (
          'Bagaimana cara mengunduh PDF Laporan Harian, Mingguan, atau Bulanan?',
          'Buka menu Laporan > pilih Laporan Harian, Mingguan, atau Bulanan > buka pratinjau dokumen > klik tombol PDF atau Export PDF.',
        ),
        (
          'Mengapa tidak ada tombol Buat Laporan, Edit, atau akses halaman RKK & Addendum?',
          'Peran Dinas (Owner Dinas) bersifat pemantau (view-only); penambahan/pengubahan kontrak, halaman RKK & Addendum, serta pembuatan, pengeditan, dan tanda tangan laporan dilakukan oleh Konsultan.',
        ),
        (
          'Kontak Bantuan & Layanan Teknis',
          'Email: tatasaka.consultant@gmail.com\nTelepon/WA: +62 813-2744-2266 (Hari Kerja 08:00 - 17:00 WIB)',
        ),
      ];
    } else {
      roleKey = userProf.isKonsultan ? 'konsultan' : null;
      faqItems = const [
        (
          'Bagaimana cara membuat Laporan Harian?',
          'Buka menu Buat Laporan (atau Laporan > Buat Laporan Harian) > pilih Kontrak & Kegiatan > isi bagian A–D, dokumentasi foto, serta lampiran aspal/beton bila perlu > Simpan.',
        ),
        (
          'Kapan Laporan Mingguan & Bulanan dihitung?',
          'Laporan Mingguan otomatis menjumlahkan volume laporan harian ke ringkasan BoQ (14 kolom), dan Laporan Bulanan mengelompokkan rekapitulasi setiap 4 minggu.',
        ),
        (
          'Bagaimana membuat Addendum (CCO) & Tambah Kurang?',
          'Buka Detail Kegiatan > klik Kelola Addendum (CCO) / Kelola Addendum & Tambah Kurang > buat addendum baru dan ekspor PDF bila diperlukan.',
        ),
        (
          'Kontak Bantuan & Layanan Teknis',
          'Email: tatasaka.consultant@gmail.com\nTelepon/WA: +62 813-2744-2266 (Hari Kerja 08:00 - 17:00 WIB)',
        ),
      ];
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: outerColorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: outerColorScheme.outline),
      ),
      builder: (ctx) {
        final colorScheme = ctx.colorScheme;
        final semantic = ctx.semantic;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pusat Bantuan & FAQ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: semantic.textSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final (q, a) in faqItems) _buildFaqItem(ctx, q, a),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      final router = GoRouter.maybeOf(context);
                      if (router != null) {
                        goTopLevelRoute(context, '/panduan');
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PanduanFaqScreen(role: roleKey),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.menu_book_outlined, size: 18),
                    label: const Text('Buka Panduan & FAQ Lengkap'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFaqItem(BuildContext ctx, String q, String a) {
    final colorScheme = ctx.colorScheme;
    final semantic = ctx.semantic;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: semantic.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorScheme.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              q,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              a,
              style: TextStyle(
                fontSize: 12,
                color: semantic.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final colorScheme = ctx.colorScheme;
        final semantic = ctx.semantic;
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outline),
          ),
          title: Text(
            'Keluar dari Akun',
            style: TextStyle(color: colorScheme.onSurface),
          ),
          content: Text(
            'Apakah Anda yakin ingin keluar dari aplikasi Tata Saka Consultant?',
            style: TextStyle(fontSize: 13.5, color: semantic.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: ResponsiveBreakpoints.isDesktop(ctx)
                  ? WebButtonStyles.secondary(ctx, size: WebButtonSize.dialog)
                  : null,
              child: Text(
                'Batal',
                style: TextStyle(
                  color: ResponsiveBreakpoints.isDesktop(ctx)
                      ? null
                      : semantic.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ResponsiveBreakpoints.isDesktop(ctx)
                  ? WebButtonStyles.danger(ctx, size: WebButtonSize.dialog)
                  : ElevatedButton.styleFrom(
                      backgroundColor: semantic.danger,
                      foregroundColor: semantic.onDanger,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
              onPressed: () async {
                Navigator.pop(ctx);
                final userProf = context.read<UserProfileProvider>();
                await userProf.logout();
                if (!mounted) return;
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  Router.neglect(context, () => router.go('/login'));
                } else {
                  Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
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
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return Consumer<UserProfileProvider>(
      builder: (context, userProf, _) {
        final profileImage = userProf.profileImagePath;
        final isDesktop = ResponsiveBreakpoints.isDesktop(context);
        final inWebShell = WebShellScope.isInside(context);

        void openEditProfil() {
          final router = GoRouter.maybeOf(context);
          if (router != null) {
            router.go('/akun/profil');
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EditProfilScreen()),
            );
          }
        }

        final headerActions = [
          IconButton(
            icon: Icon(Icons.edit_outlined, color: semantic.accent),
            tooltip: 'Edit Profil',
            onPressed: openEditProfil,
          ),
          const SizedBox(width: 4),
        ];

        final mainBody = SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              20.0,
              20.0,
              20.0,
              20.0 + SakaFloatingNavScope.bottomInsetOf(context),
            ),
            child: SakaCenteredContent(
              maxWidth: 960,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── 1. PROFILE HEADER DENGAN GANTI FOTO ───
                  SakaSurfaceCard(
                    padding: const EdgeInsets.all(22),
                    accentTopColor: colorScheme.primary,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: _showImageSourceDialog,
                          child: Stack(
                            alignment: Alignment.bottomRight,
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: semantic.surfaceVariant,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: colorScheme.outline, width: 1.5),
                                ),
                                child: ClipOval(
                                  child: profileImage != null
                                      ? Image.file(
                                          File(profileImage),
                                          width: 80,
                                          height: 80,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => Icon(
                                            Icons.person,
                                            size: 50,
                                            color: semantic.textSecondary,
                                          ),
                                        )
                                      : Icon(
                                          Icons.person,
                                          size: 50,
                                          color: semantic.textSecondary,
                                        ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: colorScheme.surface, width: 2),
                                ),
                                child: Icon(
                                  Icons.camera_alt,
                                  color: colorScheme.onPrimary,
                                  size: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userProf.namaLengkap,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              SakaStatusBadge(
                                label: userProf.role,
                                foregroundColor: semantic.accent,
                                backgroundColor: semantic.accentContainer,
                              ),
                            ],
                          ),
                        ),
                        if (inWebShell) ...[
                          const SizedBox(width: 12),
                          WebActionButton(
                            label: 'Edit Profil',
                            icon: Icons.edit_outlined,
                            variant: WebButtonVariant.secondary,
                            size: WebButtonSize.toolbar,
                            onPressed: openEditProfil,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ─── 2. INFORMASI PROFIL CARD ───
                  Text(
                    userProf.tr('profil_info'),
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SakaSurfaceCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _buildProfileItem(Icons.person_outline, userProf.tr('nama_lengkap'), userProf.namaLengkap),
                        Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                        _buildProfileItem(Icons.badge_outlined, userProf.tr('username'), userProf.username),
                        Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                        _buildProfileItem(Icons.verified_user_outlined, userProf.tr('role'), userProf.role),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ─── 3. PROYEK TERKAIT ───
                  Text(
                    userProf.tr('proyek_terkait'),
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Consumer<ContractProvider>(
                    builder: (context, provider, child) {
                      // Hanya proyek yang benar-benar terkait akun ini:
                      // kontraktor → kegiatan yang ditugaskan kepadanya,
                      // dinas → kontrak dengan dinasUid/nama instansinya.
                      final contracts = ContractAccess.visibleContracts(
                        provider.contracts,
                        userProf,
                      );
                      if (contracts.isEmpty) {
                        final emptyMessage = userProf.isKontraktor
                            ? 'Belum ada kegiatan yang ditugaskan kepada akun Anda.'
                            : (userProf.isDinas
                                ? 'Belum ada proyek yang terkait dengan instansi Anda.'
                                : 'Belum ada proyek atau kontrak aktif.');
                        return SakaSurfaceCard(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              emptyMessage,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: semantic.textSecondary, fontSize: 13),
                            ),
                          ),
                        );
                      }
                      return Column(
                        children: contracts
                            .map((c) => _buildContractCard(c, userProf))
                            .toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // ─── 4. MENU LAINNYA ───
                  Text(
                    userProf.tr('menu_lainnya'),
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SakaSurfaceCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _buildMenuItem(
                          Icons.settings_outlined,
                          userProf.tr('pengaturan'),
                          userProf.tr('pengaturan_sub'),
                          onTap: () {
                            final router = GoRouter.maybeOf(context);
                            if (router != null) {
                              router.go('/akun/pengaturan');
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const PengaturanScreen()),
                              );
                            }
                          },
                        ),
                        Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                        _buildMenuItem(
                          Icons.security_outlined,
                          userProf.tr('keamanan'),
                          userProf.tr('keamanan_sub'),
                          onTap: () {
                            final router = GoRouter.maybeOf(context);
                            if (router != null) {
                              router.go('/akun/keamanan');
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const KeamananScreen()),
                              );
                            }
                          },
                        ),
                        Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                        _buildMenuItem(
                          Icons.help_outline,
                          userProf.tr('pusat_bantuan'),
                          userProf.tr('pusat_bantuan_sub'),
                          onTap: _showFaqDialog,
                        ),
                        Divider(height: 1, color: colorScheme.outline.withValues(alpha: 0.6)),
                        _buildMenuItem(
                          Icons.logout_rounded,
                          userProf.tr('logout'),
                          userProf.tr('logout_sub'),
                          iconBg: semantic.dangerContainer,
                          iconColor: semantic.danger,
                          titleColor: semantic.danger,
                          onTap: _showLogoutDialog,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),
                ],
              ),
            ),
          );

        if (widget.isEmbedded || inWebShell) {
          return mainBody;
        }

        if (isDesktop) {
          return WebDashboardLayout(
            title: userProf.tr('nav_account'),
            activeMenu: 'akun',
            actions: headerActions,
            child: mainBody,
          );
        }

        return Scaffold(
          backgroundColor: colorScheme.surfaceContainerLowest,
          appBar: AppBar(
            backgroundColor: colorScheme.surface,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
              onPressed: () => goBackWithShellHistory(context),
            ),
            title: Text(
              userProf.tr('nav_account'),
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
            actions: headerActions,
          ),
          body: mainBody,
        );
      },
    );
  }

  Widget _buildContractCard(ContractModel c, UserProfileProvider userProf) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    // Kontraktor hanya menghitung kegiatan yang ditugaskan kepadanya, bukan
    // seluruh kegiatan pada kontrak yang sama.
    final kegiatanCount =
        ContractAccess.visibleKegiatanEntries(c, userProf).length;
    return InkWell(
      onTap: () {
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          router.go('/kontrak/${c.id}?tab=0', extra: c);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DetailKontrakScreen(contract: c)),
          );
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.outline),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: semantic.accentContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.folder_shared_outlined,
                color: semantic.accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.namaKontrak,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$kegiatanCount Kegiatan • ${c.jenisKegiatan}',
                    style: TextStyle(color: semantic.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: semantic.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileItem(IconData icon, String title, String value) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        children: [
          Icon(icon, color: semantic.textSecondary, size: 20),
          const SizedBox(width: 14),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: semantic.textSecondary,
                fontWeight: FontWeight.w500,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(
    IconData icon,
    String title,
    String subtitle, {
    Color? iconBg,
    Color? iconColor,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBg ?? semantic.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor ?? colorScheme.onSurface, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: titleColor ?? colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: semantic.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: semantic.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}
