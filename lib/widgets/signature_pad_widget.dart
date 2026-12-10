import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/utils/image_memory_cache.dart';
import 'clean_text_form_field.dart';
import 'responsive_layout.dart';
import 'web_action_button.dart';

/// Widget Kanvas Tanda Tangan Digital interaktif
class SignaturePadWidget extends StatefulWidget {
  final TextEditingController nameController;
  final TextEditingController roleController;
  final TextEditingController? dateController;
  final String? initialSignatureBase64;
  final ValueChanged<String?> onSignatureChanged;
  final String nameLabel;
  final String roleLabel;
  final String dateLabel;

  const SignaturePadWidget({
    super.key,
    required this.nameController,
    required this.roleController,
    this.dateController,
    this.initialSignatureBase64,
    required this.onSignatureChanged,
    this.nameLabel = 'Nama Penandatangan *',
    this.roleLabel = 'Posisi / Jabatan *',
    this.dateLabel = 'Tanggal Tanda Tangan',
  });

  @override
  State<SignaturePadWidget> createState() => SignaturePadWidgetState();
}

class SignaturePadWidgetState extends State<SignaturePadWidget> {
  final List<List<Offset>> _strokes = [];
  String? _currentSignatureBase64;
  bool _isReSigning = false;
  final GlobalKey _canvasKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _currentSignatureBase64 = widget.initialSignatureBase64;
  }

  @override
  void didUpdateWidget(covariant SignaturePadWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSignatureBase64 != oldWidget.initialSignatureBase64) {
      setState(() {
        _currentSignatureBase64 = widget.initialSignatureBase64;
      });
    }
  }

  bool get hasSignature =>
      (_currentSignatureBase64 != null && _currentSignatureBase64!.isNotEmpty) ||
      _strokes.isNotEmpty;

  void clear() {
    setState(() {
      _strokes.clear();
      _currentSignatureBase64 = null;
      _isReSigning = true;
    });
    widget.onSignatureChanged(null);
  }

  void undo() {
    if (_strokes.isNotEmpty) {
      setState(() {
        _strokes.removeLast();
      });
      _exportStrokes();
    }
  }

  Future<void> _exportStrokes() async {
    if (_strokes.isEmpty) {
      _currentSignatureBase64 = null;
      widget.onSignatureChanged(null);
      setState(() {});
      return;
    }

    final RenderBox? box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    final size = box?.size ?? const Size(360, 150);
    final width = size.width > 0 ? size.width : 360.0;
    final height = size.height > 0 ? size.height : 150.0;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width, height));

    final inkColor = mounted
        ? context.semantic.documentInk
        : AppSemanticColors.light.documentInk;
    final painter = _SignaturePainter(strokes: _strokes, inkColor: inkColor);
    painter.paint(canvas, Size(width, height));

    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);

    if (byteData != null) {
      final b64 = 'data:image/png;base64,${base64Encode(byteData.buffer.asUint8List())}';
      _currentSignatureBase64 = b64;
      widget.onSignatureChanged(b64);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final showExisting =
        _currentSignatureBase64 != null &&
        _currentSignatureBase64!.isNotEmpty &&
        !_isReSigning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Data Penandatangan (Nama, Jabatan, & Tanggal)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CleanTextFormField(
                controller: widget.nameController,
                label: widget.nameLabel,
                hintText: 'Contoh: MISWANTO',
                isBold: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CleanTextFormField(
                controller: widget.roleController,
                label: widget.roleLabel,
                hintText: 'Contoh: Inspector',
              ),
            ),
          ],
        ),
        if (widget.dateController != null) ...[
          const SizedBox(height: 10),
          CleanTextFormField(
            controller: widget.dateController!,
            label: widget.dateLabel,
            hintText: 'Contoh: 30 Mei 2026',
          ),
        ],
        const SizedBox(height: 14),

        // 2. Kanvas Tanda Tangan
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Text(
              'Tanda Tangan Digital',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
                letterSpacing: 0.3,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: hasSignature
                    ? semantic.successContainer
                    : semantic.surfaceVariant,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: hasSignature
                      ? semantic.success.withValues(alpha: 0.4)
                      : colorScheme.outline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: hasSignature
                          ? semantic.success
                          : semantic.textSecondary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      hasSignature ? 'Tersedia' : 'Belum TTD',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: hasSignature
                            ? semantic.success
                            : semantic.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (!showExisting && _strokes.isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (ResponsiveBreakpoints.isDesktop(context)) ...[
                    WebActionButton(
                      label: 'Urungkan',
                      icon: Icons.undo,
                      variant: WebButtonVariant.secondary,
                      size: WebButtonSize.compact,
                      onPressed: undo,
                    ),
                    const SizedBox(width: 8),
                    WebActionButton(
                      label: 'Hapus',
                      icon: Icons.refresh,
                      variant: WebButtonVariant.dangerOutlined,
                      size: WebButtonSize.compact,
                      onPressed: clear,
                    ),
                  ] else ...[
                    TextButton.icon(
                      onPressed: undo,
                      icon: Icon(
                        Icons.undo,
                        size: 14,
                        color: semantic.textSecondary,
                      ),
                      label: Text(
                        'Urungkan',
                        style: TextStyle(
                          fontSize: 11,
                          color: semantic.textSecondary,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton.icon(
                      onPressed: clear,
                      icon: Icon(
                        Icons.refresh,
                        size: 14,
                        color: semantic.danger,
                      ),
                      label: Text(
                        'Hapus',
                        style: TextStyle(fontSize: 11, color: semantic.danger),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
        const SizedBox(height: 6),

        // Display existing signature or interactive canvas
        if (showExisting)
          Container(
            width: double.infinity,
            height: 150,
            decoration: BoxDecoration(
              color: semantic.documentPaper,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colorScheme.outline),
            ),
            child: Stack(
              children: [
                Center(
                  child: _buildSignatureImage(context, _currentSignatureBase64!),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: ResponsiveBreakpoints.isDesktop(context)
                      ? WebActionButton(
                          label: 'Tanda Tangan Ulang',
                          icon: Icons.edit_outlined,
                          variant: WebButtonVariant.primary,
                          size: WebButtonSize.compact,
                          onPressed: () {
                            setState(() {
                              _isReSigning = true;
                              _strokes.clear();
                            });
                          },
                        )
                      : ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _isReSigning = true;
                              _strokes.clear();
                            });
                          },
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 13,
                            color: colorScheme.onPrimary,
                          ),
                          label: Text(
                            'Tanda Tangan Ulang',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onPrimary,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          )
        else
          Container(
            key: _canvasKey,
            width: double.infinity,
            height: 150,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: semantic.documentPaper,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _strokes.isNotEmpty
                    ? colorScheme.primary
                    : colorScheme.outline,
                width: _strokes.isNotEmpty ? 1.5 : 1.0,
              ),
            ),
            child: Stack(
              children: [
                // Baseline guide line
                Positioned(
                  bottom: 34,
                  left: 20,
                  right: 20,
                  child: Container(
                    height: 1,
                    color: semantic.documentInk.withValues(alpha: 0.2),
                  ),
                ),
                if (_strokes.isEmpty)
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Text(
                        'Goreskan tanda tangan di sini menggunakan sentuhan / mouse',
                        style: TextStyle(
                          fontSize: 11,
                          color: semantic.documentInk.withValues(alpha: 0.45),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ),

                // Touch / Pan Gesture Detector
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (details) {
                    setState(() {
                      _strokes.add([details.localPosition]);
                    });
                  },
                  onPanUpdate: (details) {
                    setState(() {
                      if (_strokes.isNotEmpty) {
                        _strokes.last.add(details.localPosition);
                      }
                    });
                  },
                  onPanEnd: (_) {
                    _exportStrokes();
                  },
                  child: CustomPaint(
                    painter: _SignaturePainter(
                      strokes: _strokes,
                      inkColor: semantic.documentInk,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSignatureImage(BuildContext context, String b64) {
    final semantic = context.semantic;
    return buildCachedImageWidget(
      b64,
      fit: BoxFit.contain,
      height: 130,
      cacheHeight: 300,
      errorWidget: Center(
        child: Text(
          'Tanda tangan tersimpan',
          style: TextStyle(
            color: semantic.documentInk.withValues(alpha: 0.6),
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final Color inkColor;

  _SignaturePainter({required this.strokes, required this.inkColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = inkColor
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.8
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 1.4, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }

      final path = Path();
      path.moveTo(stroke[0].dx, stroke[0].dy);
      for (int i = 1; i < stroke.length; i++) {
        final p0 = stroke[i - 1];
        final p1 = stroke[i];
        final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
      path.lineTo(stroke.last.dx, stroke.last.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
