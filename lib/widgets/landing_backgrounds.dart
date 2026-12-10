import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Shared background visual layers for [LandingScreen] and [LoginScreen].
///
/// Mirrors the architectural blueprint / topographic contour / aerial-bridge
/// backgrounds from the design references while adapting cleanly to both
/// Light Mode and Dark Mode without offscreen layer allocations.

ui.Shader _buildEllipticalMaskShader({
  required Size size,
  required Color color,
  required Offset centerFraction,
  required Offset radiiFraction,
  required double solidStop,
}) {
  final rx = math.max(1.0, size.width * radiiFraction.dx);
  final ry = math.max(1.0, size.height * radiiFraction.dy);
  final cx = size.width * centerFraction.dx;
  final cy = size.height * centerFraction.dy;
  final matrix = Float64List.fromList([
    rx, 0, 0, 0,
    0, ry, 0, 0,
    0, 0, 1, 0,
    cx, cy, 0, 1,
  ]);
  return ui.Gradient.radial(
    Offset.zero,
    1.0,
    [color, color, color.withValues(alpha: 0)],
    [0.0, solidStop, 1.0],
    TileMode.clamp,
    matrix,
  );
}

Path _buildCombinedPathFromPolygons(List<List<double>> polygons) {
  final path = Path();
  for (final coords in polygons) {
    path.moveTo(coords[0], coords[1]);
    for (int i = 2; i < coords.length; i += 2) {
      path.lineTo(coords[i], coords[i + 1]);
    }
    path.close();
  }
  return path;
}

void _paintCornerReticles(Canvas canvas, Size size, Color crosshairColor) {
  if (size.width < 112 || size.height < 112) return;

  final reticlePaint = Paint()
    ..color = crosshairColor
    ..strokeWidth = 1.5
    ..style = PaintingStyle.stroke;

  const double inset = 28;
  const double halfSize = 14;
  const double circleRadius = 6;
  const double offsetFromEdge = inset + halfSize;

  final centers = [
    const Offset(offsetFromEdge, offsetFromEdge),
    Offset(size.width - offsetFromEdge, offsetFromEdge),
    Offset(offsetFromEdge, size.height - offsetFromEdge),
    Offset(size.width - offsetFromEdge, size.height - offsetFromEdge),
  ];

  for (final center in centers) {
    canvas.drawLine(
      Offset(center.dx, center.dy - halfSize),
      Offset(center.dx, center.dy + halfSize),
      reticlePaint,
    );
    canvas.drawLine(
      Offset(center.dx - halfSize, center.dy),
      Offset(center.dx + halfSize, center.dy),
      reticlePaint,
    );
    canvas.drawCircle(center, circleRadius, reticlePaint);
  }
}

/// Reusable `48x48` engineering grid painter supporting flat, radial-elliptical,
/// or vertical fade masks.
class LandingGridPainter extends CustomPainter {
  final Color lineColor;
  final double gridSize;
  final LandingGridMask mask;
  final Offset radialCenterFraction;
  final Offset radialRadiiFraction;
  final double radialSolidStop;

  const LandingGridPainter({
    required this.lineColor,
    this.gridSize = 48,
    this.mask = LandingGridMask.none,
    this.radialCenterFraction = const Offset(0.5, 0.45),
    this.radialRadiiFraction = const Offset(0.75, 0.85),
    this.radialSolidStop = 0.25,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;

    switch (mask) {
      case LandingGridMask.none:
        break;
      case LandingGridMask.radialEllipse:
        paint.shader = _buildEllipticalMaskShader(
          size: size,
          color: lineColor,
          centerFraction: radialCenterFraction,
          radiiFraction: radialRadiiFraction,
          solidStop: radialSolidStop,
        );
      case LandingGridMask.verticalFadeTop:
        paint.shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          [
            lineColor,
            lineColor,
            lineColor.withValues(alpha: 0),
          ],
          const [0.0, 0.30, 0.90],
        );
    }

    for (double x = 0; x <= size.width; x += gridSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += gridSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant LandingGridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor ||
      oldDelegate.gridSize != gridSize ||
      oldDelegate.mask != mask ||
      oldDelegate.radialCenterFraction != radialCenterFraction ||
      oldDelegate.radialRadiiFraction != radialRadiiFraction ||
      oldDelegate.radialSolidStop != radialSolidStop;
}

/// Masking mode for [LandingGridPainter].
enum LandingGridMask {
  none,
  radialEllipse,
  verticalFadeTop,
}

/// Wraps the `.sys` system roles section with a radial-masked `48px` blueprint
/// grid and four corner surveying crosshairs.
class LandingSystemBackground extends StatelessWidget {
  final Widget child;
  final Color gridColor;
  final Color crosshairColor;

  const LandingSystemBackground({
    super.key,
    required this.child,
    required this.gridColor,
    required this.crosshairColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _SystemSectionPainter(
                      gridColor: gridColor,
                      crosshairColor: crosshairColor,
                    ),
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

class _SystemSectionPainter extends CustomPainter {
  final Color gridColor;
  final Color crosshairColor;

  const _SystemSectionPainter({
    required this.gridColor,
    required this.crosshairColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    LandingGridPainter(
      lineColor: gridColor,
      gridSize: 48,
      mask: LandingGridMask.radialEllipse,
    ).paint(canvas, size);

    _paintCornerReticles(canvas, size, crosshairColor);
  }

  @override
  bool shouldRepaint(covariant _SystemSectionPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor ||
      oldDelegate.crosshairColor != crosshairColor;
}

/// Wraps the `.tlw` road timeline with repeating topographic contour lines
/// matched to the SVG `1200x2600` viewBox (`center top / min(100%, 1400px)`).
class LandingTopographicBackground extends StatelessWidget {
  final Widget child;
  final Color contourColor;

  const LandingTopographicBackground({
    super.key,
    required this.child,
    required this.contourColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _TopographicBackgroundPainter(
                      contourColor: contourColor,
                    ),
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

class _TopographicBackgroundPainter extends CustomPainter {
  static const double _viewWidth = 1200;
  static const double _viewHeight = 2600;
  static final Path _combinedContourPath =
      _buildCombinedPathFromPolygons(_contourPolygons);

  final Color contourColor;

  const _TopographicBackgroundPainter({required this.contourColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final double tileWidth = math.min(size.width, 1400.0);
    final double scale = tileWidth / _viewWidth;
    if (scale <= 0) return;

    final double tileHeight = _viewHeight * scale;
    final double offsetX = (size.width - tileWidth) * 0.5;
    final double strokeInViewBox = (1.4 * scale).clamp(0.9, 1.5) / scale;

    final paint = Paint()
      ..color = contourColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeInViewBox;

    for (double y = 0; y < size.height; y += tileHeight) {
      canvas.save();
      canvas.translate(offsetX, y);
      canvas.scale(scale, scale);
      canvas.clipRect(const Rect.fromLTWH(0, 0, _viewWidth, _viewHeight));
      canvas.drawPath(_combinedContourPath, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _TopographicBackgroundPainter oldDelegate) =>
      oldDelegate.contourColor != contourColor;
}

/// Dark architectural footer surface combining the aerial site photograph,
/// dark slate scrim gradient, top-faded blueprint grid, `"CV.TATA SAKA CONSULTANT"`
/// stroked watermark, and bottom cable-stayed bridge wireframe silhouette.
class LandingFooterBackground extends StatelessWidget {
  final Widget child;
  final Color baseColor;
  final List<Color> scrimColors;
  final Border? topBorder;

  const LandingFooterBackground({
    super.key,
    required this.child,
    required this.baseColor,
    required this.scrimColors,
    this.topBorder,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final bool isDesktop = width >= 800;
    final double horizontalPad = isDesktop ? 24 : 16;
    final double availableWatermarkWidth =
        math.min(math.max(120.0, width - horizontalPad * 2), 1320.0);
    final double watermarkSize =
        (availableWatermarkWidth / 14.0).clamp(22.0, 96.0);

    return Container(
      width: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: baseColor,
        border: topBorder,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Image.asset(
                  'assets/images/landing/udara_kawasan.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  cacheWidth: 1280,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: scrimColors,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: LandingGridPainter(
                      lineColor: Colors.white.withValues(alpha: 0.045),
                      gridSize: 48,
                      mask: LandingGridMask.verticalFadeTop,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: horizontalPad,
            right: horizontalPad,
            top: isDesktop ? 28 : 20,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: Text(
                        'CV.TATA SAKA CONSULTANT',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: watermarkSize,
                          fontWeight: FontWeight.w800,
                          height: 1.0,
                          letterSpacing: -0.04 * watermarkSize,
                          foreground: Paint()
                            ..style = PaintingStyle.stroke
                            ..strokeWidth = isDesktop ? 1.5 : 1.1
                            ..color = Colors.white.withValues(alpha: 0.13),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 150,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: CableStayedBridgePainter(
                      strokeColor: Colors.white.withValues(alpha: 0.16),
                    ),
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

/// Architectural backdrop for [LoginScreen]: radial-masked `48px` grid +
/// `1200x900` topographic contour rings, 4 corner surveying crosshairs, and a
/// bottom cable-stayed bridge wireframe silhouette.
class LoginArchitecturalBackground extends StatelessWidget {
  final Widget child;
  final Color gridColor;
  final Color contourColor;
  final Color crosshairColor;
  final Color bridgeStrokeColor;

  const LoginArchitecturalBackground({
    super.key,
    required this.child,
    required this.gridColor,
    required this.contourColor,
    required this.crosshairColor,
    required this.bridgeStrokeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _LoginArchitecturalPainter(
                    gridColor: gridColor,
                    contourColor: contourColor,
                    crosshairColor: crosshairColor,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 150,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: CableStayedBridgePainter(
                    strokeColor: bridgeStrokeColor,
                    includePierTicks: false,
                  ),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _LoginArchitecturalPainter extends CustomPainter {
  static const double _viewWidth = 1200;
  static const double _viewHeight = 900;
  static final Path _loginContourPath =
      _buildCombinedPathFromPolygons(_loginContourPolygons);

  final Color gridColor;
  final Color contourColor;
  final Color crosshairColor;

  const _LoginArchitecturalPainter({
    required this.gridColor,
    required this.contourColor,
    required this.crosshairColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    const centerFraction = Offset(0.55, 0.45);
    const radiiFraction = Offset(0.85, 0.90);
    const double solidStop = 0.30;

    LandingGridPainter(
      lineColor: gridColor,
      gridSize: 48,
      mask: LandingGridMask.radialEllipse,
      radialCenterFraction: centerFraction,
      radialRadiiFraction: radiiFraction,
      radialSolidStop: solidStop,
    ).paint(canvas, size);

    final double scale = math.max(
      size.width / _viewWidth,
      size.height / _viewHeight,
    );
    if (scale > 0) {
      final double drawW = _viewWidth * scale;
      final double drawH = _viewHeight * scale;
      final double dx = (size.width - drawW) * 0.5;
      final double dy = (size.height - drawH) * 0.5;

      final contourPaint = Paint()
        ..color = contourColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = _buildEllipticalMaskShader(
          size: size,
          color: contourColor,
          centerFraction: centerFraction,
          radiiFraction: radiiFraction,
          solidStop: solidStop,
        );

      final transformedPath = _loginContourPath.transform(
        Float64List.fromList([
          scale, 0, 0, 0,
          0, scale, 0, 0,
          0, 0, 1, 0,
          dx, dy, 0, 1,
        ]),
      );
      canvas.drawPath(transformedPath, contourPaint);
    }

    _paintCornerReticles(canvas, size, crosshairColor);
  }

  @override
  bool shouldRepaint(covariant _LoginArchitecturalPainter oldDelegate) =>
      oldDelegate.gridColor != gridColor ||
      oldDelegate.contourColor != contourColor ||
      oldDelegate.crosshairColor != crosshairColor;
}

class CableStayedBridgePainter extends CustomPainter {
  static const double _viewWidth = 1200;
  static const double _viewHeight = 152;
  static const List<double> _cableOffsets = [
    38, 76, 114, 152, 190, 228, 266, 304,
  ];
  static const List<double> _pierTicksX = [
    40, 160, 280, 520, 640, 760, 880, 1000, 1120,
  ];

  final Color strokeColor;
  final bool includePierTicks;

  const CableStayedBridgePainter({
    required this.strokeColor,
    this.includePierTicks = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final double sx = size.width / _viewWidth;
    final double sy = size.height / _viewHeight;
    Offset pt(double x, double y) => Offset(x * sx, y * sy);

    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    // Horizontal bridge decks & base ground line.
    canvas.drawLine(pt(0, 128), pt(_viewWidth, 128), paint);
    canvas.drawLine(pt(0, 136), pt(_viewWidth, 136), paint);
    canvas.drawLine(pt(0, 150), pt(_viewWidth, 150), paint);

    // Two symmetric bridge pylons and stay cable fans.
    for (final towerX in const [400.0, 800.0]) {
      final towerPath = Path()
        ..moveTo((towerX - 9) * sx, 150 * sy)
        ..lineTo((towerX - 9) * sx, 22 * sy)
        ..lineTo((towerX + 9) * sx, 22 * sy)
        ..lineTo((towerX + 9) * sx, 150 * sy);
      canvas.drawPath(towerPath, paint);
      canvas.drawLine(pt(towerX - 9, 128), pt(towerX + 9, 128), paint);

      final apex = pt(towerX, 26);
      for (final dx in _cableOffsets) {
        canvas.drawLine(apex, pt(towerX - dx, 128), paint);
        canvas.drawLine(apex, pt(towerX + dx, 128), paint);
      }
    }

    // Sub-deck pier ticks.
    if (includePierTicks) {
      for (final x in _pierTicksX) {
        canvas.drawLine(pt(x, 136), pt(x, 150), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CableStayedBridgePainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.includePierTicks != includePierTicks;
}

/// Exact 35 topographic contour rings from the SVG `1200x2600` viewBox,
/// grouped into 5 clusters alternating left and right down the timeline.
const List<List<double>> _contourPolygons = [
  // Cluster 1 (upper left, ~y=260)
  [
    111, 260, 110, 265, 106, 270, 100, 274, 94, 275, 90, 277, 86, 279, 84, 283,
    82, 287, 79, 292, 75, 296, 70, 297, 64, 297, 59, 295, 54, 293, 50, 290, 46,
    287, 42, 283, 40, 279, 39, 273, 40, 268, 42, 263, 43, 260, 43, 256, 41, 251,
    38, 245, 37, 239, 38, 232, 42, 228, 48, 225, 54, 226, 60, 227, 65, 229, 70,
    229, 74, 230, 78, 230, 83, 231, 87, 233, 90, 236, 93, 239, 97, 242, 101,
    245, 105, 249, 109, 254,
  ],
  [
    152, 260, 150, 271, 142, 281, 131, 288, 119, 291, 110, 294, 103, 299, 99,
    306, 95, 315, 89, 325, 80, 332, 70, 335, 59, 334, 49, 331, 39, 326, 30, 320,
    22, 315, 14, 307, 10, 298, 8, 287, 11, 277, 14, 267, 16, 260, 16, 252, 12,
    243, 7, 231, 5, 218, 7, 205, 14, 196, 26, 191, 39, 192, 50, 194, 61, 198,
    69, 199, 78, 200, 87, 200, 96, 202, 104, 206, 111, 212, 117, 218, 124, 224,
    132, 231, 141, 238, 149, 248,
  ],
  [
    194, 260, 191, 277, 179, 292, 162, 302, 144, 307, 130, 312, 120, 318, 114,
    329, 108, 343, 98, 358, 85, 368, 70, 373, 53, 372, 38, 366, 24, 359, 11,
    351, -1, 342, -12, 331, -19, 317, -21, 301, -18, 285, -13, 271, -9, 260,
    -10, 248, -16, 234, -23, 217, -27, 197, -23, 178, -12, 164, 4, 157, 23, 158,
    41, 162, 56, 167, 69, 169, 82, 170, 96, 170, 109, 173, 121, 179, 131, 188,
    141, 198, 151, 207, 163, 217, 177, 228, 188, 242,
  ],
  [
    235, 260, 231, 283, 215, 302, 193, 316, 169, 323, 150, 329, 137, 338, 129,
    352, 121, 371, 108, 390, 90, 405, 70, 411, 48, 409, 28, 402, 9, 392, -8,
    381, -25, 370, -40, 355, -49, 336, -52, 315, -47, 294, -40, 275, -36, 260,
    -37, 244, -44, 226, -54, 203, -59, 176, -55, 151, -40, 132, -17, 123, 8,
    124, 31, 129, 52, 136, 69, 139, 87, 140, 104, 141, 122, 144, 138, 153, 152,
    164, 165, 177, 179, 189, 195, 202, 213, 217, 228, 237,
  ],
  [
    277, 260, 272, 289, 252, 313, 223, 330, 194, 339, 170, 347, 154, 358, 144,
    375, 133, 399, 118, 423, 96, 441, 70, 449, 43, 446, 17, 437, -5, 425, -27,
    412, -49, 397, -67, 379, -79, 356, -82, 329, -77, 303, -68, 279, -62, 260,
    -64, 240, -73, 217, -85, 189, -91, 156, -86, 124, -67, 101, -39, 89, -7, 90,
    22, 97, 47, 105, 69, 109, 91, 110, 113, 111, 135, 116, 155, 126, 173, 140,
    189, 156, 206, 172, 226, 188, 248, 207, 268, 231,
  ],
  [
    318, 260, 312, 294, 288, 324, 254, 344, 219, 355, 190, 364, 171, 377, 159,
    399, 146, 427, 127, 456, 101, 477, 70, 487, 37, 484, 7, 473, -20, 458, -47,
    442, -73, 425, -95, 403, -109, 375, -113, 343, -106, 311, -96, 283, -89,
    260, -91, 236, -102, 209, -116, 174, -124, 135, -117, 97, -95, 69, -61, 55,
    -22, 56, 12, 64, 43, 74, 69, 79, 95, 80, 122, 81, 148, 87, 173, 99, 193,
    117, 212, 136, 233, 154, 257, 174, 284, 196, 307, 225,
  ],
  [
    360, 260, 352, 300, 325, 335, 285, 358, 243, 371, 210, 382, 188, 397, 174,
    422, 159, 455, 137, 489, 106, 514, 70, 525, 32, 521, -2, 508, -35, 491,
    -67, 473, -97, 452, -122, 427, -139, 394, -143, 357, -136, 320, -123, 287,
    -115, 260, -118, 232, -131, 200, -147, 160, -156, 114, -148, 70, -122, 37,
    -83, 21, -38, 22, 3, 32, 38, 43, 69, 49, 100, 50, 131, 51, 161, 58, 190, 72,
    214, 93, 236, 115, 260, 137, 289, 159, 320, 186, 347, 220,
  ],

  // Cluster 2 (mid-upper right, ~y=780)
  [
    1166, 780, 1166, 785, 1164, 790, 1162, 794, 1159, 798, 1156, 802, 1154, 807,
    1151, 813, 1148, 820, 1143, 825, 1136, 827, 1130, 826, 1123, 822, 1119, 816,
    1116, 810, 1113, 805, 1109, 803, 1105, 801, 1099, 799, 1094, 796, 1090, 791,
    1088, 785, 1088, 780, 1088, 774, 1089, 768, 1091, 762, 1093, 756, 1097, 751,
    1102, 748, 1109, 747, 1115, 748, 1121, 750, 1125, 750, 1130, 748, 1135, 745,
    1141, 741, 1148, 739, 1155, 740, 1161, 744, 1164, 750, 1165, 757, 1165, 763,
    1165, 769, 1165, 774,
  ],
  [
    1202, 780, 1202, 790, 1199, 800, 1194, 809, 1188, 817, 1182, 825, 1178, 835,
    1173, 847, 1166, 860, 1156, 870, 1143, 875, 1130, 873, 1117, 864, 1108, 852,
    1102, 840, 1096, 831, 1089, 826, 1080, 823, 1068, 819, 1058, 812, 1050, 803,
    1046, 791, 1046, 780, 1047, 768, 1049, 756, 1052, 744, 1056, 732, 1064, 723,
    1075, 717, 1088, 715, 1101, 717, 1112, 720, 1121, 720, 1130, 717, 1140, 710,
    1152, 702, 1167, 698, 1181, 700, 1192, 708, 1198, 720, 1200, 734, 1200, 747,
    1200, 759, 1201, 769,
  ],
  [
    1238, 780, 1238, 795, 1234, 810, 1226, 824, 1217, 836, 1209, 848, 1202, 863,
    1195, 881, 1184, 900, 1169, 916, 1150, 923, 1130, 920, 1111, 907, 1098, 888,
    1088, 870, 1080, 857, 1069, 849, 1055, 844, 1038, 838, 1022, 829, 1010, 815,
    1004, 797, 1004, 780, 1006, 762, 1009, 744, 1013, 726, 1020, 709, 1031, 695,
    1048, 686, 1068, 683, 1087, 686, 1103, 690, 1117, 691, 1130, 685, 1145, 675,
    1164, 663, 1186, 657, 1207, 660, 1223, 672, 1232, 691, 1235, 712, 1235, 731,
    1235, 748, 1237, 764,
  ],
  [
    1275, 780, 1274, 800, 1269, 820, 1258, 838, 1246, 855, 1235, 871, 1226, 891,
    1216, 914, 1203, 940, 1183, 961, 1157, 971, 1130, 967, 1105, 949, 1087, 924,
    1074, 900, 1063, 883, 1049, 872, 1030, 866, 1007, 858, 986, 845, 970, 826,
    963, 803, 962, 780, 964, 756, 968, 732, 974, 708, 983, 685, 999, 666, 1021,
    654, 1047, 651, 1073, 655, 1095, 661, 1113, 661, 1130, 654, 1150, 640, 1175,
    624, 1204, 616, 1232, 620, 1254, 636, 1266, 661, 1270, 689, 1270, 715, 1270,
    738, 1272, 759,
  ],
  [
    1311, 780, 1310, 805, 1303, 831, 1291, 853, 1276, 873, 1262, 894, 1250, 918,
    1238, 948, 1221, 980, 1196, 1006, 1164, 1019, 1130, 1014, 1099, 992, 1076,
    961, 1060, 931, 1047, 909, 1029, 896, 1005, 887, 977, 878, 950, 861, 931,
    838, 921, 809, 920, 780, 923, 750, 928, 720, 935, 691, 947, 662, 966, 638,
    994, 623, 1026, 619, 1059, 624, 1086, 631, 1108, 632, 1130, 623, 1155, 605,
    1186, 586, 1223, 575, 1258, 580, 1285, 600, 1300, 631, 1306, 666, 1306, 699,
    1306, 728, 1308, 754,
  ],
  [
    1347, 780, 1346, 811, 1338, 841, 1323, 868, 1305, 892, 1288, 917, 1274, 946,
    1260, 982, 1239, 1020, 1209, 1052, 1171, 1067, 1130, 1060, 1093, 1034, 1066,
    997, 1047, 961, 1030, 934, 1009, 919, 980, 909, 946, 897, 914, 878, 891,
    850, 879, 815, 878, 780, 882, 744, 888, 709, 896, 673, 910, 638, 933, 610,
    967, 592, 1006, 587, 1044, 593, 1077, 601, 1104, 602, 1130, 591, 1160, 570,
    1198, 547, 1242, 534, 1284, 540, 1316, 564, 1335, 602, 1341, 644, 1341, 683,
    1341, 717, 1344, 749,
  ],
  [
    1383, 780, 1382, 816, 1373, 851, 1355, 883, 1334, 911, 1314, 940, 1298, 974,
    1281, 1016, 1258, 1060, 1223, 1097, 1178, 1115, 1130, 1107, 1087, 1076,
    1055, 1033, 1033, 991, 1013, 960, 989, 942, 955, 931, 916, 917, 878, 894,
    851, 861, 838, 821, 836, 780, 841, 738, 848, 697, 857, 655, 873, 615, 901,
    581, 940, 560, 985, 555, 1030, 562, 1068, 572, 1100, 573, 1130, 560, 1165,
    535, 1209, 508, 1260, 493, 1309, 500, 1347, 528, 1369, 572, 1376, 621, 1376,
    667, 1376, 707, 1379, 744,
  ],

  // Cluster 3 (middle left, ~y=1380)
  [
    72, 1380, 68, 1384, 64, 1387, 61, 1389, 59, 1392, 59, 1396, 58, 1401, 57,
    1407, 54, 1411, 50, 1414, 45, 1415, 40, 1413, 35, 1411, 31, 1409, 27, 1407,
    23, 1405, 20, 1402, 18, 1398, 16, 1394, 16, 1390, 15, 1387, 14, 1383, 11,
    1380, 8, 1375, 5, 1369, 5, 1364, 8, 1359, 12, 1356, 18, 1355, 24, 1355, 29,
    1356, 32, 1355, 36, 1354, 39, 1352, 44, 1351, 48, 1351, 52, 1352, 56, 1354,
    60, 1356, 64, 1358, 68, 1361, 72, 1365, 74, 1369, 74, 1375,
  ],
  [
    104, 1380, 97, 1388, 88, 1394, 82, 1399, 79, 1405, 78, 1413, 77, 1423, 75,
    1434, 69, 1443, 60, 1449, 50, 1450, 40, 1447, 30, 1443, 22, 1439, 14, 1435,
    7, 1431, 0, 1425, -3, 1417, -6, 1409, -7, 1401, -8, 1394, -11, 1387, -17,
    1380, -23, 1370, -28, 1359, -29, 1348, -23, 1338, -14, 1333, -2, 1331, 8,
    1331, 18, 1332, 25, 1331, 32, 1329, 39, 1325, 48, 1322, 56, 1322, 65, 1324,
    73, 1328, 80, 1332, 88, 1337, 96, 1343, 104, 1350, 109, 1359, 109, 1370,
  ],
  [
    137, 1380, 125, 1392, 113, 1401, 103, 1408, 98, 1417, 97, 1429, 96, 1445,
    92, 1461, 83, 1475, 70, 1483, 55, 1485, 40, 1481, 26, 1475, 13, 1469, 1,
    1463, -9, 1456, -19, 1448, -25, 1436, -29, 1424, -30, 1412, -32, 1401, -37,
    1391, -46, 1380, -55, 1366, -63, 1349, -63, 1332, -55, 1318, -41, 1309,
    -23, 1306, -6, 1307, 7, 1308, 18, 1307, 29, 1303, 39, 1298, 52, 1293, 65,
    1293, 78, 1296, 89, 1302, 101, 1309, 113, 1316, 125, 1325, 136, 1335, 143,
    1349, 144, 1365,
  ],
  [
    169, 1380, 154, 1396, 137, 1408, 124, 1418, 118, 1430, 116, 1446, 115,
    1467, 110, 1489, 98, 1507, 80, 1518, 60, 1520, 40, 1515, 21, 1507, 4, 1499,
    -10, 1491, -25, 1482, -38, 1470, -47, 1455, -52, 1439, -54, 1422, -56, 1408,
    -63, 1394, -74, 1380, -87, 1361, -97, 1339, -98, 1316, -87, 1297, -68, 1286,
    -44, 1282, -22, 1283, -3, 1284, 11, 1283, 25, 1278, 39, 1270, 56, 1265, 73,
    1264, 90, 1268, 106, 1276, 121, 1285, 137, 1295, 153, 1306, 168, 1321, 178,
    1339, 178, 1360,
  ],
  [
    202, 1380, 182, 1400, 161, 1415, 145, 1428, 137, 1442, 135, 1462, 134,
    1488, 127, 1516, 112, 1539, 90, 1552, 65, 1555, 40, 1549, 17, 1539, -3,
    1529, -23, 1519, -42, 1508, -58, 1493, -69, 1474, -75, 1454, -77, 1433,
    -81, 1415, -89, 1398, -103, 1380, -119, 1357, -131, 1329, -132, 1301, -119,
    1277, -95, 1262, -66, 1257, -37, 1259, -14, 1261, 4, 1259, 21, 1252, 39,
    1243, 60, 1236, 82, 1235, 103, 1240, 123, 1250, 142, 1262, 161, 1274, 182,
    1288, 200, 1306, 212, 1329, 213, 1355,
  ],
  [
    234, 1380, 211, 1404, 186, 1422, 166, 1437, 157, 1455, 154, 1479, 153,
    1510, 145, 1543, 127, 1571, 100, 1587, 70, 1590, 40, 1583, 12, 1571, -12,
    1558, -36, 1547, -58, 1533, -78, 1516, -91, 1493, -98, 1468, -101, 1444,
    -105, 1422, -115, 1402, -132, 1380, -151, 1352, -166, 1319, -167, 1285,
    -151, 1256, -122, 1239, -87, 1233, -53, 1234, -25, 1237, -2, 1235, 18, 1227,
    39, 1216, 64, 1207, 90, 1206, 116, 1213, 139, 1224, 162, 1238, 186, 1253,
    210, 1270, 232, 1291, 247, 1319, 248, 1350,
  ],
  [
    267, 1380, 240, 1408, 210, 1430, 188, 1447, 176, 1467, 173, 1496, 172,
    1532, 162, 1570, 141, 1603, 111, 1622, 75, 1625, 40, 1617, 7, 1603, -21,
    1588, -49, 1574, -75, 1559, -97, 1538, -113, 1512, -121, 1483, -124, 1455,
    -129, 1429, -141, 1406, -161, 1380, -183, 1347, -200, 1309, -201, 1269,
    -183, 1236, -149, 1215, -108, 1208, -68, 1210, -35, 1213, -9, 1211, 14,
    1201, 39, 1188, 68, 1179, 99, 1177, 128, 1185, 156, 1198, 182, 1215, 210,
    1232, 238, 1252, 264, 1277, 281, 1309, 282, 1345,
  ],

  // Cluster 4 (mid-lower right, ~y=1900)
  [
    1199, 1900, 1199, 1905, 1198, 1911, 1196, 1916, 1194, 1922, 1191, 1927,
    1187, 1931, 1181, 1933, 1174, 1932, 1169, 1930, 1164, 1928, 1160, 1928,
    1155, 1930, 1150, 1933, 1143, 1935, 1136, 1936, 1130, 1934, 1126, 1929,
    1124, 1923, 1123, 1916, 1124, 1910, 1124, 1905, 1124, 1900, 1125, 1894,
    1126, 1890, 1128, 1885, 1131, 1881, 1135, 1878, 1138, 1874, 1140, 1870,
    1143, 1864, 1147, 1858, 1153, 1854, 1160, 1853, 1166, 1856, 1171, 1861,
    1174, 1867, 1177, 1873, 1179, 1877, 1182, 1880, 1187, 1882, 1192, 1885,
    1196, 1889, 1198, 1894,
  ],
  [
    1239, 1900, 1238, 1911, 1236, 1922, 1233, 1933, 1229, 1944, 1223, 1955,
    1214, 1962, 1202, 1966, 1189, 1965, 1178, 1961, 1168, 1957, 1160, 1956,
    1151, 1960, 1140, 1966, 1127, 1971, 1113, 1972, 1100, 1968, 1092, 1958,
    1088, 1946, 1087, 1932, 1089, 1920, 1089, 1910, 1089, 1900, 1090, 1889,
    1092, 1880, 1097, 1871, 1103, 1863, 1110, 1857, 1116, 1849, 1121, 1840,
    1127, 1829, 1135, 1817, 1146, 1809, 1160, 1807, 1172, 1812, 1182, 1822,
    1189, 1835, 1194, 1847, 1198, 1855, 1205, 1860, 1214, 1865, 1224, 1870,
    1232, 1878, 1237, 1888,
  ],
  [
    1279, 1900, 1277, 1916, 1274, 1933, 1270, 1950, 1264, 1967, 1255, 1982,
    1241, 1994, 1224, 1999, 1204, 1998, 1187, 1992, 1172, 1986, 1160, 1985,
    1147, 1990, 1130, 1999, 1111, 2007, 1089, 2009, 1070, 2002, 1058, 1988,
    1052, 1969, 1051, 1949, 1053, 1931, 1054, 1915, 1054, 1900, 1055, 1884,
    1059, 1870, 1066, 1857, 1075, 1845, 1085, 1835, 1094, 1824, 1102, 1810,
    1111, 1793, 1123, 1776, 1140, 1764, 1160, 1760, 1178, 1768, 1194, 1783,
    1204, 1803, 1211, 1820, 1217, 1833, 1227, 1841, 1241, 1847, 1256, 1856,
    1268, 1868, 1276, 1883,
  ],
  [
    1319, 1900, 1316, 1922, 1312, 1944, 1306, 1967, 1299, 1989, 1287, 2010,
    1269, 2025, 1245, 2032, 1219, 2030, 1196, 2022, 1176, 2015, 1160, 2013,
    1142, 2020, 1121, 2032, 1094, 2043, 1066, 2045, 1041, 2037, 1024, 2017,
    1016, 1992, 1015, 1965, 1018, 1941, 1019, 1920, 1019, 1900, 1020, 1879,
    1025, 1860, 1034, 1842, 1047, 1827, 1061, 1814, 1073, 1799, 1083, 1781,
    1095, 1758, 1111, 1735, 1133, 1719, 1160, 1714, 1185, 1724, 1205, 1745,
    1218, 1770, 1228, 1794, 1237, 1810, 1250, 1821, 1268, 1830, 1288, 1841,
    1305, 1857, 1315, 1877,
  ],
  [
    1358, 1900, 1356, 1928, 1350, 1955, 1343, 1983, 1334, 2011, 1319, 2037,
    1296, 2057, 1266, 2066, 1234, 2063, 1205, 2053, 1180, 2044, 1160, 2042,
    1138, 2050, 1111, 2065, 1078, 2078, 1042, 2082, 1011, 2071, 990, 2047, 980,
    2015, 979, 1982, 982, 1952, 984, 1925, 984, 1900, 986, 1874, 991, 1850,
    1003, 1828, 1019, 1809, 1036, 1793, 1051, 1774, 1064, 1751, 1079, 1723,
    1099, 1694, 1127, 1673, 1160, 1668, 1191, 1680, 1216, 1706, 1233, 1738,
    1245, 1767, 1256, 1788, 1272, 1802, 1295, 1813, 1320, 1826, 1341, 1846,
    1354, 1871,
  ],
  [
    1398, 1900, 1395, 1933, 1388, 1967, 1380, 2000, 1369, 2034, 1351, 2065,
    1323, 2088, 1288, 2099, 1249, 2096, 1214, 2084, 1184, 2072, 1160, 2070,
    1134, 2080, 1101, 2098, 1062, 2114, 1019, 2118, 981, 2105, 956, 2076, 944,
    2038, 943, 1998, 947, 1962, 949, 1930, 949, 1900, 951, 1869, 958, 1840,
    972, 1814, 991, 1791, 1011, 1771, 1029, 1749, 1045, 1721, 1063, 1687, 1087,
    1653, 1120, 1628, 1160, 1621, 1197, 1636, 1228, 1667, 1248, 1706, 1262,
    1741, 1275, 1766, 1295, 1782, 1322, 1795, 1352, 1812, 1377, 1836, 1393,
    1866,
  ],
  [
    1438, 1900, 1434, 1939, 1426, 1978, 1417, 2017, 1403, 2056, 1382, 2093,
    1350, 2120, 1309, 2132, 1264, 2128, 1223, 2115, 1189, 2101, 1160, 2098,
    1129, 2110, 1092, 2131, 1045, 2150, 995, 2155, 952, 2139, 922, 2105, 908,
    2061, 907, 2015, 911, 1972, 914, 1935, 914, 1900, 916, 1864, 924, 1830,
    940, 1799, 963, 1773, 987, 1750, 1007, 1724, 1026, 1692, 1047, 1652, 1075,
    1612, 1114, 1583, 1160, 1575, 1204, 1592, 1239, 1629, 1263, 1674, 1279,
    1714, 1295, 1744, 1318, 1763, 1349, 1778, 1384, 1797, 1414, 1825, 1432,
    1860,
  ],

  // Cluster 5 (lower left, ~y=2400)
  [
    126, 2400, 126, 2405, 124, 2410, 123, 2415, 120, 2419, 118, 2424, 114, 2428,
    109, 2430, 104, 2431, 98, 2429, 93, 2427, 90, 2426, 86, 2426, 81, 2428, 75,
    2430, 69, 2431, 63, 2430, 58, 2427, 56, 2421, 55, 2415, 57, 2409, 58, 2404,
    58, 2400, 59, 2395, 59, 2391, 61, 2386, 63, 2383, 66, 2380, 70, 2377, 72,
    2373, 75, 2369, 79, 2364, 84, 2360, 89, 2358, 95, 2359, 100, 2363, 104,
    2368, 106, 2374, 107, 2379, 109, 2382, 113, 2384, 117, 2387, 122, 2390, 125,
    2394,
  ],
  [
    163, 2400, 162, 2410, 159, 2420, 156, 2430, 151, 2439, 146, 2449, 139, 2456,
    129, 2461, 118, 2462, 107, 2459, 97, 2454, 90, 2452, 82, 2452, 73, 2456, 61,
    2461, 48, 2463, 36, 2461, 27, 2454, 22, 2443, 21, 2431, 24, 2419, 26, 2409,
    27, 2400, 28, 2391, 29, 2382, 32, 2373, 37, 2366, 43, 2360, 50, 2354, 55,
    2347, 61, 2338, 69, 2328, 78, 2320, 89, 2316, 101, 2318, 111, 2326, 118,
    2337, 122, 2349, 125, 2359, 129, 2365, 136, 2369, 145, 2374, 154, 2381, 160,
    2389,
  ],
  [
    200, 2400, 199, 2415, 194, 2430, 189, 2445, 182, 2459, 174, 2473, 163, 2485,
    149, 2492, 132, 2493, 116, 2488, 101, 2482, 90, 2478, 78, 2479, 65, 2484,
    47, 2492, 28, 2495, 9, 2492, -4, 2481, -11, 2465, -12, 2446, -8, 2429, -5,
    2413, -3, 2400, -2, 2386, 0, 2373, 3, 2360, 11, 2349, 20, 2340, 30, 2331,
    38, 2320, 47, 2307, 58, 2292, 72, 2280, 89, 2274, 107, 2277, 122, 2289, 132,
    2306, 138, 2324, 143, 2338, 149, 2348, 160, 2354, 173, 2361, 186, 2371, 196,
    2384,
  ],
  [
    237, 2400, 235, 2420, 229, 2441, 222, 2460, 213, 2479, 203, 2498, 188, 2513,
    168, 2522, 146, 2524, 124, 2518, 105, 2509, 90, 2504, 74, 2505, 56, 2513,
    33, 2522, 7, 2527, -17, 2523, -35, 2509, -45, 2486, -46, 2462, -41, 2438,
    -37, 2418, -34, 2400, -33, 2382, -31, 2364, -25, 2347, -14, 2332, -2, 2320,
    10, 2308, 21, 2294, 33, 2276, 48, 2257, 67, 2240, 89, 2232, 113, 2236, 133,
    2252, 146, 2275, 154, 2299, 160, 2318, 169, 2330, 183, 2339, 201, 2349, 218,
    2362, 231, 2379,
  ],
  [
    273, 2400, 272, 2426, 264, 2451, 255, 2475, 244, 2499, 231, 2522, 213, 2542,
    188, 2553, 160, 2555, 133, 2547, 109, 2537, 90, 2530, 71, 2531, 48, 2541,
    19, 2553, -12, 2559, -44, 2554, -67, 2536, -79, 2508, -80, 2477, -74, 2448,
    -69, 2422, -66, 2400, -64, 2377, -61, 2355, -53, 2334, -41, 2315, -25, 2300,
    -9, 2285, 4, 2267, 19, 2245, 37, 2221, 61, 2200, 89, 2190, 119, 2195, 144,
    2215, 161, 2244, 171, 2273, 178, 2297, 189, 2313, 206, 2324, 229, 2336, 251,
    2352, 267, 2374,
  ],
  [
    310, 2400, 308, 2431, 299, 2461, 288, 2490, 275, 2519, 259, 2547, 237, 2570,
    208, 2584, 174, 2586, 142, 2577, 113, 2564, 90, 2556, 67, 2558, 40, 2569, 5,
    2584, -33, 2591, -70, 2585, -98, 2563, -112, 2530, -114, 2493, -107, 2458,
    -101, 2427, -97, 2400, -95, 2373, -91, 2346, -82, 2321, -67, 2298, -48,
    2280, -29, 2262, -12, 2241, 5, 2214, 27, 2185, 55, 2160, 89, 2148, 125,
    2154, 155, 2178, 175, 2213, 187, 2248, 196, 2277, 209, 2296, 230, 2309, 257,
    2323, 283, 2343, 302, 2369,
  ],
  [
    347, 2400, 344, 2436, 334, 2471, 321, 2505, 306, 2539, 288, 2571, 262, 2598,
    228, 2615, 189, 2617, 150, 2606, 117, 2592, 90, 2582, 63, 2584, 31, 2598,
    -8, 2615, -53, 2623, -97, 2616, -130, 2590, -146, 2552, -148, 2508, -140,
    2467, -133, 2432, -128, 2400, -126, 2368, -122, 2337, -111, 2308, -93, 2282,
    -71, 2260, -49, 2239, -29, 2214, -8, 2184, 16, 2150, 49, 2120, 89, 2106,
    131, 2113, 165, 2141, 189, 2182, 203, 2223, 214, 2256, 229, 2279, 253, 2294,
    284, 2310, 315, 2333, 338, 2364,
  ],
];

/// Exact 21 topographic contour rings from the login `1200x900` SVG backdrop.
const List<List<double>> _loginContourPolygons = [
  // Top-left cluster (~120, 160)
  [
    157, 160, 153, 164, 149, 168, 146, 172, 145, 176, 144, 181, 142, 185, 139,
    190, 135, 193, 130, 195, 125, 196, 120, 198, 114, 199, 108, 199, 102, 198,
    97, 194, 95, 188, 94, 181, 95, 175, 95, 171, 93, 167, 90, 164, 85, 160, 81,
    154, 80, 148, 81, 142, 84, 137, 89, 133, 95, 131, 100, 129, 105, 127, 109,
    125, 115, 125, 120, 126, 124, 128, 128, 130, 132, 132, 136, 133, 142, 134,
    149, 134, 155, 137, 160, 141, 162, 147, 161, 154,
  ],
  [
    195, 160, 186, 169, 178, 177, 173, 184, 170, 192, 168, 202, 164, 211, 158,
    220, 150, 226, 140, 230, 130, 233, 120, 236, 108, 238, 96, 239, 85, 236,
    75, 228, 70, 217, 69, 203, 70, 191, 70, 182, 67, 175, 60, 168, 51, 160, 43,
    149, 40, 136, 42, 124, 49, 114, 59, 107, 70, 103, 80, 98, 90, 95, 99, 91,
    110, 90, 119, 92, 129, 96, 137, 101, 144, 105, 153, 107, 164, 108, 178, 109,
    191, 114, 201, 122, 205, 134, 202, 148,
  ],
  [
    233, 160, 219, 174, 207, 185, 200, 196, 196, 209, 193, 223, 187, 237, 177,
    250, 165, 259, 150, 265, 135, 269, 120, 274, 102, 278, 84, 279, 67, 274,
    53, 263, 45, 245, 43, 225, 45, 207, 45, 193, 41, 183, 30, 172, 17, 160, 5,
    143, 0, 124, 3, 106, 14, 92, 29, 81, 45, 74, 61, 68, 75, 62, 89, 57, 105,
    55, 119, 58, 133, 64, 145, 72, 157, 78, 170, 81, 187, 82, 207, 84, 227, 91,
    242, 104, 248, 122, 244, 142,
  ],
  [
    270, 160, 252, 179, 236, 194, 226, 208, 221, 225, 217, 244, 209, 263, 197,
    280, 180, 292, 161, 300, 141, 306, 120, 312, 97, 317, 73, 319, 50, 313, 31,
    297, 21, 274, 18, 247, 20, 223, 20, 205, 14, 190, 0, 177, -17, 160, -32,
    138, -39, 113, -35, 89, -20, 69, 0, 55, 21, 46, 41, 37, 60, 30, 79, 23,
    100, 21, 119, 24, 138, 32, 154, 42, 169, 51, 187, 55, 209, 56, 236, 59,
    262, 68, 282, 85, 291, 109, 285, 136,
  ],
  [
    308, 160, 285, 183, 265, 202, 253, 220, 247, 241, 241, 265, 232, 289, 216,
    310, 195, 325, 171, 335, 146, 342, 120, 350, 91, 357, 61, 358, 32, 351, 9,
    331, -3, 302, -6, 269, -4, 239, -3, 216, -11, 198, -28, 181, -51, 160,
    -71, 132, -79, 101, -73, 71, -55, 47, -30, 29, -3, 17, 21, 7, 45, -2, 69,
    -10, 95, -13, 119, -9, 142, 0, 162, 13, 182, 23, 204, 28, 232, 30, 265, 34,
    298, 45, 323, 67, 333, 97, 327, 130,
  ],
  [
    346, 160, 318, 188, 294, 211, 280, 233, 272, 258, 266, 286, 254, 315, 235,
    340, 210, 358, 181, 370, 151, 379, 120, 388, 85, 396, 49, 398, 15, 389,
    -12, 366, -28, 331, -32, 291, -29, 255, -28, 227, -37, 206, -58, 185, -85,
    160, -109, 127, -119, 89, -112, 53, -90, 24, -60, 3, -28, -10, 2, -23, 31,
    -34, 59, -44, 90, -48, 119, -43, 147, -31, 171, -15, 194, -3, 221, 2, 254,
    4, 294, 8, 334, 22, 364, 48, 376, 84, 368, 124,
  ],
  [
    383, 160, 351, 193, 323, 219, 306, 245, 298, 274, 290, 307, 277, 341, 255,
    370, 225, 391, 191, 405, 156, 415, 120, 426, 80, 435, 38, 438, -2, 427,
    -34, 400, -53, 359, -57, 313, -54, 271, -53, 239, -64, 214, -88, 189, -120,
    160, -147, 121, -159, 77, -151, 36, -125, 1, -90, -22, -52, -39, -17, -53,
    16, -67, 49, -78, 85, -83, 119, -77, 152, -62, 180, -45, 207, -30, 237,
    -23, 276, -21, 323, -16, 369, 0, 404, 29, 419, 72, 410, 118,
  ],

  // Bottom-right cluster (~1000, 720)
  [
    1033, 720, 1032, 724, 1032, 729, 1032, 734, 1032, 741, 1031, 747, 1028,
    753, 1023, 756, 1017, 757, 1010, 755, 1004, 751, 1000, 748, 996, 747, 991,
    747, 986, 748, 980, 749, 974, 748, 969, 746, 966, 741, 964, 736, 962, 730,
    961, 725, 961, 720, 961, 714, 963, 709, 967, 704, 972, 702, 977, 700, 981,
    698, 984, 696, 987, 691, 990, 686, 994, 680, 1000, 676, 1006, 675, 1012,
    678, 1016, 683, 1019, 689, 1022, 694, 1024, 698, 1027, 702, 1029, 706,
    1032, 710, 1033, 715,
  ],
  [
    1066, 720, 1065, 729, 1064, 739, 1065, 749, 1065, 762, 1063, 774, 1057,
    786, 1047, 793, 1034, 794, 1020, 790, 1009, 783, 1000, 777, 992, 774, 983,
    775, 973, 777, 961, 779, 949, 777, 939, 772, 932, 763, 928, 752, 925, 741,
    923, 730, 922, 720, 922, 708, 926, 698, 934, 689, 944, 684, 954, 680, 963,
    677, 969, 672, 974, 663, 980, 652, 988, 641, 1000, 633, 1012, 631, 1024,
    637, 1033, 646, 1039, 658, 1044, 669, 1048, 677, 1054, 685, 1059, 692,
    1064, 701, 1066, 710,
  ],
  [
    1099, 720, 1098, 734, 1097, 748, 1097, 764, 1098, 783, 1095, 802, 1086,
    819, 1070, 830, 1051, 832, 1031, 825, 1013, 815, 1000, 806, 988, 801, 975,
    802, 960, 806, 942, 809, 924, 806, 909, 798, 899, 784, 892, 768, 888, 752,
    885, 736, 883, 720, 884, 703, 890, 687, 901, 674, 916, 666, 931, 660, 944,
    656, 954, 648, 961, 635, 970, 618, 982, 601, 1000, 590, 1019, 587, 1036,
    595, 1050, 610, 1059, 627, 1066, 643, 1073, 656, 1081, 667, 1089, 679,
    1096, 691, 1099, 705,
  ],
  [
    1132, 720, 1130, 738, 1129, 758, 1130, 779, 1130, 804, 1126, 829, 1114,
    852, 1094, 866, 1068, 869, 1041, 861, 1018, 847, 1000, 834, 984, 828, 967,
    830, 947, 835, 923, 839, 899, 835, 879, 824, 865, 806, 857, 785, 851, 763,
    847, 741, 844, 720, 845, 697, 853, 676, 868, 659, 888, 648, 909, 641, 926,
    634, 938, 624, 948, 607, 960, 584, 977, 562, 1000, 546, 1025, 543, 1048,
    554, 1066, 573, 1079, 596, 1088, 618, 1097, 635, 1108, 650, 1119, 665,
    1128, 682, 1132, 700,
  ],
  [
    1166, 720, 1163, 743, 1162, 767, 1162, 794, 1163, 825, 1158, 857, 1143,
    885, 1118, 903, 1085, 906, 1051, 896, 1022, 879, 1000, 863, 980, 856, 959,
    857, 933, 864, 904, 868, 874, 864, 849, 850, 832, 827, 821, 801, 814, 774,
    809, 747, 806, 720, 807, 692, 816, 666, 835, 644, 860, 630, 886, 621, 907,
    613, 923, 600, 935, 579, 950, 551, 971, 522, 1000, 503, 1031, 499, 1060,
    512, 1083, 537, 1098, 565, 1110, 592, 1121, 614, 1135, 633, 1149, 651,
    1160, 672, 1165, 696,
  ],
  [
    1199, 720, 1196, 748, 1194, 777, 1195, 809, 1196, 846, 1190, 884, 1172,
    918, 1141, 940, 1102, 944, 1062, 931, 1027, 910, 1000, 892, 976, 883, 951,
    885, 920, 893, 885, 898, 849, 893, 819, 876, 798, 849, 785, 817, 777, 785,
    771, 752, 767, 720, 768, 686, 780, 655, 802, 629, 832, 612, 863, 601, 889,
    592, 908, 577, 922, 551, 940, 517, 965, 483, 1000, 460, 1038, 455, 1073,
    471, 1100, 500, 1118, 535, 1132, 567, 1146, 593, 1162, 615, 1178, 638,
    1192, 663, 1199, 691,
  ],
  [
    1232, 720, 1229, 752, 1227, 786, 1228, 824, 1228, 867, 1221, 912, 1201,
    952, 1165, 977, 1119, 981, 1072, 967, 1032, 942, 1000, 920, 972, 910, 943,
    913, 907, 922, 866, 928, 824, 922, 789, 902, 765, 870, 750, 834, 740, 796,
    733, 758, 728, 720, 730, 681, 743, 644, 769, 614, 804, 594, 840, 582, 871,
    571, 892, 553, 910, 523, 930, 483, 960, 443, 1000, 416, 1044, 411, 1085,
    429, 1116, 464, 1138, 504, 1154, 541, 1170, 572, 1189, 598, 1208, 624,
    1224, 654, 1232, 686,
  ],

  // Top-right cluster (~900, 120)
  [
    935, 120, 930, 124, 927, 128, 926, 131, 925, 136, 925, 141, 923, 146, 920,
    151, 915, 154, 910, 156, 905, 157, 900, 158, 894, 159, 888, 159, 883, 157,
    878, 152, 876, 146, 876, 140, 876, 135, 875, 131, 872, 128, 868, 124, 863,
    120, 859, 114, 858, 107, 860, 102, 865, 97, 870, 94, 876, 92, 881, 90, 885,
    88, 890, 87, 895, 86, 900, 86, 904, 88, 908, 90, 912, 91, 917, 92, 923, 92,
    930, 93, 936, 96, 940, 101, 941, 107, 939, 114,
  ],
  [
    970, 120, 961, 128, 955, 136, 952, 143, 951, 153, 950, 163, 946, 173, 940,
    182, 931, 188, 921, 192, 910, 195, 900, 197, 888, 199, 876, 198, 866, 194,
    857, 185, 853, 173, 852, 161, 852, 150, 850, 142, 845, 136, 836, 129, 826,
    120, 819, 108, 817, 95, 821, 84, 830, 75, 841, 69, 852, 65, 862, 61, 871,
    57, 880, 54, 890, 52, 900, 53, 909, 56, 917, 60, 925, 63, 935, 64, 947, 64,
    961, 67, 973, 72, 981, 82, 983, 95, 979, 108,
  ],
  [
    1006, 120, 992, 133, 983, 144, 978, 155, 977, 169, 975, 185, 970, 200, 960,
    213, 946, 222, 931, 228, 916, 232, 900, 236, 882, 238, 865, 237, 849, 231,
    836, 218, 830, 200, 828, 182, 828, 166, 825, 153, 817, 144, 804, 133, 790,
    120, 778, 102, 775, 83, 782, 66, 795, 52, 812, 43, 828, 37, 843, 32, 857,
    26, 871, 21, 885, 18, 900, 20, 913, 24, 926, 30, 938, 34, 953, 36, 971, 37,
    991, 40, 1010, 49, 1022, 64, 1025, 83, 1018, 102,
  ],
  [
    1041, 120, 1023, 137, 1010, 152, 1004, 167, 1002, 186, 1000, 207, 993, 227,
    980, 245, 962, 257, 942, 264, 921, 270, 900, 274, 877, 278, 853, 277, 832,
    268, 815, 251, 806, 227, 804, 202, 804, 181, 801, 165, 790, 152, 773, 138,
    753, 120, 738, 96, 734, 71, 742, 48, 760, 30, 782, 18, 804, 10, 824, 2,
    843, -4, 861, -11, 880, -14, 900, -13, 918, -6, 935, 0, 951, 6, 971, 8,
    995, 9, 1022, 14, 1046, 25, 1063, 45, 1066, 70, 1058, 97,
  ],
  [
    1076, 120, 1054, 142, 1038, 160, 1030, 179, 1028, 202, 1025, 228, 1016,
    254, 1000, 276, 978, 291, 953, 300, 926, 307, 900, 313, 871, 317, 842, 316,
    815, 305, 794, 283, 783, 254, 780, 223, 780, 196, 776, 176, 763, 160, 741,
    142, 716, 120, 698, 90, 693, 59, 703, 30, 725, 7, 753, -6, 781, -17, 805,
    -26, 828, -35, 851, -44, 875, -48, 900, -46, 922, -38, 943, -29, 964, -21,
    989, -19, 1019, -17, 1052, -12, 1083, 2, 1103, 26, 1108, 58, 1097, 91,
  ],
  [
    1112, 120, 1085, 146, 1066, 168, 1057, 191, 1054, 219, 1050, 250, 1040,
    281, 1020, 307, 993, 325, 963, 337, 932, 345, 900, 352, 865, 357, 830, 355,
    798, 342, 773, 316, 760, 281, 756, 244, 756, 212, 751, 187, 735, 168, 709,
    147, 680, 120, 657, 85, 651, 47, 664, 12, 690, -14, 724, -32, 757, -44,
    787, -55, 814, -67, 842, -77, 870, -82, 900, -79, 927, -70, 952, -58, 977,
    -50, 1007, -46, 1043, -45, 1083, -38, 1120, -21, 1144, 8, 1150, 46, 1137,
    85,
  ],
  [
    1147, 120, 1116, 151, 1093, 176, 1083, 203, 1079, 235, 1075, 272, 1063,
    308, 1040, 338, 1009, 360, 974, 373, 937, 382, 900, 391, 860, 396, 819,
    394, 781, 379, 752, 349, 736, 308, 732, 264, 732, 227, 727, 198, 708, 176,
    677, 151, 643, 120, 617, 79, 610, 34, 624, -5, 655, -36, 694, -57, 733,
    -72, 768, -84, 800, -98, 832, -110, 866, -116, 900, -112, 931, -101, 961,
    -88, 990, -78, 1025, -74, 1066, -72, 1113, -65, 1156, -45, 1185, -10, 1192,
    34, 1176, 80,
  ],
];
