import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/widgets/landing_backgrounds.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool obscurePassword = true;
  bool rememberMe = true;
  bool _isLoggingIn = false;

  late TextEditingController _emailController;
  late TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    // Jika sudah ada sesi aktif, langsung arahkan ke dashboard yang sesuai
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userProf = context.read<UserProfileProvider>();
      if (!userProf.isInitialized) return;
      final isAuth = userProf.isAuthenticated;
      if (isAuth) {
        final target = userProf.role.toLowerCase() == 'admin'
            ? '/admin'
            : '/dashboard';
        final router = GoRouter.maybeOf(context);
        if (router != null) {
          Router.neglect(context, () => router.go(target));
        }
      }
    });
  }

  void _handleBack(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/landing');
      }
      return;
    }
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _performLogin() async {
    final username = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (_isLoggingIn || password.isEmpty) return;

    setState(() => _isLoggingIn = true);

    final userProf = context.read<UserProfileProvider>();
    final success = await userProf.login(
      username,
      password,
    );

    if (!mounted) return;
    setState(() => _isLoggingIn = false);

    if (success) {
      final target = userProf.role.toLowerCase() == 'admin'
          ? '/admin'
          : '/dashboard';
      Router.neglect(context, () => context.go(target));
    } else {
      final semantic = context.semantic;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Username/Email atau password salah. Silakan coba kembali.',
            style: TextStyle(color: semantic.onDanger),
          ),
          backgroundColor: semantic.danger,
        ),
      );
    }
  }

  InputDecoration _buildPillInputDecoration({
    required BuildContext context,
    required IconData prefixIcon,
    required String hintText,
    Widget? suffixIcon,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    final borderColor =
        isDark ? colorScheme.outline : const Color(0xFFD8DCE3);
    final focusBorderColor =
        isDark ? colorScheme.primary : const Color(0xFF1F2937);
    final fillColor = isDark ? semantic.surfaceVariant : const Color(0xFFF3F4F6);
    final hintColor =
        isDark ? semantic.textSecondary : const Color(0xFF8793A5);
    final iconColor =
        isDark ? semantic.textSecondary : const Color(0xFF556275);

    OutlineInputBorder pillBorder(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(99),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: hintColor, fontWeight: FontWeight.w500),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 18, right: 10),
        child: Icon(prefixIcon, size: 20, color: iconColor),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 50, minHeight: 24),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: fillColor,
      contentPadding: EdgeInsets.fromLTRB(
        18,
        16,
        suffixIcon != null ? 10 : 20,
        16,
      ),
      border: pillBorder(borderColor),
      enabledBorder: pillBorder(borderColor),
      focusedBorder: pillBorder(focusBorderColor, width: 1.5),
    );
  }

  Widget _buildBackButton(
    BuildContext context, {
    required bool isSplitDesktop,
  }) {
    final colorScheme = context.colorScheme;
    final isDark = context.isDarkMode;
    final ink = isDark ? colorScheme.onSurface : const Color(0xFF1F2937);

    return Tooltip(
      message: 'Kembali ke Landing Page',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.10),
              blurRadius: 30,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Material(
              color: (isDark ? colorScheme.surface : Colors.white)
                  .withValues(alpha: 0.88),
              shape: StadiumBorder(
                side: BorderSide(
                  color: isDark
                      ? colorScheme.outline.withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.8),
                ),
              ),
              child: InkWell(
                onTap: () => _handleBack(context),
                customBorder: const StadiumBorder(),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isSplitDesktop ? 20 : 16,
                    vertical: 11,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back_rounded, size: 18, color: ink),
                      const SizedBox(width: 8),
                      Text(
                        'Beranda',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShowcasePanel(
    BuildContext context, {
    required double maxWidth,
    required double viewportHeight,
  }) {
    final colorScheme = context.colorScheme;
    final isDark = context.isDarkMode;
    final double panelHeight =
        math.min(600.0, math.max(420.0, viewportHeight * 0.72));
    final double headlineSize = (maxWidth * 0.048).clamp(24.0, 34.0);

    return Container(
      height: panelHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: isDark ? colorScheme.surface : const Color(0xFF1F2937),
        border: isDark ? Border.all(color: colorScheme.outline) : null,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F1626).withValues(alpha: isDark ? 0.45 : 0.20),
            blurRadius: 70,
            offset: const Offset(0, 30),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/landing/udara_kawasan.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.center,
            cacheWidth: 1080,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1F2937), Color(0xFF0F172A)],
                ),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.45, 1.0],
                colors: [Colors.transparent, Color(0x8C1F2937)],
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xEB0F172A)
                    : const Color(0xE01F2937),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.10),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: headlineSize,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.08,
                        letterSpacing: -1.1,
                      ),
                      children: const [
                        TextSpan(text: 'Ngrancang\n'),
                        TextSpan(
                          text: 'Kanthi Titi.',
                        ),
                        const TextSpan(text: '\nNgawal\n'),
                        TextSpan(
                          text: 'Nganti Tutug.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Pantau progres, laporan, dan koordinasi proyek dalam satu sistem.',
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.6,
                      color: Color(0xFFD3D9E4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard(
    BuildContext context, {
    required bool isSplitDesktop,
    required double viewportWidth,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    final primaryButtonBg =
        isDark ? colorScheme.primary : const Color(0xFF1F2937);
    final primaryButtonFg =
        isDark ? colorScheme.onPrimary : Colors.white;
    final dotColor =
        isDark ? const Color(0xFFF87171) : const Color(0xFFC4121A);
    final haloColor = isDark
        ? colorScheme.surfaceContainerLowest.withValues(alpha: 0.9)
        : const Color(0xFFF3F4F6).withValues(alpha: 0.9);
    final subTextColor =
        isDark ? semantic.textSecondary : const Color(0xFF4B576A);
    final toggleColor =
        isDark ? semantic.textSecondary : const Color(0xFF556275);
    final compactMobile = viewportWidth < 380;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        padding: isSplitDesktop
            ? const EdgeInsets.all(40)
            : EdgeInsets.symmetric(
                horizontal: compactMobile ? 20 : 24,
                vertical: 32,
              ),
        decoration: BoxDecoration(
          color: isDark ? colorScheme.surface : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDark ? colorScheme.outline : const Color(0xFFE2E8F0),
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF0F1626).withValues(alpha: 0.12),
                    blurRadius: 80,
                    offset: const Offset(0, 30),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Circular Logo Emblem
            Center(
              child: Container(
                width: 88,
                height: 88,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: semantic.documentPaper,
                  boxShadow: [
                    BoxShadow(
                      color: haloColor,
                      spreadRadius: 10,
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: const Color(0xFF0F1626)
                          .withValues(alpha: isDark ? 0.35 : 0.14),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/logoRev.png',
                  fit: BoxFit.contain,
                  cacheHeight: 276,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.business,
                    size: 48,
                    color: semantic.documentInk,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Welcome Title ("Selamat Datang." with red dot, preserving 'Selamat Datang' match)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'Selamat Datang',
                    style: TextStyle(
                      fontSize: compactMobile ? 28 : 34,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                      height: 1.05,
                      letterSpacing: -1.3,
                    ),
                  ),
                  Text(
                    '.',
                    style: TextStyle(
                      fontSize: compactMobile ? 28 : 34,
                      fontWeight: FontWeight.w800,
                      color: dotColor,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Silakan masuk ke akun Anda\nuntuk melanjutkan sistem monitoring proyek.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: subTextColor,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 28),

            // Username atau Email Field
            Text(
              'Username atau Email',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _emailController,
              textInputAction: TextInputAction.next,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurface,
              ),
              decoration: _buildPillInputDecoration(
                context: context,
                prefixIcon: Icons.person_outline_rounded,
                hintText: 'Masukkan username atau email',
              ),
            ),
            const SizedBox(height: 18),

            // Password Field
            Text(
              'Password',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _passwordController,
              obscureText: obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _performLogin(),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurface,
              ),
              decoration: _buildPillInputDecoration(
                context: context,
                prefixIcon: Icons.lock_outline_rounded,
                hintText: 'Masukkan password',
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TextButton(
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: toggleColor,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      obscurePassword ? 'Tampilkan' : 'Sembunyi',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Remember Me
            InkWell(
              onTap: () => setState(() => rememberMe = !rememberMe),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 20,
                      width: 20,
                      child: Checkbox(
                        value: rememberMe,
                        onChanged: (val) {
                          setState(() {
                            rememberMe = val ?? true;
                          });
                        },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                        activeColor: primaryButtonBg,
                        checkColor: primaryButtonFg,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Ingat saya',
                      style: TextStyle(
                        fontSize: 14,
                        color: subTextColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button ("Masuk ke Sistem →")
            ElevatedButton(
              onPressed: _isLoggingIn ? null : _performLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryButtonBg,
                disabledBackgroundColor:
                    primaryButtonBg.withValues(alpha: 0.65),
                foregroundColor: primaryButtonFg,
                disabledForegroundColor: primaryButtonFg,
                minimumSize: const Size(double.infinity, 54),
                padding: const EdgeInsets.symmetric(horizontal: 26),
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              child: _isLoggingIn
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: primaryButtonFg,
                      ),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Masuk ke Sistem',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: primaryButtonFg,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = context.isDarkMode;
    final double width = MediaQuery.sizeOf(context).width;
    final bool isSplitDesktop = width >= 900;
    final bool isWideDesktop = width >= 1120;

    final pageBg = isDark
        ? colorScheme.surfaceContainerLowest
        : const Color(0xFFF3F4F6);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBack(context);
        }
      },
      child: Scaffold(
        backgroundColor: pageBg,
        body: SafeArea(
          child: LoginArchitecturalBackground(
            gridColor:
                colorScheme.onSurface.withValues(alpha: isDark ? 0.05 : 0.045),
            contourColor:
                colorScheme.onSurface.withValues(alpha: isDark ? 0.075 : 0.07),
            crosshairColor:
                colorScheme.onSurface.withValues(alpha: isDark ? 0.22 : 0.25),
            bridgeStrokeColor: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFF1F2937).withValues(alpha: 0.11),
            child: Stack(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final double topInset = isSplitDesktop ? 88 : 76;
                    final double bottomInset = isSplitDesktop ? 88 : 48;

                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        isSplitDesktop ? (isWideDesktop ? 56 : 28) : 20,
                        topInset,
                        isSplitDesktop ? (isWideDesktop ? 56 : 28) : 20,
                        bottomInset,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0.0,
                            constraints.maxHeight - topInset - bottomInset,
                          ),
                        ),
                        child: isSplitDesktop
                            ? Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1320,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        flex: 105,
                                        child: LayoutBuilder(
                                          builder: (ctx, leftBox) =>
                                              _buildShowcasePanel(
                                            ctx,
                                            maxWidth: leftBox.maxWidth,
                                            viewportHeight:
                                                constraints.maxHeight,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: isWideDesktop ? 48 : 28),
                                      Expanded(
                                        flex: 100,
                                        child: Center(
                                          child: _buildLoginCard(
                                            context,
                                            isSplitDesktop: true,
                                            viewportWidth: width,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : Center(
                                child: _buildLoginCard(
                                  context,
                                  isSplitDesktop: false,
                                  viewportWidth: width,
                                ),
                              ),
                      ),
                    );
                  },
                ),
                Positioned(
                  left: isSplitDesktop ? 28 : 16,
                  top: isSplitDesktop ? 20 : 12,
                  child: _buildBackButton(
                    context,
                    isSplitDesktop: isSplitDesktop,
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
