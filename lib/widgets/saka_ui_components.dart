import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/landing_backgrounds.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';

/// Shared architectural UI components aligned with the SAKA-REP Landing & Login
/// visual identity (CV. Tata Saka Consultant).
///
/// Prioritizes:
/// - Subtle architectural depth on workspace backgrounds ([SakaWorkspaceBackdrop])
/// - Judicious glassmorphism for shell/floating panels ([SakaGlassPanel])
/// - Solid high-contrast elevated cards for content, tables & forms ([SakaSurfaceCard])
/// - Refined typography, tabular metrics, and smooth desktop hover micro-interactions.

/// Architectural workspace backdrop with subtle radial depth and a faint 48px
/// engineering blueprint grid on desktop/web, keeping full readability.
class SakaWorkspaceBackdrop extends StatelessWidget {
  final Widget child;
  final bool showGrid;

  const SakaWorkspaceBackdrop({
    super.key,
    required this.child,
    this.showGrid = true,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);

    final Color bgBase = cs.surfaceContainerLowest;
    final Color topTint = isDark
        ? sem.brandBlue.withValues(alpha: 0.08)
        : sem.brandBlue.withValues(alpha: 0.035);
    final Color cornerTint = isDark
        ? sem.brandRed.withValues(alpha: 0.05)
        : sem.brandRed.withValues(alpha: 0.025);
    final Color gridColor = isDark
        ? cs.onSurface.withValues(alpha: 0.035)
        : cs.onSurface.withValues(alpha: 0.028);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bgBase,
        gradient: isDesktop
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(topTint, bgBase),
                  bgBase,
                  Color.alphaBlend(cornerTint, bgBase),
                ],
                stops: const [0.0, 0.45, 1.0],
              )
            : null,
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (showGrid && isDesktop)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: LandingGridPainter(
                      lineColor: gridColor,
                      gridSize: 48,
                      mask: LandingGridMask.verticalFadeTop,
                    ),
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Subtle glassmorphic panel reserved for top navigation, sidebar chrome,
/// floating summaries, and modal headers.
class SakaGlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final double blurSigma;
  final Border? border;
  final bool showShadow;
  final Color? tintColor;

  const SakaGlassPanel({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.blurSigma = 14,
    this.border,
    this.showShadow = true,
    this.tintColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;
    final radius = borderRadius ?? BorderRadius.circular(16);

    final Color surfaceFill =
        tintColor ??
        (isDark
            ? sem.glassSurface.withValues(alpha: 0.84)
            : sem.glassSurface.withValues(alpha: 0.88));

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: (!isDark && showShadow)
            ? [
                BoxShadow(
                  color: sem.elevatedShadow,
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ]
            : const [],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: surfaceFill,
              borderRadius: radius,
              border:
                  border ??
                  Border.all(
                    color: isDark ? cs.outline : sem.glassBorder,
                    width: 1,
                  ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Elevated solid surface card with crisp border, soft light-mode elevation,
/// optional top brand accent strip, and optional lightweight desktop hover state.
class SakaSurfaceCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? accentTopColor;
  final double accentTopHeight;
  final bool enableHover;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const SakaSurfaceCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 16,
    this.backgroundColor,
    this.borderColor,
    this.accentTopColor,
    this.accentTopHeight = 3.5,
    this.enableHover = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<SakaSurfaceCard> createState() => _SakaSurfaceCardState();
}

class _SakaSurfaceCardState extends State<SakaSurfaceCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;
    final isInteractive = widget.enableHover || widget.onTap != null;
    final radius = BorderRadius.circular(widget.borderRadius);

    final Color bg = widget.backgroundColor ?? cs.surface;
    final Color baseBorder = widget.borderColor ?? cs.outline;
    final Color activeBorder = _hovered && isInteractive
        ? cs.primary.withValues(alpha: isDark ? 0.55 : 0.35)
        : baseBorder;

    Widget content = widget.padding != null
        ? Padding(padding: widget.padding!, child: widget.child)
        : widget.child;

    if (widget.accentTopColor != null) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: widget.accentTopHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  widget.accentTopColor!,
                  widget.accentTopColor!.withValues(alpha: 0.65),
                ],
              ),
            ),
          ),
          content,
        ],
      );
    }

    if (widget.onTap != null || widget.onLongPress != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          hoverColor: cs.primary.withValues(alpha: 0.03),
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: content,
        ),
      );
    }

    final Widget card = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      margin: widget.margin,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(color: activeBorder, width: 1),
        boxShadow: isDark
            ? (_hovered && isInteractive
                  ? [
                      BoxShadow(
                        color: cs.primary.withValues(alpha: 0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const [])
            : [
                BoxShadow(
                  color: _hovered && isInteractive
                      ? sem.elevatedShadow.withValues(alpha: 0.14)
                      : sem.elevatedShadow.withValues(alpha: 0.06),
                  blurRadius: _hovered && isInteractive ? 18 : 12,
                  offset: Offset(0, _hovered && isInteractive ? 6 : 3),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );

    if (!isInteractive) return card;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) {
        if (mounted) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (mounted) setState(() => _hovered = false);
      },
      child: card,
    );
  }
}

/// Modern KPI statistic card with tabular numerals, tinted icon frame,
/// subtle accent bar, and lightweight desktop hover response.
class SakaStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final String? subtitle;
  final double? width;
  final bool compact;

  const SakaStatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    this.subtitle,
    this.width,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);

    final Widget card = SakaSurfaceCard(
      enableHover: isDesktop,
      borderRadius: 16,
      accentTopColor: iconColor.withValues(alpha: 0.75),
      accentTopHeight: 3,
      padding: EdgeInsets.all(compact ? 12 : (isDesktop ? 18 : 14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: sem.textSecondary,
                    fontSize: compact ? 11 : (isDesktop ? 12 : 11.5),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.15,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: EdgeInsets.all(compact ? 7 : 9),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: iconColor.withValues(alpha: 0.22),
                    width: 1,
                  ),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: compact ? 16 : 19,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 10 : 14),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: cs.onSurface,
              fontSize: compact ? 22 : (isDesktop ? 28 : 24),
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              height: 1.05,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: sem.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: card);
    }
    return card;
  }
}

/// Refined pill badge for status, category, or role labels.
class SakaStatusBadge extends StatelessWidget {
  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final IconData? icon;
  final bool showDot;
  final double fontSize;
  final EdgeInsetsGeometry? padding;

  const SakaStatusBadge({
    super.key,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    this.icon,
    this.showDot = false,
    this.fontSize = 11.5,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: foregroundColor.withValues(alpha: 0.28),
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: foregroundColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: foregroundColor),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foregroundColor,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean section header with brand vertical indicator bar, optional count chip,
/// and optional trailing action widget.
class SakaSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? accentColor;
  final String? badgeText;
  final Widget? trailing;

  const SakaSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.accentColor,
    this.badgeText,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final barColor = accentColor ?? cs.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: barColor),
          ),
          const SizedBox(width: 10),
        ] else ...[
          Container(
            width: 4,
            height: subtitle != null ? 28 : 18,
            decoration: BoxDecoration(
              color: barColor,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: -0.2,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  if (badgeText != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: sem.surfaceVariant,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: cs.outline),
                      ),
                      child: Text(
                        badgeText!,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sem.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: sem.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 10),
          trailing!,
        ],
      ],
    );
  }
}

/// Consistent empty state card with concentric icon halo and clear typography.
class SakaEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;

  const SakaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sem = context.semantic;

    return SakaSurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: sem.surfaceVariant,
              shape: BoxShape.circle,
              border: Border.all(color: cs.outline),
            ),
            child: Icon(
              icon,
              size: 40,
              color: sem.textSecondary.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: cs.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 15,
              letterSpacing: -0.2,
            ),
          ),
          if (description != null && description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                description!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: sem.textSecondary,
                  fontSize: 12.8,
                  height: 1.45,
                ),
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
      ),
    );
  }
}

/// Centered loading panel with SAKA-REP styling.
class SakaLoadingState extends StatelessWidget {
  final String message;

  const SakaLoadingState({
    super.key,
    this.message = 'Memuat data...',
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sem = context.semantic;

    return Center(
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: sem.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Centers content on wide desktop screens while letting mobile use full width.
class SakaCenteredContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const SakaCenteredContent({
    super.key,
    required this.child,
    this.maxWidth = 1240,
  });

  @override
  Widget build(BuildContext context) {
    if (!ResponsiveBreakpoints.isDesktop(context)) {
      return child;
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Content-area page header for Desktop Web screens rendered inside the global
/// shell, integrating cleanly on [SakaWorkspaceBackdrop] without stacking a
/// second opaque full-width white AppBar.
class SakaWebPageHeader extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final List<Widget>? actions;
  final EdgeInsetsGeometry padding;
  final double? maxWidth;
  final bool showDivider;

  const SakaWebPageHeader({
    super.key,
    this.title,
    this.subtitle,
    this.actions,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 6),
    this.maxWidth,
    this.showDivider = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final hasTitle = title != null && title!.trim().isNotEmpty;
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    final hasActions = actions != null && actions!.isNotEmpty;

    if (!hasTitle && !hasSubtitle && !hasActions) {
      return const SizedBox.shrink();
    }

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (hasTitle || hasSubtitle)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasTitle)
                  Text(
                    title!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: cs.onSurface,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.25,
                    ),
                  ),
                if (hasTitle && hasSubtitle) const SizedBox(height: 2),
                if (hasSubtitle)
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: sem.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
              ],
            ),
          )
        else
          const Spacer(),
        if (hasActions) ...[
          if (hasTitle || hasSubtitle) const SizedBox(width: 14),
          IconTheme(
            data: IconThemeData(color: cs.onSurface),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions!,
            ),
          ),
        ],
      ],
    );

    final inner = Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row,
          if (showDivider) ...[
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 1, color: cs.outline),
          ],
        ],
      ),
    );

    if (maxWidth != null) {
      return SakaCenteredContent(maxWidth: maxWidth!, child: inner);
    }
    return inner;
  }
}
