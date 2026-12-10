import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/models/weekly_report_model.dart';
import 'package:tata_saka_app/utils/image_memory_cache.dart';
import 'package:tata_saka_app/widgets/horizontal_drag_scroll_area.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

class LembarLaporanMingguanWidget extends StatelessWidget {
  final WeeklyReportModel report;
  final VoidCallback? onEdit;
  final VoidCallback? onDownloadPdf;

  const LembarLaporanMingguanWidget({
    super.key,
    required this.report,
    this.onEdit,
    this.onDownloadPdf,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return HorizontalDragScrollArea(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Container(
          width: 600,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border.all(color: colorScheme.outline, width: 1.0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (onDownloadPdf != null) ...[
                Align(
                  alignment: Alignment.centerRight,
                  child: ResponsiveBreakpoints.isDesktop(context)
                      ? WebActionButton(
                          label: 'Export PDF Ringkasan',
                          icon: Icons.picture_as_pdf_outlined,
                          variant: WebButtonVariant.accentOutlined,
                          size: WebButtonSize.compact,
                          onPressed: onDownloadPdf,
                        )
                      : TextButton.icon(
                          onPressed: onDownloadPdf,
                          icon: Icon(
                            Icons.picture_as_pdf,
                            size: 14,
                            color: colorScheme.primary,
                          ),
                          label: Text(
                            'Export PDF Ringkasan',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 6),
              ],
              // 1. JUDUL DOKUMEN RESMI
              Center(
                child: Text(
                  'RINGKASAN KEGIATAN MINGGUAN',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: colorScheme.onSurface,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. KOTAK INFORMASI KONTRAK & PROYEK
              _buildInfoTable(context),
              const SizedBox(height: 14),

              // 3. TABEL BOBOT S/D MINGGU INI (TABEL BAWAH)
              _buildWeeklyProgressTable(context),
              const SizedBox(height: 14),

              // 4. TANDA TANGAN MULTI-PIHAK DIGITAL
              _buildSignaturesPreview(context),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }

  // TABLE BAGIAN ATAS (KOP & RINGKASAN PROGRESS MINGGU INI)
  Widget _buildInfoTable(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outline, width: 1.0),
      ),
      child: Column(
        children: [
          // Row: PEKERJAAN
          _buildInfoRow(
            context,
            label: 'PEKERJAAN',
            value: report.pekerjaan.toUpperCase(),
            isBold: true,
          ),
          _buildDivider(context),

          // Row: LOKASI PROYEK
          _buildInfoRow(
            context,
            label: 'LOKASI PROYEK',
            value: report.lokasiProyek.toUpperCase(),
          ),
          _buildDivider(context),

          // Row: KONTRAKTOR PELAKSANA
          _buildInfoRow(
            context,
            label: 'KONTRAKTOR PELAKSANA',
            value: report.kontraktor.toUpperCase(),
          ),
          _buildDivider(context),

          // Row: JANGKA WAKTU KONTRAK
          _buildInfoRowWithSuffix(
            context,
            label: 'JANGKA WAKTU KONTRAK',
            value: '${report.jangkaWaktu}',
            suffix: 'Hari Kalender',
          ),
          _buildDivider(context),

          // Row: NOMOR KONTRAK
          _buildInfoRow(
            context,
            label: 'NOMOR KONTRAK',
            value: report.nomorKontrak,
          ),
          _buildDivider(context),

          // Row: TANGGAL KONTRAK
          _buildInfoRow(
            context,
            label: 'TANGGAL KONTRAK',
            value: report.tanggalKontrak,
          ),
          _buildDivider(context),

          // Row: NILAI KONTRAK
          _buildInfoRow(
            context,
            label: 'NILAI KONTRAK',
            value: report.nilaiKontrak.startsWith('Rp')
                ? report.nilaiKontrak
                : 'Rp ${report.nilaiKontrak}',
          ),
          _buildDivider(context),

          // Row: TANGGAL SPMK
          _buildInfoRow(
            context,
            label: 'TANGGAL SPMK',
            value: report.tanggalSpmk,
          ),
          _buildDivider(context),

          // SECTION LAPORAN MINGGU KE -
          Container(
            color: semantic.tableHeader,
            child: _buildInfoRowTwoCols(
              context,
              label: 'LAPORAN MINGGU KE -',
              col1: '${report.mingguKe}',
              col1Prefix: '',
              col2: '${report.totalMinggu}',
              col2Prefix: 'dari',
              isBoldVal: true,
            ),
          ),
          _buildDivider(context),

          // PERIODE
          Container(
            color: colorScheme.surface,
            child: _buildInfoRowTwoCols(
              context,
              label: 'PERIODE',
              col1: report.periodeAwal,
              col1Prefix: '',
              col2: report.periodeAkhir,
              col2Prefix: 's/d',
              isBoldVal: false,
            ),
          ),
          _buildDivider(context),

          // RENCANA FISIK S/D MINGGU INI
          _buildProgressSummaryRow(
            context,
            label: 'RENCANA FISIK S/D MINGGU INI',
            percentStr: '${WeeklyReportModel.formatPercent(report.rencanaPersen, decimalDigits: 2, appendUnit: false)} %',
            nominalStr: WeeklyReportModel.formatRupiah(report.rencanaNominal, withRp: false),
            bgColor: colorScheme.surface,
          ),
          _buildDivider(context),

          // REALISASI FISIK S/D MINGGU INI
          _buildProgressSummaryRow(
            context,
            label: 'REALISASI FISIK S/D MINGGU INI',
            percentStr: '${WeeklyReportModel.formatPercent(report.realisasiPersen, decimalDigits: 2, appendUnit: false)} %',
            nominalStr: WeeklyReportModel.formatRupiah(report.realisasiNominal, withRp: false),
            bgColor: colorScheme.surface,
          ),
          _buildDivider(context),

          // DEVIASI (+/-) - HIGHLIGHT WARNING CONTAINER ADAPTIF
          _buildProgressSummaryRow(
            context,
            label: 'DEVIASI (+/-)',
            percentStr: '${WeeklyReportModel.formatPercent(report.deviasiPersen, decimalDigits: 2, showSign: false, appendUnit: false)} %',
            nominalStr: WeeklyReportModel.formatRupiah(report.deviasiNominal, withRp: false),
            bgColor: semantic.warningContainer,
            isBold: true,
          ),
          _buildDivider(context),

          // WAKTU TERPAKAI
          _buildInfoRowWithSuffix(
            context,
            label: 'WAKTU TERPAKAI',
            value: '${report.waktuTerpakai}',
            suffix: 'Hari Kalender',
          ),
          _buildDivider(context),

          // SISA WAKTU
          _buildInfoRowWithSuffix(
            context,
            label: 'SISA WAKTU',
            value: '${report.sisaWaktu}',
            suffix: 'Hari Kalender',
          ),
          _buildDivider(context),

          // AKHIR MASA KONTRAK
          _buildInfoRow(
            context,
            label: 'AKHIR MASA KONTRAK',
            value: report.akhirMasaKontrak,
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Container(
      height: 1.0,
      color: context.colorScheme.outline,
    );
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required String label,
    required String value,
    bool isBold = false,
  }) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 175,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            ': ',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRowWithSuffix(
    BuildContext context, {
    required String label,
    required String value,
    required String suffix,
  }) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      child: Row(
        children: [
          SizedBox(
            width: 175,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            ': ',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          SizedBox(
            width: 60,
            child: Center(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 30),
          Text(
            suffix,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRowTwoCols(
    BuildContext context, {
    required String label,
    required String col1,
    required String col1Prefix,
    required String col2,
    required String col2Prefix,
    bool isBoldVal = false,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      child: Row(
        children: [
          SizedBox(
            width: 175,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            ': ',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          if (col1Prefix.isNotEmpty) ...[
            Text(col1Prefix, style: TextStyle(fontSize: 10, color: colorScheme.onSurface)),
            const SizedBox(width: 4),
          ],
          SizedBox(
            width: 100,
            child: Center(
              child: Text(
                col1,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isBoldVal ? FontWeight.bold : FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 40,
            child: Center(
              child: Text(
                col2Prefix,
                style: TextStyle(
                  fontSize: 10,
                  color: semantic.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              col2,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isBoldVal ? FontWeight.bold : FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSummaryRow(
    BuildContext context, {
    required String label,
    required String percentStr,
    required String nominalStr,
    required Color bgColor,
    bool isBold = false,
  }) {
    final colorScheme = context.colorScheme;
    return Container(
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      child: Row(
        children: [
          SizedBox(
            width: 175,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            ': ',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          SizedBox(
            width: 110,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                percentStr,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 40),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Text(
                  nominalStr,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TABEL BAWAH: BOBOT S/D MINGGU INI
  Widget _buildWeeklyProgressTable(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outline, width: 1.0),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Table(
                border: TableBorder(
                  horizontalInside: BorderSide(color: colorScheme.outline, width: 0.8),
                  verticalInside: BorderSide(color: colorScheme.outline, width: 0.8),
                ),
                columnWidths: const {
                  0: FixedColumnWidth(68),  // STATUS KONTRAK/ADDENDUM
                  1: FixedColumnWidth(52),  // MINGGU KE-
                  2: FixedColumnWidth(160), // PERIODE
                  3: FixedColumnWidth(68),  // RENCANA (%)
                  4: FixedColumnWidth(68),  // REALISASI (%)
                  5: FixedColumnWidth(68),  // DEVIASI (%)
                },
                children: [
                  // HEADER BARIS 1: MERGED COLUMNS
                  TableRow(
                    decoration: BoxDecoration(color: semantic.tableHeader),
                    children: [
                      _buildHeaderCell(context, 'STATUS\nKONTRAK/\nADDENDUM', height: 42),
                      _buildHeaderCell(context, 'MINGGU\nKE -', height: 42),
                      _buildHeaderCell(context, 'PERIODE', height: 42),
                      // Span 3 columns logically for BOBOT
                      _buildHeaderCell(context, 'BOBOT S/D MINGGU INI\nRENCANA\n(%)', height: 42),
                      _buildHeaderCell(context, 'BOBOT S/D MINGGU INI\nREALISASI\n(%)', height: 42),
                      _buildHeaderCell(context, 'BOBOT S/D MINGGU INI\nDEVIASI\n(%)', height: 42),
                    ],
                  ),

                  // DATA ROWS DARI tabelMingguan
                  ...report.tabelMingguan.map((row) {
                    final bool isCurrentWeek = row.mingguKe == report.mingguKe;
                    final Color rowColor = isCurrentWeek
                        ? semantic.warningContainer
                        : colorScheme.surface;
                    final FontWeight weight = isCurrentWeek ? FontWeight.bold : FontWeight.normal;

                    final rencanaText = row.rencana != null
                        ? WeeklyReportModel.formatPercent(row.rencana, decimalDigits: 3, appendUnit: false)
                        : '';
                    final realisasiText = row.realisasi != null
                        ? WeeklyReportModel.formatPercent(row.realisasi, decimalDigits: 3, appendUnit: false)
                        : '';
                    final deviasiText = row.deviasi != null
                        ? WeeklyReportModel.formatPercent(row.deviasi, decimalDigits: 3, showSign: false, appendUnit: false)
                        : '';

                    return TableRow(
                      decoration: BoxDecoration(color: rowColor),
                      children: [
                        _buildDataCell(context, row.status, align: TextAlign.left, fontWeight: weight),
                        _buildDataCell(context, '${row.mingguKe}', align: TextAlign.center, fontWeight: weight),
                        _buildDataCell(
                          context,
                          '${row.tglMulai}    -    ${row.tglSelesai}',
                          align: TextAlign.center,
                          fontWeight: weight,
                        ),
                        _buildDataCell(context, rencanaText, align: TextAlign.right, fontWeight: weight),
                        _buildDataCell(context, realisasiText, align: TextAlign.right, fontWeight: weight),
                        _buildDataCell(context, deviasiText, align: TextAlign.right, fontWeight: weight),
                      ],
                    );
                  }),

                  // KOSONGKAN BEBERAPA BARIS CADANGAN DI BAWAH (SESUAI DOKUMEN CETAK ASLI)
                  ...List.generate(3, (idx) {
                    return TableRow(
                      decoration: BoxDecoration(color: colorScheme.surface),
                      children: [
                        _buildDataCell(context, ''),
                        _buildDataCell(context, ''),
                        _buildDataCell(context, ''),
                        _buildDataCell(context, ''),
                        _buildDataCell(context, ''),
                        _buildDataCell(context, ''),
                      ],
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderCell(BuildContext context, String text, {double height = 36}) {
    final colorScheme = context.colorScheme;
    return Container(
      height: height,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
          height: 1.15,
        ),
      ),
    );
  }

  Widget _buildDataCell(
    BuildContext context,
    String text, {
    TextAlign align = TextAlign.center,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    final colorScheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3.2),
      alignment: align == TextAlign.left
          ? Alignment.centerLeft
          : align == TextAlign.right
              ? Alignment.centerRight
              : Alignment.center,
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: fontWeight,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildSignaturesPreview(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final rawSigners = report.ttdList ?? [];
    final List<Map<String, dynamic>> signers = [];
    if (rawSigners.isNotEmpty) {
      signers.addAll(rawSigners);
    } else {
      signers.addAll([
        {
          'peran': 'Kontraktor Pelaksana',
          'instansi': report.kontraktor,
          'nama': report.ttdKontraktorNama ?? '',
          'tanggal': report.ttdKontraktorTanggal ?? '',
          'signature': report.ttdKontraktorSignature,
        },
        {
          'peran': 'Konsultan Supervisi',
          'instansi': report.ttdKonsultanJabatan ?? '',
          'nama': report.ttdKonsultanNama ?? '',
          'tanggal': report.ttdKonsultanTanggal ?? '',
          'signature': report.ttdKonsultanSignature,
        },
        {
          'peran': 'Pejabat Pembuat Komitmen (PPK)',
          'instansi': report.ttdPpkJabatan ?? '',
          'nama': report.ttdPpkNama ?? '',
          'tanggal': report.ttdPpkTanggal ?? report.periodeAkhir,
          'signature': report.ttdPpkSignature,
        },
      ]);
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
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    headerLines.isNotEmpty ? headerLines.join('\n') : 'Penandatangan',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 8.5, color: semantic.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  sigWidget ?? const SizedBox(height: 36),
                  Text(
                    '_______________________',
                    style: TextStyle(fontSize: 8.5, color: semantic.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    nama.isNotEmpty ? nama : '( .................................... )',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 8.5,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
