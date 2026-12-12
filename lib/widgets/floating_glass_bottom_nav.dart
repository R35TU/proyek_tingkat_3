import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';

/// Returns `true` only on Android mobile viewports (`< 900px`, non-web),
/// leaving Desktop Web, Mobile Web, and tablet/desktop shells completely untouched.
bool useAndroidFloatingGlassNav(BuildContext context) {
  if (kIsWeb) return false;
  if (defaultTargetPlatform != TargetPlatform.android) return false;
  return !ResponsiveBreakpoints.isDesktop(context);
}

/// Provides floating bottom navigation state and safe scroll clearance to
/// top-level Android mobile screens rendered under [Scaffold.extendBody].
class SakaFloatingNavScope extends InheritedWidget {
  final bool isActive;
  final double bottomClearance;

  const SakaFloatingNavScope({
    super.key,
    required this.isActive,
    this.bottomClearance = 0.0,
    required super.child,
  });

  static bool isActiveOf(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<SakaFloatingNavScope>();
    return scope?.isActive ?? false;
  }

  /// Extra bottom scroll padding so scrollable content can glide underneath the
  /// frosted glass bar for blur while the last item still clears the capsule.
  static double bottomInsetOf(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<SakaFloatingNavScope>();
    if (scope == null || !scope.isActive) return 0.0;
    if (scope.bottomClearance > 0.0) return scope.bottomClearance;
    return MediaQuery.viewPaddingOf(context).bottom + 94.0;
  }

  @override
  bool updateShouldNotify(SakaFloatingNavScope oldWidget) =>
      isActive != oldWidget.isActive ||
      bottomClearance != oldWidget.bottomClearance;
}

/// iOS-inspired floating frosted glassmorphism bottom navigation capsule for
/// SAKA-REP Android mobile top-level tabs.
class SakaFloatingGlassBottomNav extends StatelessWidget {
  final int currentIndex;
  final List<BottomNavigationBarItem> items;
  final ValueChanged<int> onTap;

  const SakaFloatingGlassBottomNav({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final double labelFontSize =
        (items.length >= 5 && screenWidth < 360) ? 10.0 : 10.8;

    final int safeIndex = currentIndex.clamp(0, items.length - 1);
    final Color activeColor = colorScheme.primary;
    final Color inactiveColor = semantic.textSecondary;

    final BorderRadius outerRadius = BorderRadius.circular(32);
    final BorderRadius itemRadius = BorderRadius.circular(26);

    final Color borderColor = isDark
        ? Colors.white.withValues(alpha: 0.15)
        : Colors.white.withValues(alpha: 0.88);
    final Color outerRimColor = isDark
        ? colorScheme.outline.withValues(alpha: 0.45)
        : colorScheme.outline.withValues(alpha: 0.35);

    final List<Color> glassGradient = isDark
        ? [
            const Color(0xFF1E293B).withValues(alpha: 0.78),
            const Color(0xFF0F172A).withValues(alpha: 0.70),
          ]
        : [
            Colors.white.withValues(alpha: 0.80),
            colorScheme.surface.withValues(alpha: 0.66),
          ];

    final Color indicatorFill = isDark
        ? colorScheme.primary.withValues(alpha: 0.22)
        : colorScheme.primary.withValues(alpha: 0.11);
    final Color indicatorBorder = isDark
        ? colorScheme.primary.withValues(alpha: 0.34)
        : colorScheme.primary.withValues(alpha: 0.18);

    return SafeArea(
      top: false,
      left: true,
      right: true,
      bottom: true,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: outerRadius,
                border: Border.all(color: outerRimColor, width: 0.75),
                boxShadow: isDark
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.48),
                          blurRadius: 28,
                          spreadRadius: -2,
                          offset: const Offset(0, 12),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: const Color(0xFF0F172A)
                              .withValues(alpha: 0.12),
                          blurRadius: 28,
                          spreadRadius: -2,
                          offset: const Offset(0, 12),
                        ),
                        BoxShadow(
                          color: const Color(0xFF0F172A)
                              .withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: ClipRRect(
                borderRadius: outerRadius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: Container(
                    height: 64,
                    decoration: BoxDecoration(
                      borderRadius: outerRadius,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: glassGradient,
                      ),
                      border: Border.all(color: borderColor, width: 1.05),
                    ),
                    child: Stack(
                      children: [
                        // Subtle top glass specular sheen
                        Positioned(
                          top: 0,
                          left: 24,
                          right: 24,
                          height: 1.2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(
                                    alpha: isDark ? 0.18 : 0.72,
                                  ),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final slotWidth =
                                  constraints.maxWidth / items.length;
                              return Stack(
                                children: [
                                  AnimatedPositioned(
                                    duration: const Duration(milliseconds: 240),
                                    curve: Curves.easeOutCubic,
                                    left: safeIndex * slotWidth,
                                    top: 0,
                                    bottom: 0,
                                    width: slotWidth,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: indicatorFill,
                                        borderRadius: itemRadius,
                                        border: Border.all(
                                          color: indicatorBorder,
                                          width: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      for (int i = 0; i < items.length; i++)
                                        Expanded(
                                          child: _FloatingNavTabButton(
                                            item: items[i],
                                            isSelected: i == safeIndex,
                                            activeColor: activeColor,
                                            inactiveColor: inactiveColor,
                                            labelFontSize: labelFontSize,
                                            borderRadius: itemRadius,
                                            onTap: () => onTap(i),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              );
                            },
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
      ),
    );
  }
}

class _FloatingNavTabButton extends StatelessWidget {
  final BottomNavigationBarItem item;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final double labelFontSize;
  final BorderRadius borderRadius;
  final VoidCallback onTap;

  const _FloatingNavTabButton({
    required this.item,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.labelFontSize,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color fg = isSelected ? activeColor : inactiveColor;
    final String labelText = item.label ?? '';

    return Semantics(
      selected: isSelected,
      button: true,
      label: item.tooltip ?? labelText,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: borderRadius,
          splashColor: activeColor.withValues(alpha: 0.12),
          highlightColor: activeColor.withValues(alpha: 0.06),
          onTap: onTap,
          child: SizedBox(
            height: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: isSelected ? 1.06 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: isSelected ? 1.0 : 0.78,
                      duration: const Duration(milliseconds: 180),
                      child: IconTheme(
                        data: IconThemeData(size: 21, color: fg),
                        child: isSelected ? item.activeIcon : item.icon,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    style: TextStyle(
                      fontSize: labelFontSize,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: fg,
                      height: 1.15,
                    ),
                    child: Text(
                      labelText,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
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
