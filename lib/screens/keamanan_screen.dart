import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class KeamananScreen extends StatefulWidget {
  final bool isEmbedded;
  const KeamananScreen({super.key, this.isEmbedded = false});

  @override
  State<KeamananScreen> createState() => _KeamananScreenState();
}

class _KeamananScreenState extends State<KeamananScreen> {
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  // Syarat Password Validators
  bool get _hasMin8 => _newPasswordController.text.length >= 8;
  bool get _hasUpperLower =>
      _newPasswordController.text.contains(RegExp(r'[A-Z]')) &&
      _newPasswordController.text.contains(RegExp(r'[a-z]'));
  bool get _hasNumber => _newPasswordController.text.contains(RegExp(r'[0-9]'));
  bool get _hasSymbol =>
      _newPasswordController.text.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'));

  bool get _allRequirementsMet =>
      _hasMin8 && _hasUpperLower && _hasNumber && _hasSymbol;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitChangePassword() async {
    final currentPass = _currentPasswordController.text;
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (currentPass.isEmpty) {
      _showErrorSnackBar('Masukkan password saat ini.');
      return;
    }

    if (!_allRequirementsMet) {
      _showErrorSnackBar('Password baru belum memenuhi semua kriteria keamanan.');
      return;
    }

    if (newPass != confirmPass) {
      _showErrorSnackBar('Konfirmasi password tidak cocok dengan password baru.');
      return;
    }

    if (newPass == currentPass) {
      _showErrorSnackBar('Password baru tidak boleh sama dengan password saat ini.');
      return;
    }

    final provider = context.read<UserProfileProvider>();
    final success = await provider.changePassword(currentPass, newPass);
    if (!mounted) return;
    if (!success) {
      _showErrorSnackBar(
        'Password gagal diubah. Password saat ini salah atau sesi login tidak aktif.',
      );
      return;
    }
    if (success) {
      final semantic = context.semantic;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_outline, color: semantic.onSuccess, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Password berhasil diperbarui.',
                  style: TextStyle(color: semantic.onSuccess),
                ),
              ),
            ],
          ),
          backgroundColor: semantic.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  void _showErrorSnackBar(String message) {
    final semantic = context.semantic;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(color: semantic.onDanger),
        ),
        backgroundColor: semantic.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showUnavailableSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Fitur ini belum tersedia.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _showLogoutAllDialog(BuildContext context) {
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
            'Keluar Dari Semua Perangkat',
            style: TextStyle(color: colorScheme.onSurface),
          ),
          content: Text(
            'Apakah Anda yakin ingin mengeluarkan sesi dari seluruh perangkat lain? Anda akan tetap login di perangkat ini, namun perangkat lain harus login ulang.',
            style: TextStyle(
              fontSize: 13,
              color: semantic.textSecondary,
              height: 1.4,
            ),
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
              style: ElevatedButton.styleFrom(
                backgroundColor: semantic.warning,
                foregroundColor: semantic.onWarning,
                elevation: 0,
                minimumSize: ResponsiveBreakpoints.isDesktop(ctx)
                    ? const Size(88, 40)
                    : null,
                padding: ResponsiveBreakpoints.isDesktop(ctx)
                    ? const EdgeInsets.symmetric(horizontal: 18, vertical: 10)
                    : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    ResponsiveBreakpoints.isDesktop(ctx) ? 10 : 8,
                  ),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                context.read<UserProfileProvider>().logoutFromAllOtherDevices();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          color: semantic.onSuccess,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Berhasil keluar dari seluruh perangkat lain.',
                            style: TextStyle(color: semantic.onSuccess),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: semantic.success,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
              child: const Text('Keluar Semua'),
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
    final inWebShell = WebShellScope.isInside(context);
    final hideAppBar = widget.isEmbedded || inWebShell;

    return Scaffold(
      backgroundColor:
          hideAppBar ? Colors.transparent : colorScheme.surfaceContainerLowest,
      appBar: hideAppBar
          ? null
          : AppBar(
              backgroundColor: colorScheme.surface,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
                onPressed: () => goBackOrParent(context, '/akun'),
              ),
              title: Text(
                'Keamanan',
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
            ),
      body: Consumer<UserProfileProvider>(
        builder: (context, userProf, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: SakaCenteredContent(
              maxWidth: 820,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ─── 1. UBAH PASSWORD CARD ───
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'Ubah Password',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  SakaSurfaceCard(
                    padding: const EdgeInsets.all(20),
                    accentTopColor: colorScheme.primary,
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Password Saat Ini
                    Text(
                      'Password Saat ini',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _currentPasswordController,
                      obscureText: _obscureCurrent,
                      style: TextStyle(color: colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Masukkan password saat ini',
                        hintStyle: TextStyle(
                          fontSize: 13.5,
                          color: semantic.textSecondary,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureCurrent
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: semantic.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                        ),
                      ),
                    ),
                    Divider(height: 24, color: colorScheme.outline),

                    // Password Baru
                    Text(
                      'Password Baru',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _newPasswordController,
                      obscureText: _obscureNew,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(color: colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Masukkan password baru',
                        hintStyle: TextStyle(
                          fontSize: 13.5,
                          color: semantic.textSecondary,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureNew
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: semantic.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _obscureNew = !_obscureNew),
                        ),
                      ),
                    ),
                    Divider(height: 24, color: colorScheme.outline),

                    // Konfirmasi Password Baru
                    Text(
                      'Konfirmasi Password Baru',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: semantic.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirm,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(color: colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Masukkan kembali password baru',
                        hintStyle: TextStyle(
                          fontSize: 13.5,
                          color: semantic.textSecondary,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: semantic.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // ─── 2. SYARAT PASSWORD CARD ───
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: semantic.accentContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: semantic.accent.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Syarat Password',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildRequirementItem(context, 'Minimal 8 Karakter', _hasMin8),
                    const SizedBox(height: 8),
                    _buildRequirementItem(context, 'Mengandung huruf besar dan kecil', _hasUpperLower),
                    const SizedBox(height: 8),
                    _buildRequirementItem(context, 'Mengandung angka', _hasNumber),
                    const SizedBox(height: 8),
                    _buildRequirementItem(context, 'Mengandung simbol', _hasSymbol),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ─── 3. TOMBOL SIMPAN PASSWORD ───
              ElevatedButton(
                onPressed: _submitChangePassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text(
                  'Simpan Password',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // ─── 4. AKTIVITAS LOGIN TERAKHIR ───
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aktivitas Login Terakhir',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface.withValues(alpha: 0.50),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Belum tersedia',
                      style: TextStyle(
                        fontSize: 12,
                        color: semantic.textSecondary.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colorScheme.outline.withValues(alpha: 0.7),
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _showUnavailableSnackBar(context),
                    borderRadius: BorderRadius.circular(16),
                    splashColor: Colors.transparent,
                    highlightColor:
                        semantic.surfaceVariant.withValues(alpha: 0.45),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: semantic.surfaceVariant
                                      .withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.devices_outlined,
                                  color: semantic.textSecondary
                                      .withValues(alpha: 0.45),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Riwayat aktivitas login perangkat',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurface
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Belum tersedia',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: semantic.textSecondary
                                            .withValues(alpha: 0.75),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          color: colorScheme.outline.withValues(alpha: 0.6),
                        ),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          alignment: Alignment.center,
                          child: Text(
                            'Lihat Semua Aktivitas',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: semantic.textSecondary
                                  .withValues(alpha: 0.50),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ─── 5. KELUAR DARI SEMUA PERANGKAT BUTTON ───
              OutlinedButton.icon(
                onPressed: () => _showLogoutAllDialog(context),
                style: OutlinedButton.styleFrom(
                  backgroundColor: colorScheme.surface,
                  foregroundColor: semantic.warning,
                  side: BorderSide(color: semantic.warning, width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: Icon(Icons.logout_rounded, size: 18, color: semantic.warning),
                label: Text(
                  'Keluar Dari Semua Perangkat',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: semantic.warning,
                  ),
                ),
              ),
              const SizedBox(height: 36),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRequirementItem(BuildContext context, String text, bool isMet) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isMet ? semantic.accent : colorScheme.outline,
          ),
          child: Icon(
            Icons.check,
            size: 13,
            color: isMet ? colorScheme.onPrimary : semantic.textSecondary,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isMet ? FontWeight.w600 : FontWeight.normal,
            color: isMet ? colorScheme.onSurface : semantic.textSecondary,
          ),
        ),
      ],
    );
  }
}
