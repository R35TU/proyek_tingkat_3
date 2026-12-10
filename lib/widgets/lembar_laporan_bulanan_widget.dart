import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/models/monthly_report_model.dart';
import 'package:tata_saka_app/utils/image_memory_cache.dart';
import 'package:tata_saka_app/widgets/horizontal_drag_scroll_area.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

class LembarLaporanBulananWidget extends StatefulWidget {
  final MonthlyReportModel report;
  final VoidCallback? onDownloadPdf;

  const LembarLaporanBulananWidget({
    super.key,
    required this.report,
    this.onDownloadPdf,
  });

  @override
  State<LembarLaporanBulananWidget> createState() => _LembarLaporanBulananWidgetState();
}

class _LembarLaporanBulananWidgetState extends State<LembarLaporanBulananWidget> {
  late final ScrollController _horizontalScrollController;
  late final ScrollController _verticalScrollController;

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
    _verticalScrollController = ScrollController();
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    _verticalScrollController.dispose();
    super.dispose();
  }

  String _formatNum(double val, {int decimals = 2, bool dashIfZero = false}) {
    if (dashIfZero && val.abs() < 0.0001) return '-';
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: '',
      decimalDigits: decimals,
    );
    return formatter.format(val).trim();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final report = widget.report;
    final isDone = report.status == 'Selesai';

    return Container(
      color: colorScheme.surfaceContainerLowest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Action Bar (Download PDF & Status)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(bottom: BorderSide(color: colorScheme.outline)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDone
                          ? semantic.successContainer
                          : semantic.warningContainer,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: (isDone ? semantic.success : semantic.warning)
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      report.statusDetail,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isDone ? semantic.success : semantic.warning,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: widget.onDownloadPdf ??
                      () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Mengunduh Laporan Bulanan (Bulan ${report.bulanRomawi}).pdf...',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                  style: ResponsiveBreakpoints.isDesktop(context)
                      ? WebButtonStyles.primary(
                          context,
                          size: WebButtonSize.toolbar,
                        )
                      : ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                  icon: const Icon(Icons.picture_as_pdf, size: 16),
                  label: const Text(
                    'PDF',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          // Printable Paper Canvas with Dual-Axis High Contrast Scrolling
          Expanded(
            child: Scrollbar(
              controller: _verticalScrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _verticalScrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    padding: const EdgeInsets.all(24.0),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colorScheme.outline, width: 1.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Document Title
                        Center(
                          child: Column(
                            children: [
                              Text(
                                'LAPORAN BULANAN',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'BULAN ${report.bulanRomawi}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '( PERIODE TANGGAL: ${report.periodeFormatted.toUpperCase()} )',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: semantic.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Project Metadata Header
                        _buildProjectMetadata(context, report),
                        const SizedBox(height: 16),

                        // Main PU Table with Horizontal Scroll
                        HorizontalDragScrollArea(
                          child: SingleChildScrollView(
                            controller: _horizontalScrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            scrollDirection: Axis.horizontal,
                            child: _buildBoQTable(context, report),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Bottom Summary (Rencana, Realisasi, Deviasi)
                        _buildBottomSummary(context, report),
                        const SizedBox(height: 24),

                        // Tanda Tangan Multi-Pihak Digital
                        _buildSignaturesPreview(context, report),
                        const SizedBox(height: 36),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectMetadata(BuildContext context, MonthlyReportModel report) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: semantic.tableStripe,
        border: Border.all(color: colorScheme.outline, width: 0.8),
      ),
      child: Column(
        children: [
          _buildMetaRow(context, 'Pekerjaan', report.namaKegiatan),
          const SizedBox(height: 4),
          _buildMetaRow(context, 'Lokasi', report.lokasi),
          const SizedBox(height: 4),
          _buildMetaRow(context, 'Sumber Dana', report.sumberDana),
          const SizedBox(height: 4),
          _buildMetaRow(context, 'Pelaksana Kontraktor', report.pelaksanaKontraktor),
          const SizedBox(height: 4),
          _buildMetaRow(context, 'No Kontrak', report.noKontrak),
          const SizedBox(height: 4),
          _buildMetaRow(context, 'Pengawas', report.konsultanPengawas),
          const SizedBox(height: 4),
          _buildMetaRow(context, 'No Kontrak Pengawas', report.noKontrakPengawas),
        ],
      ),
    );
  }

  Widget _buildMetaRow(BuildContext context, String label, String value) {
    final colorScheme = context.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 170,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        Text(
          ': ',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBoQTable(BuildContext context, MonthlyReportModel report) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final borderSide = BorderSide(color: colorScheme.outline, width: 0.9);
    final tableBorder = TableBorder(
      left: borderSide,
      right: borderSide,
      top: borderSide,
      bottom: borderSide,
      verticalInside: borderSide,
      horizontalInside: borderSide,
    );

    return Table(
      border: tableBorder,
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: FixedColumnWidth(34),  // NO
        1: FixedColumnWidth(70),  // No. Mata Pembayaran
        2: FixedColumnWidth(230), // Uraian
        3: FixedColumnWidth(55),  // Satuan
        4: FixedColumnWidth(65),  // Volume CCO
        5: FixedColumnWidth(65),  // Nilai Bobot %
        6: FixedColumnWidth(60),  // Bulan Lalu Vol
        7: FixedColumnWidth(58),  // Bulan Lalu Bobot
        8: FixedColumnWidth(60),  // Bulan Ini Vol
        9: FixedColumnWidth(58),  // Bulan Ini Bobot
        10: FixedColumnWidth(60), // S/D Bulan Ini Vol
        11: FixedColumnWidth(58), // S/D Bulan Ini Bobot
        12: FixedColumnWidth(60), // Sisa Vol
        13: FixedColumnWidth(58), // Sisa Bobot
        14: FixedColumnWidth(60), // Ket.
      },
      children: [
        // Header Row 1
        TableRow(
          decoration: BoxDecoration(color: semantic.tableHeader),
          children: [
            _th(context, 'NO.'),
            _th(context, 'No. Mata\nPembayaran'),
            _th(context, 'URAIAN'),
            _th(context, 'Satuan'),
            _th(context, 'Volume\nCCO'),
            _th(context, 'Nilai\nBobot\n%'),
            _th(context, 'BULAN LALU'),
            _th(context, 'BULAN LALU'),
            _th(context, 'BULAN INI'),
            _th(context, 'BULAN INI'),
            _th(context, 'S/D BULAN INI'),
            _th(context, 'S/D BULAN INI'),
            _th(context, 'Sisa Pekerjaan'),
            _th(context, 'Sisa Pekerjaan'),
            _th(context, 'Ket.'),
          ],
        ),

        // Header Row 2 (Sub-headers for Physical Progress)
        TableRow(
          decoration: BoxDecoration(color: semantic.surfaceVariant),
          children: [
            _thSub(context, ''),
            _thSub(context, ''),
            _thSub(context, ''),
            _thSub(context, ''),
            _thSub(context, ''),
            _thSub(context, ''),
            _thSub(context, 'Volume'),
            _thSub(context, 'Bobot\n%'),
            _thSub(context, 'Volume'),
            _thSub(context, 'Bobot\n%'),
            _thSub(context, 'Volume'),
            _thSub(context, 'Bobot\n%'),
            _thSub(context, 'Volume'),
            _thSub(context, 'Bobot\n%'),
            _thSub(context, ''),
          ],
        ),

        // Division & Item Rows
        ...report.divisions.expand((division) {
          final List<TableRow> rows = [];

          // Division Row
          rows.add(
            TableRow(
              decoration: BoxDecoration(color: semantic.tableStripe),
              children: [
                _tdText(context, division.kode, bold: true, align: TextAlign.center),
                _tdText(context, '', bold: true),
                _tdText(context, division.nama, bold: true),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(
                  context,
                  _formatNum(division.subtotalBobotCCO, decimals: 3),
                  align: TextAlign.right,
                  bold: true,
                ),
                _tdText(context, ''),
                _tdText(
                  context,
                  _formatNum(division.subtotalBobotBulanLalu, decimals: 2, dashIfZero: true),
                  align: TextAlign.right,
                  bold: true,
                ),
                _tdText(context, ''),
                _tdText(
                  context,
                  _formatNum(division.subtotalBobotBulanIni, decimals: 2, dashIfZero: true),
                  align: TextAlign.right,
                  bold: true,
                ),
                _tdText(context, ''),
                _tdText(
                  context,
                  _formatNum(division.subtotalBobotSdBulanIni, decimals: 2, dashIfZero: true),
                  align: TextAlign.right,
                  bold: true,
                ),
                _tdText(context, ''),
                _tdText(
                  context,
                  _formatNum(division.subtotalBobotSisa, decimals: 2, dashIfZero: true),
                  align: TextAlign.right,
                  bold: true,
                ),
                _tdText(context, ''),
              ],
            ),
          );

          // Items
          for (final item in division.items) {
            rows.add(
              TableRow(
                children: [
                  _tdText(context, item.no, align: TextAlign.center),
                  _tdText(context, item.noMataPembayaran, align: TextAlign.center),
                  _tdText(context, item.uraian),
                  _tdText(context, item.satuan, align: TextAlign.center),
                  _tdText(context, _formatNum(item.volumeCCO, decimals: 2), align: TextAlign.right),
                  _tdText(context, _formatNum(item.bobotCCO, decimals: 3), align: TextAlign.right),
                  _tdText(
                    context,
                    _formatNum(item.volumeBulanLalu, decimals: 2, dashIfZero: true),
                    align: TextAlign.right,
                  ),
                  _tdText(
                    context,
                    _formatNum(item.bobotBulanLalu, decimals: 2, dashIfZero: true),
                    align: TextAlign.right,
                  ),
                  _tdText(
                    context,
                    _formatNum(item.volumeBulanIni, decimals: 2, dashIfZero: true),
                    align: TextAlign.right,
                  ),
                  _tdText(
                    context,
                    _formatNum(item.bobotBulanIni, decimals: 2, dashIfZero: true),
                    align: TextAlign.right,
                  ),
                  _tdText(
                    context,
                    _formatNum(item.volumeSdBulanIni, decimals: 2, dashIfZero: true),
                    align: TextAlign.right,
                  ),
                  _tdText(
                    context,
                    _formatNum(item.bobotSdBulanIni, decimals: 2, dashIfZero: true),
                    align: TextAlign.right,
                  ),
                  _tdText(
                    context,
                    _formatNum(item.sisaVolume, decimals: 2, dashIfZero: true),
                    align: TextAlign.right,
                  ),
                  _tdText(
                    context,
                    _formatNum(item.sisaBobot, decimals: 2, dashIfZero: true),
                    align: TextAlign.right,
                  ),
                  _tdText(context, item.keterangan, align: TextAlign.center),
                ],
              ),
            );
          }

          return rows;
        }),

        // Summary Total Row
        TableRow(
          decoration: BoxDecoration(color: semantic.tableHeader),
          children: [
            _tdText(context, '', bold: true),
            _tdText(context, '', bold: true),
            _tdText(context, 'Jumlah', bold: true, align: TextAlign.center),
            _tdText(context, ''),
            _tdText(context, ''),
            _tdText(
              context,
              _formatNum(report.totalBobotCCO, decimals: 3),
              align: TextAlign.right,
              bold: true,
            ),
            _tdText(context, ''),
            _tdText(
              context,
              _formatNum(report.totalBobotBulanLalu, decimals: 2, dashIfZero: true),
              align: TextAlign.right,
              bold: true,
            ),
            _tdText(context, ''),
            _tdText(
              context,
              _formatNum(report.totalBobotBulanIni, decimals: 2, dashIfZero: true),
              align: TextAlign.right,
              bold: true,
            ),
            _tdText(context, ''),
            _tdText(
              context,
              _formatNum(report.totalBobotSdBulanIni, decimals: 2, dashIfZero: true),
              align: TextAlign.right,
              bold: true,
            ),
            _tdText(context, ''),
            _tdText(
              context,
              _formatNum(report.totalBobotSisa, decimals: 2, dashIfZero: true),
              align: TextAlign.right,
              bold: true,
            ),
            _tdText(context, ''),
          ],
        ),
      ],
    );
  }

  Widget _th(BuildContext context, String text) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _thSub(BuildContext context, String text) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _tdText(
    BuildContext context,
    String text, {
    TextAlign align = TextAlign.left,
    bool bold = false,
  }) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildBottomSummary(BuildContext context, MonthlyReportModel report) {
    final semantic = context.semantic;
    final deviasi = report.deviasiPersen;
    final isDeviasiPositif = deviasi >= 0;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryLine(
            context,
            'Rencana Pekerjaan',
            '${_formatNum(report.rencanaFisikPersen, decimals: 2)} %',
          ),
          const SizedBox(height: 3),
          _buildSummaryLine(
            context,
            'Realisasi Pekerjaan',
            '${_formatNum(report.realisasiKumulatifPersen, decimals: 2)} %',
            bold: true,
          ),
          const SizedBox(height: 3),
          _buildSummaryLine(
            context,
            'Deviasi',
            '${isDeviasiPositif ? '+' : ''}${_formatNum(deviasi, decimals: 2)} %',
            valueColor: isDeviasiPositif ? semantic.success : semantic.danger,
            bold: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryLine(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
    bool bold = false,
  }) {
    final colorScheme = context.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 160,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: bold ? FontWeight.bold : FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        Text(
          ': ',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 11,
            fontWeight: bold ? FontWeight.bold : FontWeight.w700,
            color: valueColor ?? colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  bool _hasSignerContent(Map<String, dynamic> s) {
    final peran = (s['peran'] ?? s['jabatan'] ?? '').toString().trim();
    final instansi = (s['instansi'] ?? '').toString().trim();
    final nama = (s['nama'] ?? '').toString().trim();
    final tanggal = (s['tanggal'] ?? '').toString().trim();
    final sigStr = s['signature']?.toString().trim() ?? '';
    return peran.isNotEmpty ||
        instansi.isNotEmpty ||
        nama.isNotEmpty ||
        tanggal.isNotEmpty ||
        sigStr.isNotEmpty;
  }

  Widget _buildSignaturesPreview(BuildContext context, MonthlyReportModel report) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final rawSigners = report.ttdList ?? [];
    final List<Map<String, dynamic>> signers = [];
    if (rawSigners.isNotEmpty) {
      signers.addAll(rawSigners.where(_hasSignerContent));
    } else {
      final legacySigners = [
        {
          'peran': (report.ttdKontraktorJabatan ?? '').trim(),
          'instansi': '',
          'nama': (report.ttdKontraktorNama ?? '').trim(),
          'tanggal': (report.ttdKontraktorTanggal ?? '').trim(),
          'signature': report.ttdKontraktorSignature,
        },
        {
          'peran': (report.ttdKonsultanJabatan ?? '').trim(),
          'instansi': '',
          'nama': (report.ttdKonsultanNama ?? '').trim(),
          'tanggal': (report.ttdKonsultanTanggal ?? '').trim(),
          'signature': report.ttdKonsultanSignature,
        },
        {
          'peran': (report.ttdPpkJabatan ?? '').trim(),
          'instansi': '',
          'nama': (report.ttdPpkNama ?? '').trim(),
          'tanggal': (report.ttdPpkTanggal ?? '').trim(),
          'signature': report.ttdPpkSignature,
        },
      ];
      signers.addAll(legacySigners.where(_hasSignerContent));
    }

    if (signers.isEmpty) {
      return const SizedBox(height: 16);
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: signers.length == 1
            ? MainAxisAlignment.center
            : MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: signers.map((s) {
          final peran = (s['peran'] ?? s['jabatan'] ?? '').toString().trim();
          final instansi = (s['instansi'] ?? '').toString().trim();
          final nama = (s['nama'] ?? '').toString().trim();
          final tanggal = (s['tanggal'] ?? '').toString().trim();
          final sigStr = s['signature']?.toString();

          final List<String> headerLines = [];
          if (tanggal.isNotEmpty) headerLines.add(tanggal);
          if (peran.isNotEmpty) headerLines.add(peran);
          if (instansi.isNotEmpty) headerLines.add(instansi);

          Widget? sigWidget;
          if (sigStr != null &&
              sigStr.isNotEmpty &&
              (sigStr.startsWith('data:image') || sigStr.startsWith('http'))) {
            sigWidget = Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: semantic.documentPaper,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: colorScheme.outline, width: 0.6),
              ),
              child: buildCachedImageWidget(
                sigStr,
                height: 36,
                cacheHeight: 108,
                fit: BoxFit.contain,
                errorWidget: const SizedBox(height: 36),
              ),
            );
          }

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (headerLines.isNotEmpty)
                    Text(
                      headerLines.join('\n'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 8.5, color: semantic.textSecondary),
                    ),
                  if (headerLines.isNotEmpty) const SizedBox(height: 4),
                  sigWidget ?? const SizedBox(height: 36),
                  if (sigWidget != null || nama.isNotEmpty)
                    Text(
                      '_______________________',
                      style: TextStyle(fontSize: 8.5, color: semantic.textSecondary),
                    ),
                  if (nama.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      nama,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 8.5,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
