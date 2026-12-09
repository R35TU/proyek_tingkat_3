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
                child: Image.asset(
                  'assets/images/landingpage.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 150,
                    color: colorScheme.primaryContainer,
                  ),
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
    final paintBase = Paint()..color = baseColor;
    final paintDanger = Paint()..color = dangerColor;
    final paintAccent = Paint()..color = accentColor;

    // Red Wave
    final pathRed = Path();
    pathRed.moveTo(0, size.height * 0.3);
    pathRed.quadraticBezierTo(
        size.width * 0.3, size.height * 0.5, size.width * 0.6, size.height * 0.8);
    pathRed.lineTo(0, size.height * 0.8);
    pathRed.close();
    canvas.drawPath(pathRed, paintDanger);

    // Blue Wave
    final pathBlue = Path();
    pathBlue.moveTo(size.width, size.height * 0.2);
    pathBlue.quadraticBezierTo(
        size.width * 0.6, size.height * 0.6, size.width * 0.3, size.height * 0.9);
    pathBlue.lineTo(size.width, size.height * 0.9);
    pathBlue.close();
    canvas.drawPath(pathBlue, paintAccent);

    // Base Wave
    final pathBase = Path();
    pathBase.moveTo(0, size.height * 0.5);
    pathBase.quadraticBezierTo(
        size.width * 0.5, size.height * 0.7, size.width, size.height * 0.5);
    pathBase.lineTo(size.width, size.height);
    pathBase.lineTo(0, size.height);
    pathBase.close();
    canvas.drawPath(pathBase, paintBase);
  }

  @override
  bool shouldRepaint(covariant SplashFooterPainter oldDelegate) =>
      oldDelegate.baseColor != baseColor ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.dangerColor != dangerColor;
}
