import 'dart:math' as math;

import 'package:flutter/rendering.dart' show Matrix4;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Spesifikasi satu bagian tabel (label + header + baris data) di dalam
/// kolom Buku Harian Standar yang dapat mengalir lintas halaman secara aman.
class PdfTableSectionSpec {
  final String label;
  final String? continuationLabel;
  final Map<int, pw.TableColumnWidth> colWidths;
  final List<String> headers;
  final List<List<String>> rows;
  final double headerFontSize;
  final double cellFontSize;
  final pw.EdgeInsets cellPadding;

  const PdfTableSectionSpec({
    required this.label,
    this.continuationLabel,
    required this.colWidths,
    required this.headers,
    required this.rows,
    this.headerFontSize = 6.0,
    this.cellFontSize = 6.0,
    this.cellPadding =
        const pw.EdgeInsets.symmetric(horizontal: 2.5, vertical: 2),
  });
}

class _PositionedPdfWidget {
  final pw.Widget widget;
  final double topY;

  const _PositionedPdfWidget({
    required this.widget,
    required this.topY,
  });
}

class _SectionColumnContext extends pw.WidgetContext {
  int startSec = 0;
  int startRow = 0;
  int nextSec = 0;
  int nextRow = 0;

  @override
  void apply(_SectionColumnContext other) {
    startSec = other.startSec;
    startRow = other.startRow;
    nextSec = other.nextSec;
    nextRow = other.nextRow;
  }

  @override
  pw.WidgetContext clone() {
    return _SectionColumnContext()..apply(this);
  }
}

class PdfTwoColumnContext extends pw.WidgetContext {
  final _SectionColumnContext _left = _SectionColumnContext();
  final _SectionColumnContext _right = _SectionColumnContext();

  @override
  void apply(PdfTwoColumnContext other) {
    _left.apply(other._left);
    _right.apply(other._right);
  }

  @override
  pw.WidgetContext clone() {
    return PdfTwoColumnContext()..apply(this);
  }
}

class _SpanningSectionColumn extends pw.Widget with pw.SpanningWidget {
  _SpanningSectionColumn({
    required this.sections,
    this.sectionGap = 8.0,
    this.labelGap = 3.0,
  });

  final List<PdfTableSectionSpec> sections;
  final double sectionGap;
  final double labelGap;

  final _SectionColumnContext _ctx = _SectionColumnContext();
  final List<_PositionedPdfWidget> _laidOut = <_PositionedPdfWidget>[];

  @override
  bool get canSpan => true;

  @override
  bool get hasMoreWidgets => _ctx.nextSec < sections.length;

  @override
  pw.WidgetContext saveContext() => _ctx;

  @override
  void restoreContext(_SectionColumnContext context) {
    _ctx.startSec = context.nextSec;
    _ctx.startRow = context.nextRow;
    _ctx.nextSec = context.nextSec;
    _ctx.nextRow = context.nextRow;
  }

  static pw.Table _buildTableSlice(
    PdfTableSectionSpec spec,
    List<List<String>> sliceRows,
  ) {
    return pw.Table(
      columnWidths: spec.colWidths,
      border: pw.TableBorder.all(color: PdfColors.black, width: 0.6),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        pw.TableRow(
          repeat: true,
          decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFE2E8F0)),
          children: spec.headers.map((headerText) {
            return pw.Padding(
              padding: spec.cellPadding,
              child: pw.Text(
                headerText,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: spec.headerFontSize,
                  color: PdfColors.black,
                ),
              ),
            );
          }).toList(),
        ),
        ...sliceRows.map((row) {
          return pw.TableRow(
            children: row.asMap().entries.map((entry) {
              final align =
                  (entry.key == 0) ? pw.TextAlign.center : pw.TextAlign.left;
              return pw.Padding(
                padding: spec.cellPadding,
                child: pw.Text(
                  entry.value,
                  textAlign: align,
                  style: pw.TextStyle(
                    fontSize: spec.cellFontSize,
                    color: PdfColors.black,
                  ),
                ),
              );
            }).toList(),
          );
        }),
      ],
    );
  }

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    _laidOut.clear();
    final double width = constraints.maxWidth;
    final double availH = constraints.maxHeight;
    final bool isUnbounded = !availH.isFinite;

    if (_ctx.startSec >= sections.length) {
      _ctx.nextSec = sections.length;
      _ctx.nextRow = 0;
      box = PdfRect(0, 0, width, 0);
      return;
    }

    int sec = _ctx.startSec;
    int row = _ctx.startRow;
    double usedH = 0.0;
    final widthOnly = pw.BoxConstraints(minWidth: width, maxWidth: width);

    while (sec < sections.length) {
      final spec = sections[sec];
      if (spec.rows.isEmpty) {
        sec++;
        row = 0;
        continue;
      }

      final double topGap = _laidOut.isEmpty ? 0.0 : sectionGap;
      final String labelText = (row > 0)
          ? (spec.continuationLabel ?? '${spec.label} (lanjutan)')
          : spec.label;
      final pw.Widget labelWidget = pw.Text(
        labelText,
        style: pw.TextStyle(
          fontSize: 7.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.black,
        ),
      );
      labelWidget.layout(context, widthOnly, parentUsesSize: true);
      final double labelH = labelWidget.box!.height;
      final List<List<String>> remainingRows = spec.rows.sublist(row);

      if (isUnbounded) {
        final table = _buildTableSlice(spec, remainingRows);
        table.layout(context, widthOnly, parentUsesSize: true);

        final double labelTop = usedH + topGap;
        final double tableTop = labelTop + labelH + labelGap;
        _laidOut.add(_PositionedPdfWidget(widget: labelWidget, topY: labelTop));
        _laidOut.add(_PositionedPdfWidget(widget: table, topY: tableTop));
        usedH = tableTop + table.box!.height;

        sec++;
        row = 0;
        continue;
      }

      final double remainingH = availH - usedH - topGap - labelH - labelGap;
      int dataRowsFit = 0;

      if (remainingH > 0) {
        final probeTable = _buildTableSlice(spec, remainingRows);
        probeTable.layout(
          context,
          pw.BoxConstraints(
            minWidth: width,
            maxWidth: width,
            maxHeight: remainingH,
          ),
          parentUsesSize: true,
        );
        final int fitLines =
            (probeTable.saveContext() as pw.TableContext).lastLine;
        dataRowsFit = fitLines - 1; // baris ke-0 adalah header tabel
      }

      if (dataRowsFit <= 0) {
        // Cegah orphan header: jika masih ada konten sebelumnya atau sisa ruang
        // terbatas (belum halaman kosong penuh), tunda section ke halaman baru.
        if (_laidOut.isNotEmpty || availH < 450) {
          break;
        }
        // Halaman kosong penuh namun satu baris data melebihi sisa tinggi:
        // paksa render minimal 1 baris agar pagination selalu maju.
        final singleTable = _buildTableSlice(spec, [remainingRows.first]);
        singleTable.layout(context, widthOnly, parentUsesSize: true);

        final double labelTop = usedH + topGap;
        final double tableTop = labelTop + labelH + labelGap;
        _laidOut.add(_PositionedPdfWidget(widget: labelWidget, topY: labelTop));
        _laidOut.add(_PositionedPdfWidget(widget: singleTable, topY: tableTop));
        usedH = tableTop + singleTable.box!.height;

        row += 1;
        if (row >= spec.rows.length) {
          sec++;
          row = 0;
        }
        break;
      }

      final int takeCount = math.min(dataRowsFit, remainingRows.length);
      final sliceTable =
          _buildTableSlice(spec, remainingRows.sublist(0, takeCount));
      sliceTable.layout(context, widthOnly, parentUsesSize: true);

      final double labelTop = usedH + topGap;
      final double tableTop = labelTop + labelH + labelGap;
      _laidOut.add(_PositionedPdfWidget(widget: labelWidget, topY: labelTop));
      _laidOut.add(_PositionedPdfWidget(widget: sliceTable, topY: tableTop));
      usedH = tableTop + sliceTable.box!.height;

      row += takeCount;
      if (row >= spec.rows.length) {
        sec++;
        row = 0;
      } else {
        break;
      }
    }

    _ctx.nextSec = sec;
    _ctx.nextRow = row;

    for (final item in _laidOut) {
      final double bottomY = usedH - item.topY - item.widget.box!.height;
      item.widget.box = PdfRect.fromPoints(
        PdfPoint(0, bottomY),
        item.widget.box!.size,
      );
    }

    box = PdfRect(0, 0, width, usedH);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    if (_laidOut.isEmpty) return;

    final mat = Matrix4.translationValues(box!.left, box!.bottom, 0);
    context.canvas
      ..saveContext()
      ..setTransform(mat);
    for (final item in _laidOut) {
      item.widget.paint(context);
    }
    context.canvas.restoreContext();
  }
}

/// Tata letak 2 kolom side-by-side yang mendukung pagination lintas halaman
/// secara penuh (mengatasi keterbatasan `pw.Row` non-spanning dan bug
/// `hasMoreWidgets` pada `pw.Partitions` di package `pdf`).
class PdfSpanningTwoColumns extends pw.Widget with pw.SpanningWidget {
  PdfSpanningTwoColumns({
    required List<PdfTableSectionSpec> leftSections,
    required List<PdfTableSectionSpec> rightSections,
    this.leftFlex = 48,
    this.rightFlex = 52,
    this.columnGap = 8.0,
    double sectionGap = 8.0,
    double labelGap = 3.0,
  })  : _left = _SpanningSectionColumn(
          sections: leftSections,
          sectionGap: sectionGap,
          labelGap: labelGap,
        ),
        _right = _SpanningSectionColumn(
          sections: rightSections,
          sectionGap: sectionGap,
          labelGap: labelGap,
        );

  final _SpanningSectionColumn _left;
  final _SpanningSectionColumn _right;
  final int leftFlex;
  final int rightFlex;
  final double columnGap;

  final PdfTwoColumnContext _ctx = PdfTwoColumnContext();

  @override
  bool get canSpan => true;

  @override
  bool get hasMoreWidgets => _left.hasMoreWidgets || _right.hasMoreWidgets;

  @override
  pw.WidgetContext saveContext() {
    _ctx._left.apply(_left.saveContext() as _SectionColumnContext);
    _ctx._right.apply(_right.saveContext() as _SectionColumnContext);
    return _ctx;
  }

  @override
  void restoreContext(PdfTwoColumnContext context) {
    _left.restoreContext(context._left);
    _right.restoreContext(context._right);
    _ctx._left.apply(_left.saveContext() as _SectionColumnContext);
    _ctx._right.apply(_right.saveContext() as _SectionColumnContext);
  }

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    // Sinkronkan context child dengan _ctx (penting saat MultiPage memanggil
    // applyContext() sebelum relayout & pada fase postProcess).
    (_left.saveContext() as _SectionColumnContext).apply(_ctx._left);
    (_right.saveContext() as _SectionColumnContext).apply(_ctx._right);

    final double totalWidth = constraints.maxWidth;
    final double usableWidth = math.max(0.0, totalWidth - columnGap);
    final int totalFlex = leftFlex + rightFlex;
    final double leftWidth = usableWidth * leftFlex / totalFlex;
    final double rightWidth = usableWidth - leftWidth;

    _left.layout(
      context,
      pw.BoxConstraints(
        minWidth: leftWidth,
        maxWidth: leftWidth,
        maxHeight: constraints.maxHeight,
      ),
      parentUsesSize: true,
    );

    _right.layout(
      context,
      pw.BoxConstraints(
        minWidth: rightWidth,
        maxWidth: rightWidth,
        maxHeight: constraints.maxHeight,
      ),
      parentUsesSize: true,
    );

    _ctx._left.apply(_left.saveContext() as _SectionColumnContext);
    _ctx._right.apply(_right.saveContext() as _SectionColumnContext);

    final double totalHeight = math.max(_left.box!.height, _right.box!.height);

    // Top-align kedua kolom terhadap totalHeight (koordinat PDF: Y=0 di bawah).
    _left.box = PdfRect.fromPoints(
      PdfPoint(0, totalHeight - _left.box!.height),
      _left.box!.size,
    );
    _right.box = PdfRect.fromPoints(
      PdfPoint(leftWidth + columnGap, totalHeight - _right.box!.height),
      _right.box!.size,
    );

    box = PdfRect(0, 0, totalWidth, totalHeight);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    if (box!.height <= 0) return;

    final mat = Matrix4.translationValues(box!.left, box!.bottom, 0);
    context.canvas
      ..saveContext()
      ..setTransform(mat);
    _left.paint(context);
    _right.paint(context);
    context.canvas.restoreContext();
  }
}
