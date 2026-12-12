import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  Timer? _navTimer;
  late final AnimationController _animController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _progressAnimation;
  UserProfileProvider? _userProfileProvider;
  bool _minDurationElapsed = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );
    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );
    _progressAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.15, 1.0, curve: Curves.easeInOut),
    );
    _animController.forward();

    _navTimer = Timer(const Duration(milliseconds: 1500), () {
      _minDurationElapsed = true;
      _tryNavigate();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<UserProfileProvider>();
    if (!identical(_userProfileProvider, provider)) {
      _userProfileProvider?.removeListener(_onAuthStateChanged);
      _userProfileProvider = provider;
      _userProfileProvider?.addListener(_onAuthStateChanged);
    }
    _tryNavigate();
  }

  void _onAuthStateChanged() {
    _tryNavigate();
  }

  void _tryNavigate() {
    if (!mounted || _hasNavigated || !_minDurationElapsed) return;
    final userProf = _userProfileProvider ?? context.read<UserProfileProvider>();
    if (!userProf.isInitialized) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;

    _hasNavigated = true;
    final target = userProf.isAuthenticated
        ? (userProf.role.toLowerCase() == 'admin' ? '/admin' : '/dashboard')
        : '/landing';

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      Router.neglect(context, () => router.go(target));
    } else {
      Navigator.of(context).pushReplacementNamed(target);
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _navTimer = null;
    _userProfileProvider?.removeListener(_onAuthStateChanged);
    _animController.dispose();
    super.dispose();
  }

  Widget _buildSplashBody() {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      body: Stack(
        children: [
          // Center Logo, Animation & Loading Indicator
          Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.documentPaper,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: colorScheme.outline,
                          width: 1,
                        ),
                      ),
                      child: Image.asset(
                        'assets/images/logoRev.png',
                        width: 220,
                        errorBuilder: (context, error, stackTrace) {
                          return Text(
                            'CV. TATA SAKA',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: semantic.documentInk,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: 160,
                      child: AnimatedBuilder(
                        animation: _progressAnimation,
                        builder: (context, _) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: _progressAnimation.value,
                              minHeight: 4,
                              backgroundColor: semantic.surfaceVariant,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                colorScheme.primary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Memuat aplikasi...',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: semantic.textSecondary,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Footer Shape (khusus tampilan mobile agar tidak menimpa logo pada Web desktop/layar awal)
          if (!kIsWeb && !ResponsiveBreakpoints.isDesktop(context))
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final screenHeight = MediaQuery.sizeOf(context).height;
                    final waveHeight = (constraints.maxWidth * (735 / 1600))
                        .clamp(120.0, screenHeight * 0.25);
                    return SizedBox(
                      width: double.infinity,
                      height: waveHeight,
                      child: CustomPaint(
                        key: const ValueKey('splash_footer_wave'),
                        painter: const SplashFooterPainter(
                          baseColor: Color(0xFF000000),
                          accentColor: Color(0xFF0E36EC),
                          dangerColor: Color(0xFFE51C19),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _buildSplashBody();
  }
}

class SplashFooterPainter extends CustomPainter {
  final Color baseColor;
  final Color accentColor;
  final Color dangerColor;

  const SplashFooterPainter({
    required this.baseColor,
    required this.accentColor,
    required this.dangerColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paintBase = Paint()
      ..color = baseColor
      ..isAntiAlias = true;
    final paintDanger = Paint()
      ..color = dangerColor
      ..isAntiAlias = true;
    final paintAccent = Paint()
      ..color = accentColor
      ..isAntiAlias = true;

    // Red crescent wave (left)
    final pathRed = Path()
      ..moveTo(0, h * 0.071)
      ..quadraticBezierTo(w * 0.235, h * 0.398, w * 0.50, h * 0.448)
      ..lineTo(w * 0.50, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(pathRed, paintDanger);

    // Blue crescent wave (right)
    final pathBlue = Path()
      ..moveTo(w, h * 0.113)
      ..quadraticBezierTo(w * 0.720, h * 0.410, w * 0.43, h * 0.444)
      ..lineTo(w * 0.43, h)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(pathBlue, paintAccent);

    // Solid base wave (bottom)
    final pathBase = Path()
      ..moveTo(0, h * 0.261)
      ..cubicTo(w * 0.28, h * 0.505, w * 0.72, h * 0.515, w, h * 0.283)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(pathBase, paintBase);
  }

  @override
  bool shouldRepaint(covariant SplashFooterPainter oldDelegate) =>
      oldDelegate.baseColor != baseColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.dangerColor != dangerColor;
}
