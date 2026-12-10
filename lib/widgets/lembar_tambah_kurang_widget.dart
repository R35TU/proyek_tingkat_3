import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/models/addendum_model.dart';
import 'package:tata_saka_app/models/kegiatan_model.dart';
import 'package:tata_saka_app/utils/rupiah_input_formatter.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

class LembarTambahKurangWidget extends StatelessWidget {
  final KegiatanModel kegiatan;
  final Map<String, dynamic> addendumData;
  final List<Map<String, dynamic>> baselineDivisiList;
  final VoidCallback? onDownloadPdf;

  const LembarTambahKurangWidget({
    super.key,
    required this.kegiatan,
    required this.addendumData,
    required this.baselineDivisiList,
    this.onDownloadPdf,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final nomorAddendum = addendumData['nomorAddendum']?.toString() ?? '01';
    final addendumDivisiList = (addendumData['rkkDivisiList'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e))
            .toList() ??
        [];

    final paguDibulatkan = RupiahUtil.parseToDouble(kegiatan.nilaiKontrak);
    final report = TambahKurangCalculator.calculate(
      baselineDivisiList: baselineDivisiList,
      addendumDivisiList: addendumDivisiList,
      customPaguDibulatkan: paguDibulatkan > 0 ? paguDibulatkan : null,
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Container(
        width: 1320,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(color: colorScheme.outline, width: 1.0),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onDownloadPdf != null) ...[
              Align(
                alignment: Alignment.centerRight,
                child: ResponsiveBreakpoints.isDesktop(context)
                    ? WebActionButton(
                        label: 'Export PDF Tambah Kurang (18-Kolom)',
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
                          'Export PDF Tambah Kurang (18-Kolom)',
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
                'DAFTAR PERHITUNGAN TAMBAH KURANG KE - $nomorAddendum',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                  letterSpacing: 0.8,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 2. KOTAK METADATA PROYEK
            _buildMetadataTable(context),
            const SizedBox(height: 16),

            // 3. TABEL 18 KOLOM PERHITUNGAN TAMBAH KURANG
            _buildTambahKurangTable(context, nomorAddendum, report),
            const SizedBox(height: 24),

            // 4. BAGIAN TANDA TANGAN RESMI
            _buildSignatureSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataTable(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outline, width: 0.8),
        color: semantic.tableStripe,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMetaRow(context, 'Kegiatan', kegiatan.namaKegiatan),
                _buildMetaRow(context, 'Pekerjaan', kegiatan.namaKegiatan),
                _buildMetaRow(context, 'Lokasi', kegiatan.lokasi.isNotEmpty ? kegiatan.lokasi : 'Kab. Purbalingga'),
                _buildMetaRow(context, 'Sumber Dana', kegiatan.sumberDana.isNotEmpty ? kegiatan.sumberDana : 'APBD Kab. Purbalingga'),
              ],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildMetaRow(context, 'Pelaksana Kontraktor', kegiatan.kontraktor.isNotEmpty ? kegiatan.kontraktor : '-'),
                _buildMetaRow(context, 'No Kontrak', kegiatan.suratPesananFull.isNotEmpty ? kegiatan.suratPesananFull : '-'),
                _buildMetaRow(context, 'Pengawas', kegiatan.konsultanPengawas.isNotEmpty ? kegiatan.konsultanPengawas : '-'),
                _buildMetaRow(context, 'No Kontrak Pengawasan', kegiatan.spkKonsultanFull.isNotEmpty ? kegiatan.spkKonsultanFull : '-'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaRow(BuildContext context, String label, String value) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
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
            ' :  ',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 10.5, color: colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTambahKurangTable(
    BuildContext context,
    String nomorAddendum,
    TambahKurangReportResult report,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    const colWidths = <int, TableColumnWidth>{
      0: FixedColumnWidth(30),   // No
      1: FixedColumnWidth(75),   // No Mata Pembayaran
      2: FixedColumnWidth(230),  // Uraian
      3: FixedColumnWidth(40),   // Satuan
      4: FixedColumnWidth(95),   // Harga Satuan
      // KONTRAK AWAL
      5: FixedColumnWidth(55),   // Vol
      6: FixedColumnWidth(95),   // Total
      7: FixedColumnWidth(52),   // Bobot
      // ADDENDUM KE - N
      8: FixedColumnWidth(55),   // Vol
      9: FixedColumnWidth(95),   // Total
      10: FixedColumnWidth(52),  // Bobot
      // PEKERJAAN TAMBAH
      11: FixedColumnWidth(55),  // Vol
      12: FixedColumnWidth(95),  // Total
      13: FixedColumnWidth(52),  // Bobot
      // PEKERJAAN KURANG
      14: FixedColumnWidth(55),  // Vol
      15: FixedColumnWidth(95),  // Total
      16: FixedColumnWidth(52),  // Bobot
      // KET
      17: FixedColumnWidth(52),  // Ket
    };

    return Table(
      border: TableBorder.all(color: colorScheme.outline, width: 0.8),
      columnWidths: colWidths,
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        // ─── HEADER BARIS 1 (Grup Kolom) ───
        TableRow(
          decoration: BoxDecoration(color: semantic.tableHeader),
          children: [
            _th(context, 'No', height: 28),
            _th(context, 'No Mata\nPembayaran', height: 28),
            _th(context, 'Uraian', height: 28),
            _th(context, 'Satuan', height: 28),
            _th(context, 'Harga\nSatuan\n( Rp. )', height: 28),
            _th(context, 'KONTRAK AWAL', height: 28),
            _th(context, ''),
            _th(context, ''),
            _th(context, 'ADDENDUM $nomorAddendum', height: 28),
            _th(context, ''),
            _th(context, ''),
            _th(context, 'PEKERJAAN TAMBAH KURANG', height: 28),
            _th(context, ''),
            _th(context, ''),
            _th(context, ''),
            _th(context, ''),
            _th(context, ''),
            _th(context, 'KET.', height: 28),
          ],
        ),

        // ─── HEADER BARIS 2 (Sub-Kolom) ───
        TableRow(
          decoration: BoxDecoration(color: semantic.surfaceVariant),
          children: [
            _th(context, ''),
            _th(context, ''),
            _th(context, ''),
            _th(context, ''),
            _th(context, ''),
            // Kontrak Awal
            _th(context, 'Volume\nPekerjaan'),
            _th(context, 'Total\nHarga\n( Rp. )'),
            _th(context, 'Nilai\nBobot\n%'),
            // Addendum
            _th(context, 'Volume\nPekerjaan'),
            _th(context, 'Total\nHarga\n( Rp. )'),
            _th(context, 'Nilai\nBobot\n%'),
            // Pekerjaan Tambah
            _th(context, 'Volume\nPekerjaan'),
            _th(context, 'Total\nHarga\n( Rp. )'),
            _th(context, 'Nilai\nBobot\n%'),
            // Pekerjaan Kurang
            _th(context, 'Volume\nPekerjaan'),
            _th(context, 'Total\nHarga\n( Rp. )'),
            _th(context, 'Nilai\nBobot\n%'),
            _th(context, ''),
          ],
        ),

        // ─── DATA ROWS PER DIVISI & ITEM ───
        ...report.divisiResults.expand((div) {
          return [
            // Division Header Row (Format Resmi Fisik PU: Bersih Tanpa Subtotal di Judul Divisi)
            TableRow(
              decoration: BoxDecoration(color: semantic.tableStripe),
              children: [
                _tdText(context, div.nomorRomawi, align: TextAlign.center, isBold: true),
                _tdText(context, ''),
                _tdText(context, div.namaDivisi.toUpperCase(), isBold: true),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
                _tdText(context, ''),
              ],
            ),

            // Item Rows
            ...div.items.map((it) {
              return TableRow(
                children: [
                  _tdText(context, it.no, align: TextAlign.center),
                  _tdText(context, it.noMataPembayaran, align: TextAlign.center, isBold: true),
                  _tdText(context, it.uraian),
                  _tdText(context, it.satuan, align: TextAlign.center),
                  _tdText(context, _fmtRupiahNoPrefix(it.hargaSatuan), align: TextAlign.right),

                  // Kontrak Awal
                  _tdText(context, it.baselineVolume > 0 ? _fmtVol(it.baselineVolume) : '-', align: TextAlign.right),
                  _tdText(context, it.baselineTotalHarga > 0 ? _fmtRupiahNoPrefix(it.baselineTotalHarga) : '-', align: TextAlign.right),
                  _tdText(context, it.baselineBobot > 0 ? it.baselineBobot.toStringAsFixed(3) : '-', align: TextAlign.right),

                  // Addendum
                  _tdText(context, it.addendumVolume > 0 ? _fmtVol(it.addendumVolume) : '-', align: TextAlign.right),
                  _tdText(context, it.addendumTotalHarga > 0 ? _fmtRupiahNoPrefix(it.addendumTotalHarga) : '-', align: TextAlign.right),
                  _tdText(context, it.addendumBobot > 0 ? it.addendumBobot.toStringAsFixed(3) : '-', align: TextAlign.right),

                  // Tambah
                  _tdText(context, it.tambahVolume > 0 ? _fmtVol(it.tambahVolume) : '-', align: TextAlign.right),
                  _tdText(context, it.tambahTotalHarga > 0 ? _fmtRupiahNoPrefix(it.tambahTotalHarga) : '-', align: TextAlign.right),
                  _tdText(context, it.tambahBobot > 0 ? it.tambahBobot.toStringAsFixed(3) : '-', align: TextAlign.right),

                  // Kurang
                  _tdText(context, it.kurangVolume > 0 ? _fmtVol(it.kurangVolume) : '-', align: TextAlign.right),
                  _tdText(context, it.kurangTotalHarga > 0 ? _fmtRupiahNoPrefix(it.kurangTotalHarga) : '-', align: TextAlign.right),
                  _tdText(context, it.kurangBobot > 0 ? it.kurangBobot.toStringAsFixed(3) : '-', align: TextAlign.right),

                  // Ket
                  _tdText(
                    context,
                    it.keterangan,
                    align: TextAlign.center,
                    isBold: it.keterangan != 'Tetap',
                    color: it.keterangan == 'Tambah'
                        ? semantic.success
                        : (it.keterangan == 'Kurang' ? semantic.warning : colorScheme.onSurface),
                  ),
                ],
              );
            }),
          ];
        }),

        // ─── SUMMARY FOOTER ROW 1: JUMLAH HARGA PEKERJAAN ───
        TableRow(
          decoration: BoxDecoration(color: semantic.tableHeader),
          children: [
            _tdText(context, ''),
            _tdText(context, ''),
            _tdText(context, 'Jumlah Harga Pekerjaan ( Termasuk Biaya umum, Keuntungan dan ( Pajak )', isBold: true),
            _tdText(context, ''),
            _tdText(context, ''),
            // Baseline
            _tdText(context, ''),
            _tdText(context, _fmtRupiahNoPrefix(report.totalBaselineHarga, forceDecimals: true), align: TextAlign.right, isBold: true),
            _tdText(context, report.totalBaselineBobot.toStringAsFixed(3), align: TextAlign.right, isBold: true),
            // Addendum
            _tdText(context, ''),
            _tdText(context, _fmtRupiahNoPrefix(report.totalAddendumHarga, forceDecimals: true), align: TextAlign.right, isBold: true),
            _tdText(context, report.totalAddendumBobot.toStringAsFixed(3), align: TextAlign.right, isBold: true),
            // Tambah
            _tdText(context, ''),
            _tdText(context, _fmtRupiahNoPrefix(report.totalTambahHarga, forceDecimals: true), align: TextAlign.right, isBold: true),
            _tdText(context, report.totalTambahBobot.toStringAsFixed(3), align: TextAlign.right, isBold: true),
            // Kurang
            _tdText(context, ''),
            _tdText(context, _fmtRupiahNoPrefix(report.totalKurangHarga, forceDecimals: true), align: TextAlign.right, isBold: true),
            _tdText(context, report.totalKurangBobot.toStringAsFixed(3), align: TextAlign.right, isBold: true),
            _tdText(context, ''),
          ],
        ),

        // ─── SUMMARY FOOTER ROW 2: DIBULATKAN ───
        TableRow(
          decoration: BoxDecoration(color: semantic.tableHeader),
          children: [
            _tdText(context, ''),
            _tdText(context, ''),
            _tdText(context, 'Jumlah Total Harga Pekerjaan ( Dibulatkan )', isBold: true),
            _tdText(context, ''),
            _tdText(context, ''),
            // Baseline (Kontrak Awal Dibulatkan)
            _tdText(context, ''),
            _tdText(context, _fmtRupiahNoPrefix(report.totalDibulatkan, forceDecimals: true), align: TextAlign.right, isBold: true),
            _tdText(context, ''),
            // Addendum (Addendum Dibulatkan)
            _tdText(context, ''),
            _tdText(context, _fmtRupiahNoPrefix(report.totalDibulatkan, forceDecimals: true), align: TextAlign.right, isBold: true),
            _tdText(context, ''),
            // Tambah
            _tdText(context, ''),
            _tdText(context, ''),
            _tdText(context, ''),
            // Kurang
            _tdText(context, ''),
            _tdText(context, ''),
            _tdText(context, ''),
            _tdText(context, ''),
          ],
        ),
      ],
    );
  }

  Widget _buildSignatureSection(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final tglStr = addendumData['tanggalAddendum']?.toString().isNotEmpty == true
        ? addendumData['tanggalAddendum']
        : 'Agustus 2026';

    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 60),
            child: Text(
              'Purbalingga, $tglStr',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kiri: PPK / DPU-PR
            Padding(
              padding: const EdgeInsets.only(left: 40),
              child: Column(
                children: [
                  Text(
                    'Pejabat Penandatanganan Kontrak',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    'Selaku Pejabat Penandatanganan Kontrak',
                    style: TextStyle(fontSize: 10, color: semantic.textSecondary),
                  ),
                  const SizedBox(height: 54),
                  Text(
                    kegiatan.penggunaAnggaran.isNotEmpty ? kegiatan.penggunaAnggaran : '( .................................... )',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: colorScheme.onSurface,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  if (kegiatan.penggunaAnggaran.isNotEmpty)
                    Text('NIP. -', style: TextStyle(fontSize: 9.5, color: semantic.textSecondary))
                  else
                    const SizedBox(height: 14),
                ],
              ),
            ),

            // Kanan: Kontraktor Pelaksana
            Padding(
              padding: const EdgeInsets.only(right: 40),
              child: Column(
                children: [
                  Text(
                    'Kontraktor Pelaksana',
                    style: TextStyle(fontSize: 10.5, color: semantic.textSecondary),
                  ),
                  Text(
                    kegiatan.kontraktor.isNotEmpty ? kegiatan.kontraktor : '',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 54),
                  Text(
                    kegiatan.direkturPenyedia.isNotEmpty ? kegiatan.direkturPenyedia : '( .................................... )',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      color: colorScheme.onSurface,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  Text('Direktur', style: TextStyle(fontSize: 9.5, color: semantic.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _th(BuildContext context, String text, {double? height}) {
    final colorScheme = context.colorScheme;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      alignment: Alignment.center,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 8.0,
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
          height: 1.15,
        ),
      ),
    );
  }

  Widget _tdText(
    BuildContext context,
    String text, {
    bool isBold = false,
    TextAlign align = TextAlign.left,
    Color? color,
  }) {
    final colorScheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          color: color ?? colorScheme.onSurface,
        ),
      ),
    );
  }

  static String _fmtVol(double vol) {
    if (vol == vol.toInt()) {
      return vol.toInt().toString();
    }
    return vol.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static String _fmtRupiahNoPrefix(double val, {bool forceDecimals = false}) {
    if (val == 0) return '-';
    final parts = val.toStringAsFixed(2).split('.');
    final intPart = num.tryParse(parts[0]) ?? 0;
    final formattedInt = RupiahUtil.formatNumber(intPart);
    final decPart = parts.length > 1 ? parts[1] : '00';
    if (forceDecimals || decPart != '00') {
      return '$formattedInt,$decPart';
    }
    return formattedInt;
  }
}
