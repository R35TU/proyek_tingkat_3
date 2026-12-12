import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';

/// CleanTextFormField adalah TextFormField khusus yang:
/// 1. Otomatis menyembunyikan hintText saat kolom mendapatkan fokus (diklik / dipencet),
///    sehingga kursor tidak bertumpuk dengan teks petunjuk/placeholder.
/// 2. Menampilkan kembali hintText saat kolom kehilangan fokus (unfocused) dan masih kosong.
/// 3. Menjamin tampilan hintText tidak kontras berlebihan (abu-abu lembut & tidak bold),
///    meskipun style teks input diatur bold/hitam pekat.
class CleanTextFormField extends StatefulWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hintText;
  final TextStyle? hintStyle;
  final TextStyle? style;
  final InputDecoration? decoration;
  final bool readOnly;
  final bool isBold;
  final int maxLines;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final VoidCallback? onTap;
  final Widget? suffixIcon;

  const CleanTextFormField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.hintStyle,
    this.style,
    this.decoration,
    this.readOnly = false,
    this.isBold = false,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.focusNode,
    this.validator,
    this.onTap,
    this.suffixIcon,
  });

  @override
  State<CleanTextFormField> createState() => _CleanTextFormFieldState();
}

class _CleanTextFormFieldState extends State<CleanTextFormField> {
  FocusNode? _internalFocusNode;
  FocusNode get _effectiveFocusNode => widget.focusNode ?? (_internalFocusNode ??= FocusNode());
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _effectiveFocusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant CleanTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode != oldWidget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(_handleFocusChange);
      _effectiveFocusNode.addListener(_handleFocusChange);
    }
  }

  void _handleFocusChange() {
    if (_effectiveFocusNode.hasFocus != _isFocused) {
      if (mounted) {
        setState(() {
          _isFocused = _effectiveFocusNode.hasFocus;
        });
      }
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    // Saat kolom mendapatkan fokus (dipencet), hilangkan hintText agar bersih
    final effectiveHint = _isFocused ? null : widget.hintText;

    final defaultHintStyle = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.normal,
      color: semantic.textSecondary,
    );

    final baseDec = widget.decoration ??
        InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          filled: true,
          fillColor: widget.readOnly
              ? colorScheme.surfaceContainerLowest
              : semantic.surfaceVariant,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: colorScheme.outline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: colorScheme.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
          ),
        );

    final inputWidget = TextFormField(
      controller: widget.controller,
      focusNode: _effectiveFocusNode,
      readOnly: widget.readOnly,
      onTap: widget.onTap,
      maxLines: widget.maxLines,
      keyboardType: widget.keyboardType,
      onChanged: widget.onChanged,
      validator: widget.validator,
      style: widget.style ??
          TextStyle(
            fontSize: 13,
            fontWeight: widget.isBold ? FontWeight.w600 : FontWeight.normal,
            color: widget.readOnly ? semantic.textSecondary : colorScheme.onSurface,
          ),
      decoration: baseDec.copyWith(
        hintText: effectiveHint,
        hintStyle: widget.hintStyle ?? defaultHintStyle,
        suffixIcon: widget.suffixIcon ?? baseDec.suffixIcon,
      ),
    );

    if (widget.label != null && widget.label!.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: widget.onTap,
            child: Text(
              widget.label!,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
                letterSpacing: 0.25,
              ),
            ),
          ),
          const SizedBox(height: 6),
          inputWidget,
        ],
      );
    }

    return inputWidget;
  }
}
