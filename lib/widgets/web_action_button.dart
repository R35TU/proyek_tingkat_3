import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Visual hierarchy variants for Web/Desktop action buttons in SAKA-REP.
enum WebButtonVariant {
  /// High-emphasis filled primary CTA (e.g., Buka Laporan, Simpan, Buat Laporan).
  primary,

  /// Subdued surface-tinted secondary action (e.g., Edit, Tanda Tangan, Batal).
  secondary,

  /// Soft primary-tinted outlined selector/switch action (e.g., Ganti Kontrak).
  accentOutlined,

  /// Outlined destructive action (e.g., Hapus).
  dangerOutlined,

  /// High-emphasis filled destructive confirmation action.
  danger,

  /// Quiet inline/toolbar text action with generous hit target.
  subtleText,
}

/// Standardized Web/Desktop sizing presets for buttons.
enum WebButtonSize {
  /// Main action buttons inside cards (minHeight 42, generous horizontal padding).
  card,

  /// Header/modal/filter toolbar buttons (minHeight 38).
  toolbar,

  /// Tighter inline/utility controls inside sub-panels or canvas headers (minHeight 34).
  compact,

  /// Dialog confirmation & cancel buttons (minHeight 40, minWidth 88).
  dialog,

  /// Full-width or primary bottom form submission buttons (minHeight 48).
  formSubmit,
}

class _WebButtonMetrics {
  final double minHeight;
  final double minWidth;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final double iconSize;
  final double iconGap;
  final double borderRadius;

  const _WebButtonMetrics({
    required this.minHeight,
    this.minWidth = 0,
    required this.padding,
    required this.fontSize,
    required this.iconSize,
    required this.iconGap,
    required this.borderRadius,
  });

  static _WebButtonMetrics of(WebButtonSize size) {
    switch (size) {
      case WebButtonSize.card:
        return const _WebButtonMetrics(
          minHeight: 42,
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          fontSize: 13.5,
          iconSize: 17,
          iconGap: 8,
          borderRadius: 11,
        );
      case WebButtonSize.toolbar:
        return const _WebButtonMetrics(
          minHeight: 38,
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          fontSize: 13,
          iconSize: 16,
          iconGap: 7,
          borderRadius: 10,
        );
      case WebButtonSize.compact:
        return const _WebButtonMetrics(
          minHeight: 34,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          fontSize: 12.5,
          iconSize: 15,
          iconGap: 6,
          borderRadius: 9,
        );
      case WebButtonSize.dialog:
        return const _WebButtonMetrics(
          minHeight: 40,
          minWidth: 88,
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          fontSize: 13.5,
          iconSize: 17,
          iconGap: 8,
          borderRadius: 10,
        );
      case WebButtonSize.formSubmit:
        return const _WebButtonMetrics(
          minHeight: 48,
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          fontSize: 14,
          iconSize: 18,
          iconGap: 8,
          borderRadius: 12,
        );
    }
  }
}

/// Theme-aware [ButtonStyle] builders shared across Web/Desktop views.
///
/// Always derives colors from [BuildContext.colorScheme] and [BuildContext.semantic]
/// so both Light Mode and Dark Mode keep proper contrast, borders, hover,
/// pressed, and disabled states.
class WebButtonStyles {
  WebButtonStyles._();

  static ButtonStyle resolve(
    BuildContext context, {
    required WebButtonVariant variant,
    WebButtonSize size = WebButtonSize.card,
  }) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;
    final m = _WebButtonMetrics.of(size);

    final baseShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(m.borderRadius),
    );
    final baseTextStyle = TextStyle(
      fontSize: m.fontSize,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      height: 1.2,
    );

    switch (variant) {
      case WebButtonVariant.primary:
        return ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: Size(m.minWidth, m.minHeight),
          padding: m.padding,
          shape: baseShape,
          textStyle: baseTextStyle,
          tapTargetSize: MaterialTapTargetSize.padded,
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.12);
            }
            if (states.contains(WidgetState.pressed)) {
              return Color.alphaBlend(
                (isDark ? Colors.black : Colors.white).withValues(alpha: 0.14),
                cs.primary,
              );
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return Color.alphaBlend(
                Colors.white.withValues(alpha: 0.10),
                cs.primary,
              );
            }
            return cs.primary;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return cs.onPrimary;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return cs.onPrimary;
          }),
          overlayColor: WidgetStatePropertyAll(
            cs.onPrimary.withValues(alpha: 0.10),
          ),
        );

      case WebButtonVariant.secondary:
        final restBg = sem.surfaceVariant;
        final restBorder = cs.outline.withValues(alpha: 0.95);
        return OutlinedButton.styleFrom(
          elevation: 0,
          minimumSize: Size(m.minWidth, m.minHeight),
          padding: m.padding,
          shape: baseShape,
          textStyle: baseTextStyle,
          tapTargetSize: MaterialTapTargetSize.padded,
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.04);
            }
            if (states.contains(WidgetState.pressed)) {
              return Color.alphaBlend(
                cs.primary.withValues(alpha: 0.12),
                restBg,
              );
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return Color.alphaBlend(
                cs.primary.withValues(alpha: 0.07),
                restBg,
              );
            }
            return restBg;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return cs.onSurface;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return cs.onSurface.withValues(alpha: 0.88);
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: cs.outline.withValues(alpha: 0.4));
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return BorderSide(
                color: cs.primary.withValues(alpha: isDark ? 0.55 : 0.45),
              );
            }
            return BorderSide(color: restBorder);
          }),
          overlayColor: WidgetStatePropertyAll(
            cs.primary.withValues(alpha: 0.08),
          ),
        );

      case WebButtonVariant.accentOutlined:
        final baseContainer = isDark
            ? cs.primaryContainer.withValues(alpha: 0.72)
            : cs.primaryContainer.withValues(alpha: 0.55);
        return OutlinedButton.styleFrom(
          elevation: 0,
          minimumSize: Size(m.minWidth, m.minHeight),
          padding: m.padding,
          shape: baseShape,
          textStyle: baseTextStyle,
          tapTargetSize: MaterialTapTargetSize.padded,
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.04);
            }
            if (states.contains(WidgetState.pressed)) {
              return Color.alphaBlend(
                cs.primary.withValues(alpha: 0.16),
                baseContainer,
              );
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return Color.alphaBlend(
                cs.primary.withValues(alpha: 0.10),
                baseContainer,
              );
            }
            return baseContainer;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return cs.primary;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return cs.primary;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: cs.outline.withValues(alpha: 0.4));
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return BorderSide(
                color: cs.primary.withValues(alpha: isDark ? 0.85 : 0.75),
                width: 1.2,
              );
            }
            return BorderSide(
              color: cs.primary.withValues(alpha: isDark ? 0.55 : 0.42),
            );
          }),
          overlayColor: WidgetStatePropertyAll(
            cs.primary.withValues(alpha: 0.10),
          ),
        );

      case WebButtonVariant.dangerOutlined:
        return OutlinedButton.styleFrom(
          elevation: 0,
          minimumSize: Size(m.minWidth, m.minHeight),
          padding: m.padding,
          shape: baseShape,
          textStyle: baseTextStyle,
          tapTargetSize: MaterialTapTargetSize.padded,
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.04);
            }
            if (states.contains(WidgetState.pressed)) {
              return sem.danger.withValues(alpha: 0.16);
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return sem.danger.withValues(alpha: 0.09);
            }
            return sem.dangerContainer.withValues(alpha: isDark ? 0.45 : 0.55);
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return sem.danger;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return sem.danger;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: cs.outline.withValues(alpha: 0.4));
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return BorderSide(color: sem.danger.withValues(alpha: 0.85));
            }
            return BorderSide(color: sem.danger.withValues(alpha: 0.45));
          }),
          overlayColor: WidgetStatePropertyAll(
            sem.danger.withValues(alpha: 0.10),
          ),
        );

      case WebButtonVariant.danger:
        return ElevatedButton.styleFrom(
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: Size(m.minWidth, m.minHeight),
          padding: m.padding,
          shape: baseShape,
          textStyle: baseTextStyle,
          tapTargetSize: MaterialTapTargetSize.padded,
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.12);
            }
            if (states.contains(WidgetState.pressed)) {
              return Color.alphaBlend(
                Colors.black.withValues(alpha: 0.16),
                sem.danger,
              );
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return Color.alphaBlend(
                Colors.white.withValues(alpha: 0.10),
                sem.danger,
              );
            }
            return sem.danger;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return sem.onDanger;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return sem.onDanger;
          }),
          overlayColor: WidgetStatePropertyAll(
            sem.onDanger.withValues(alpha: 0.12),
          ),
        );

      case WebButtonVariant.subtleText:
        return TextButton.styleFrom(
          minimumSize: Size(m.minWidth, m.minHeight),
          padding: m.padding,
          shape: baseShape,
          textStyle: baseTextStyle,
          tapTargetSize: MaterialTapTargetSize.padded,
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return cs.primary.withValues(alpha: 0.12);
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return cs.primary.withValues(alpha: 0.07);
            }
            return Colors.transparent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return cs.primary;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return cs.onSurface.withValues(alpha: 0.38);
            }
            return cs.primary;
          }),
        );
    }
  }

  static ButtonStyle primary(
    BuildContext context, {
    WebButtonSize size = WebButtonSize.card,
  }) =>
      resolve(context, variant: WebButtonVariant.primary, size: size);

  static ButtonStyle secondary(
    BuildContext context, {
    WebButtonSize size = WebButtonSize.card,
  }) =>
      resolve(context, variant: WebButtonVariant.secondary, size: size);

  static ButtonStyle accentOutlined(
    BuildContext context, {
    WebButtonSize size = WebButtonSize.card,
  }) =>
      resolve(context, variant: WebButtonVariant.accentOutlined, size: size);

  static ButtonStyle dangerOutlined(
    BuildContext context, {
    WebButtonSize size = WebButtonSize.card,
  }) =>
      resolve(context, variant: WebButtonVariant.dangerOutlined, size: size);

  static ButtonStyle danger(
    BuildContext context, {
    WebButtonSize size = WebButtonSize.dialog,
  }) =>
      resolve(context, variant: WebButtonVariant.danger, size: size);

  static ButtonStyle subtleText(
    BuildContext context, {
    WebButtonSize size = WebButtonSize.toolbar,
  }) =>
      resolve(context, variant: WebButtonVariant.subtleText, size: size);
}

/// Standardized Web/Desktop action button with consistent typography, height,
/// icon-text spacing, border radius, and theme-aware states.
class WebActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final WebButtonVariant variant;
  final WebButtonSize size;
  final bool expand;
  final String? tooltip;

  const WebActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = WebButtonVariant.primary,
    this.size = WebButtonSize.card,
    this.expand = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final m = _WebButtonMetrics.of(size);
    final style = WebButtonStyles.resolve(
      context,
      variant: variant,
      size: size,
    );

    final Widget content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: m.iconSize),
          SizedBox(width: m.iconGap),
        ],
        if (expand)
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          )
        else
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        if (trailingIcon != null) ...[
          SizedBox(width: m.iconGap),
          Icon(trailingIcon, size: m.iconSize),
        ],
      ],
    );

    Widget button;
    switch (variant) {
      case WebButtonVariant.primary:
      case WebButtonVariant.danger:
        button = ElevatedButton(
          onPressed: onPressed,
          style: style,
          child: content,
        );
        break;
      case WebButtonVariant.secondary:
      case WebButtonVariant.accentOutlined:
      case WebButtonVariant.dangerOutlined:
        button = OutlinedButton(
          onPressed: onPressed,
          style: style,
          child: content,
        );
        break;
      case WebButtonVariant.subtleText:
        button = TextButton(
          onPressed: onPressed,
          style: style,
          child: content,
        );
        break;
    }

    if (expand) {
      button = SizedBox(width: double.infinity, child: button);
    }

    if (tooltip != null && tooltip!.isNotEmpty) {
      button = Tooltip(message: tooltip!, child: button);
    }

    return button;
  }
}

/// Framed square icon button for Desktop card toolbars (e.g. Edit, Delete)
/// providing a comfortable click target matching adjacent card buttons.
class WebIconActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isDanger;
  final WebButtonSize size;

  const WebIconActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isDanger = false,
    this.size = WebButtonSize.card,
  });

  @override
  Widget build(BuildContext context) {
    final m = _WebButtonMetrics.of(size);
    final style = WebButtonStyles.resolve(
      context,
      variant: isDanger
          ? WebButtonVariant.dangerOutlined
          : WebButtonVariant.secondary,
      size: size,
    ).copyWith(
      minimumSize: WidgetStatePropertyAll(Size(m.minHeight, m.minHeight)),
      maximumSize: WidgetStatePropertyAll(Size(m.minHeight, m.minHeight)),
      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
    );

    return Tooltip(
      message: tooltip,
      child: OutlinedButton(
        onPressed: onPressed,
        style: style,
        child: Icon(icon, size: m.iconSize + 1),
      ),
    );
  }
}
