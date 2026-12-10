import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/models/kegiatan_model.dart';
import 'package:tata_saka_app/models/monthly_report_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/lembar_laporan_bulanan_widget.dart';
import 'package:pdf/pdf.dart';
import 'package:tata_saka_app/screens/pdf_viewer_screen.dart';
import 'package:tata_saka_app/services/pdf_report_service.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/signature_pad_widget.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class _TtdBulananDraftItem {
  final TextEditingController peranController;
  final TextEditingController instansiController;
  final TextEditingController namaController;
  final TextEditingController tanggalController;
  String? signatureBase64;

  _TtdBulananDraftItem({
    required String peran,
    required String instansi,
    required String nama,
    required String tanggal,
    this.signatureBase64,
  })  : peranController = TextEditingController(text: peran),
        instansiController = TextEditingController(text: instansi),
        namaController = TextEditingController(text: nama),
        tanggalController = TextEditingController(text: tanggal);

  void dispose() {
    peranController.dispose();
    instansiController.dispose();
    namaController.dispose();
    tanggalController.dispose();
  }

  Map<String, dynamic> toMap() {
    return {
      'peran': peranController.text.trim(),
      'instansi': instansiController.text.trim(),
      'nama': namaController.text.trim(),
      'tanggal': tanggalController.text.trim(),
      'signature': signatureBase64,
    };
  }
}

class LaporanBulananScreen extends StatefulWidget {
  final ContractModel? initialContract;
  final int initialKegiatanIndex;
  final bool isEmbedded;

  const LaporanBulananScreen({
    super.key,
    this.initialContract,
    this.initialKegiatanIndex = 0,
    this.isEmbedded = false,
  });

  @override
  State<LaporanBulananScreen> createState() => _LaporanBulananScreenState();
}

class _LaporanBulananScreenState extends State<LaporanBulananScreen> {
  ContractModel? _selectedContract;
  int _selectedKegiatanIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedContract = widget.initialContract;
    _selectedKegiatanIndex = widget.initialKegiatanIndex;
  }

  void _showPilihKegiatanSheet(BuildContext context, List<ContractModel> contracts) {
    final colorScheme = context.colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colorScheme.outline),
      ),
      builder: (ctx) {
        final cs = ctx.colorScheme;
        final sem = ctx.semantic;
        return SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.75,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: cs.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Pilih Kegiatan / Proyek',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Pilih kegiatan untuk melihat rekapitulasi Laporan Bulanan',
                    style: TextStyle(color: sem.textSecondary, fontSize: 13),
                  ),
                ),
                Divider(height: 24, color: cs.outline),
                Expanded(
                  child: ListView.builder(
                    itemCount: contracts.length,
                    itemBuilder: (context, cIdx) {
                      final contract = contracts[cIdx];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                            child: Text(
                              contract.namaKontrak,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: cs.primary,
                              ),
                            ),
                          ),
                          ...List.generate(contract.kegiatans.length, (kIdx) {
                            final kegMap = contract.kegiatans[kIdx];
                            final kegModel = KegiatanModel.fromJson(kegMap, fallbackContract: contract);
                            final isSelected = (_selectedContract?.id == contract.id &&
                                _selectedKegiatanIndex == kIdx);

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: isSelected
                                    ? cs.primary
                                    : cs.primaryContainer,
                                child: Icon(
                                  Icons.assignment_outlined,
                                  size: 18,
                                  color: isSelected ? cs.onPrimary : cs.primary,
                                ),
                              ),
                              title: Text(
                                kegModel.namaKegiatan.isNotEmpty
                                    ? kegModel.namaKegiatan
                                    : 'Kegiatan ${kIdx + 1}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                  color: isSelected ? cs.primary : cs.onSurface,
                                ),
                              ),
                              subtitle: Text(
                                'Nilai: ${kegModel.nilaiKontrak.isNotEmpty ? kegModel.nilaiKontrak : contract.nilaiKontrak} • ${kegModel.laporans.length} Laporan Harian',
                                style: TextStyle(fontSize: 12, color: sem.textSecondary),
                              ),
                              trailing: isSelected
                                  ? Icon(Icons.check_circle, color: cs.primary)
                                  : null,
                              onTap: () {
                                setState(() {
                                  _selectedContract = contract;
                                  _selectedKegiatanIndex = kIdx;
                                });
                                Navigator.pop(ctx);
                              },
                            );
                          }),
                          Divider(height: 16, color: cs.outline),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openLembarLaporanBulanan(BuildContext context, MonthlyReportModel report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final cs = ctx.colorScheme;
        return Container(
          height: MediaQuery.of(context).size.height * 0.94,
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: cs.outline),
          ),
          child: Column(
            children: [
              // Modal Header with Close Button
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: cs.surface,
                  border: Border(bottom: BorderSide(color: cs.outline)),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(Icons.calendar_month, color: cs.primary, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Lembar Laporan Bulanan (Bulan ${report.bulanRomawi})',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: cs.onSurface,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: cs.onSurface),
                          onPressed: () => Navigator.pop(ctx),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          // Dinas hanya memantau: tanpa tombol tanda tangan.
                          if (!(_tryReadUserProfile(context)?.isDinas ?? false))
                            if (ResponsiveBreakpoints.isDesktop(ctx))
                              WebActionButton(
                                label: 'Tanda Tangan',
                                icon: Icons.draw_outlined,
                                variant: WebButtonVariant.secondary,
                                size: WebButtonSize.toolbar,
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _openTandaTanganBulananModal(context, report);
                                },
                              )
                            else
                              OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _openTandaTanganBulananModal(context, report);
                                },
                                icon: Icon(
                                  Icons.draw_outlined,
                                  size: 14,
                                  color: cs.primary,
                                ),
                                label: Text(
                                  'Tanda Tangan',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.primary,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: cs.primary),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                ),
                              ),
                          if (ResponsiveBreakpoints.isDesktop(ctx))
                            WebActionButton(
                              label: 'Export PDF',
                              icon: Icons.picture_as_pdf_outlined,
                              variant: WebButtonVariant.primary,
                              size: WebButtonSize.toolbar,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PdfViewerScreen(
                                      title:
                                          'Laporan Bulanan - Bulan ${report.bulanRomawi}',
                                      fileName:
                                          'Laporan_Bulanan_Bulan_${report.bulanRomawi}.pdf',
                                      pageFormat: PdfPageFormat.a4.landscape,
                                      buildPdf: () =>
                                          PdfReportService.generateLaporanBulananPdf(
                                        report: report,
                                        contract: _selectedContract!,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            )
                          else
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PdfViewerScreen(
                                      title:
                                          'Laporan Bulanan - Bulan ${report.bulanRomawi}',
                                      fileName:
                                          'Laporan_Bulanan_Bulan_${report.bulanRomawi}.pdf',
                                      pageFormat: PdfPageFormat.a4.landscape,
                                      buildPdf: () =>
                                          PdfReportService.generateLaporanBulananPdf(
                                        report: report,
                                        contract: _selectedContract!,
                                      ),
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(
                                Icons.picture_as_pdf,
                                size: 14,
                                color: cs.onPrimary,
                              ),
                              label: Text(
                                'Export PDF',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onPrimary,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cs.primary,
                                foregroundColor: cs.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Lembar Dokumen
              Expanded(
                child: LembarLaporanBulananWidget(
                  report: report,
                  onDownloadPdf: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PdfViewerScreen(
                          title: 'Laporan Bulanan - Bulan ${report.bulanRomawi}',
                          fileName: 'Laporan_Bulanan_Bulan_${report.bulanRomawi}.pdf',
                          pageFormat: PdfPageFormat.a4.landscape,
                          buildPdf: () => PdfReportService.generateLaporanBulananPdf(
                            report: report,
                            contract: _selectedContract!,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openTandaTanganBulananModal(BuildContext context, MonthlyReportModel report) {
    if (_selectedContract == null ||
        _selectedContract!.kegiatans.isEmpty ||
        _selectedKegiatanIndex < 0 ||
        _selectedKegiatanIndex >= _selectedContract!.kegiatans.length) {
      return;
    }
    final kegMap = _selectedContract!.kegiatans[_selectedKegiatanIndex];

    final existingKey = 'laporanBulanan_${report.bulanKe}';
    final existingData = kegMap[existingKey] as Map<String, dynamic>?;

    final List<_TtdBulananDraftItem> items = [];
    final rawList = existingData != null && existingData['ttdList'] is List
        ? (existingData['ttdList'] as List)
        : (report.ttdList ?? []);

    bool hasEntryContent(Map it) {
      final peran = (it['peran'] ?? it['jabatan'] ?? '').toString().trim();
      final instansi = (it['instansi'] ?? '').toString().trim();
      final nama = (it['nama'] ?? '').toString().trim();
      final tanggal = (it['tanggal'] ?? '').toString().trim();
      final sig = (it['signature'] ?? '').toString().trim();
      return peran.isNotEmpty ||
          instansi.isNotEmpty ||
          nama.isNotEmpty ||
          tanggal.isNotEmpty ||
          sig.isNotEmpty;
    }

    if (rawList.isNotEmpty) {
      for (final it in rawList) {
        if (it is Map && hasEntryContent(it)) {
          items.add(
            _TtdBulananDraftItem(
              peran: it['peran']?.toString() ?? it['jabatan']?.toString() ?? '',
              instansi: it['instansi']?.toString() ?? '',
              nama: it['nama']?.toString() ?? '',
              tanggal: it['tanggal']?.toString() ?? '',
              signatureBase64: it['signature']?.toString(),
            ),
          );
        }
      }
    }

    if (items.isEmpty) {
      final legacyEntries = [
        {
          'peran': report.ttdKontraktorJabatan?.trim() ?? '',
          'instansi': '',
          'nama': report.ttdKontraktorNama?.trim() ?? '',
          'tanggal': report.ttdKontraktorTanggal?.trim() ?? '',
          'signature': report.ttdKontraktorSignature,
        },
        {
          'peran': report.ttdKonsultanJabatan?.trim() ?? '',
          'instansi': '',
          'nama': report.ttdKonsultanNama?.trim() ?? '',
          'tanggal': report.ttdKonsultanTanggal?.trim() ?? '',
          'signature': report.ttdKonsultanSignature,
        },
        {
          'peran': report.ttdPpkJabatan?.trim() ?? '',
          'instansi': '',
          'nama': report.ttdPpkNama?.trim() ?? '',
          'tanggal': report.ttdPpkTanggal?.trim() ?? '',
          'signature': report.ttdPpkSignature,
        },
      ];
      for (final legacy in legacyEntries) {
        if (hasEntryContent(legacy)) {
          items.add(
            _TtdBulananDraftItem(
              peran: legacy['peran']?.toString() ?? '',
              instansi: legacy['instansi']?.toString() ?? '',
              nama: legacy['nama']?.toString() ?? '',
              tanggal: legacy['tanggal']?.toString() ?? '',
              signatureBase64: legacy['signature']?.toString(),
            ),
          );
        }
      }
    }

    if (items.isEmpty) {
      items.add(
        _TtdBulananDraftItem(
          peran: '',
          instansi: '',
          nama: '',
          tanggal: '',
        ),
      );
    }

    final colorScheme = context.colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colorScheme.outline),
      ),
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (builderCtx, setModalState) {
            final cs = builderCtx.colorScheme;
            final sem = builderCtx.semantic;
            void addRow() {
              setModalState(() {
                items.add(
                  _TtdBulananDraftItem(
                    peran: '',
                    instansi: '',
                    nama: '',
                    tanggal: '',
                  ),
                );
              });
            }

            void removeRow(int idx) {
              if (items.length > 1) {
                setModalState(() {
                  items[idx].dispose();
                  items.removeAt(idx);
                });
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Minimal harus ada 1 penandatangan.'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            }

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: cs.outline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tanda Tangan Digital - Bulan ${report.bulanRomawi}',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: cs.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Kelola penandatangan dokumen dan bubuhkan tanda tangan canvas untuk lembar Laporan Bulanan',
                              style: TextStyle(fontSize: 12, color: sem.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: cs.onSurface),
                        onPressed: () => Navigator.pop(modalCtx),
                      ),
                    ],
                  ),
                  Divider(height: 24, color: cs.outline),

                  // List of signers
                  Expanded(
                    child: ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (ctx, idx) {
                        final it = items[idx];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: sem.surfaceVariant,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: cs.outline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 12,
                                        backgroundColor: cs.primary,
                                        child: Text(
                                          '${idx + 1}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: cs.onPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        it.peranController.text.isNotEmpty
                                            ? it.peranController.text
                                            : 'Penandatangan ${idx + 1}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (items.length > 1)
                                    IconButton(
                                      tooltip: 'Hapus Penandatangan',
                                      icon: Icon(Icons.delete_outline, color: sem.danger, size: 20),
                                      onPressed: () => removeRow(idx),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: it.peranController,
                                      style: TextStyle(color: cs.onSurface),
                                      decoration: InputDecoration(
                                        labelText: 'Peran / Jabatan',
                                        hintText: 'Misal: Kontraktor Pelaksana',
                                        filled: true,
                                        fillColor: cs.surface,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide(color: cs.outline),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide(color: cs.outline),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide(color: cs.primary, width: 1.5),
                                        ),
                                      ),
                                      onChanged: (_) => setModalState(() {}),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: it.instansiController,
                                      style: TextStyle(color: cs.onSurface),
                                      decoration: InputDecoration(
                                        labelText: 'Instansi / Perusahaan',
                                        hintText: 'Misal: CV. DIVAN INSAN CEMERLANG',
                                        filled: true,
                                        fillColor: cs.surface,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide(color: cs.outline),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide(color: cs.outline),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide(color: cs.primary, width: 1.5),
                                        ),
                                      ),
                                      onChanged: (_) => setModalState(() {}),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SignaturePadWidget(
                                nameController: it.namaController,
                                roleController: it.instansiController,
                                dateController: it.tanggalController,
                                initialSignatureBase64: it.signatureBase64,
                                nameLabel: 'Nama Lengkap Penandatangan',
                                roleLabel: 'Instansi / Perusahaan',
                                dateLabel: 'Tanggal Tanda Tangan',
                                onSignatureChanged: (base64) {
                                  it.signatureBase64 = base64;
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Bottom Buttons
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: addRow,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Tambah'),
                        style: ResponsiveBreakpoints.isDesktop(modalCtx)
                            ? WebButtonStyles.secondary(
                                modalCtx,
                                size: WebButtonSize.card,
                              )
                            : OutlinedButton.styleFrom(
                                foregroundColor: cs.primary,
                                side: BorderSide(color: cs.primary),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final cleanList = items
                                .map((e) => e.toMap())
                                .where((m) =>
                                    (m['peran']?.toString().trim().isNotEmpty ?? false) ||
                                    (m['instansi']?.toString().trim().isNotEmpty ?? false) ||
                                    (m['nama']?.toString().trim().isNotEmpty ?? false) ||
                                    (m['tanggal']?.toString().trim().isNotEmpty ?? false) ||
                                    (m['signature']?.toString().trim().isNotEmpty ?? false))
                                .toList();
                            final Map<String, dynamic> dataToSave = Map<String, dynamic>.from(existingData ?? {});
                            dataToSave['bulanKe'] = report.bulanKe;
                            dataToSave['ttdList'] = cleanList;

                            String? nonEmptyOrNull(String? val) {
                              final trimmed = val?.trim() ?? '';
                              return trimmed.isEmpty ? null : trimmed;
                            }

                            final ttdK = cleanList.isNotEmpty ? cleanList[0] : null;
                            final ttdS = cleanList.length > 1 ? cleanList[1] : null;
                            final ttdP = cleanList.length > 2 ? cleanList[2] : null;

                            dataToSave['ttdKontraktorNama'] = nonEmptyOrNull(ttdK?['nama']?.toString());
                            dataToSave['ttdKontraktorJabatan'] = nonEmptyOrNull(ttdK?['peran']?.toString());
                            dataToSave['ttdKontraktorSignature'] = nonEmptyOrNull(ttdK?['signature']?.toString());
                            dataToSave['ttdKontraktorTanggal'] = nonEmptyOrNull(ttdK?['tanggal']?.toString());

                            dataToSave['ttdKonsultanNama'] = nonEmptyOrNull(ttdS?['nama']?.toString());
                            dataToSave['ttdKonsultanJabatan'] = nonEmptyOrNull(ttdS?['peran']?.toString());
                            dataToSave['ttdKonsultanSignature'] = nonEmptyOrNull(ttdS?['signature']?.toString());
                            dataToSave['ttdKonsultanTanggal'] = nonEmptyOrNull(ttdS?['tanggal']?.toString());

                            dataToSave['ttdPpkNama'] = nonEmptyOrNull(ttdP?['nama']?.toString());
                            dataToSave['ttdPpkJabatan'] = nonEmptyOrNull(ttdP?['peran']?.toString());
                            dataToSave['ttdPpkSignature'] = nonEmptyOrNull(ttdP?['signature']?.toString());
                            dataToSave['ttdPpkTanggal'] = nonEmptyOrNull(ttdP?['tanggal']?.toString());

                            kegMap[existingKey] = dataToSave;

                            // Update in list as well
                            final rawBulananList = List<dynamic>.from(kegMap['laporanBulanan'] ?? []);
                            final bIdx = rawBulananList.indexWhere(
                              (b) => b is Map && (b['bulanKe'] == report.bulanKe || b['bulanKe']?.toString() == '${report.bulanKe}'),
                            );
                            if (bIdx >= 0) {
                              rawBulananList[bIdx] = dataToSave;
                            } else {
                              rawBulananList.add(dataToSave);
                            }
                            kegMap['laporanBulanan'] = rawBulananList;

                            _selectedContract!.kegiatans[_selectedKegiatanIndex] = kegMap;
                            Provider.of<ContractProvider>(context, listen: false).updateContract(_selectedContract!);

                            Navigator.pop(modalCtx);
                            setState(() {});

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Tanda tangan Laporan Bulanan ${report.bulanRomawi} berhasil disimpan!',
                                  style: TextStyle(color: sem.onSuccess),
                                ),
                                backgroundColor: sem.success,
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.check,
                            size: 18,
                            color: cs.onPrimary,
                          ),
                          label: Text(
                            'Simpan Tanda Tangan',
                            style: TextStyle(
                              color: cs.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ResponsiveBreakpoints.isDesktop(modalCtx)
                              ? WebButtonStyles.primary(
                                  modalCtx,
                                  size: WebButtonSize.card,
                                )
                              : ElevatedButton.styleFrom(
                                  backgroundColor: cs.primary,
                                  foregroundColor: cs.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  UserProfileProvider? _tryReadUserProfile(BuildContext context) {
    try {
      return Provider.of<UserProfileProvider>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final contractProvider = Provider.of<ContractProvider>(context);
    final activeUserProf = _tryReadUserProfile(context);
    List<ContractModel> contracts = contractProvider.contracts;
    if (activeUserProf != null && activeUserProf.isDinas) {
      contracts = contracts.where((c) {
        return c.isOwnedByDinas(
          dinasUserUid: activeUserProf.uid,
          companyOrAgency: activeUserProf.companyOrAgency,
          userFullName: activeUserProf.namaLengkap,
        );
      }).toList();
    }
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    if (contracts.isEmpty) {
      final emptyBody = Center(
        child: Text(
          'Belum ada kontrak kegiatan yang terdaftar.',
          style: TextStyle(color: semantic.textSecondary),
        ),
      );
      if (widget.isEmbedded) return emptyBody;
      if (isDesktop) {
        return WebDashboardLayout(
          title: 'Laporan Bulanan',
          activeMenu: 'laporan_bulanan',
          showBackButton: true,
          child: emptyBody,
        );
      }
      return Scaffold(
        backgroundColor: colorScheme.surfaceContainerLowest,
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
            onPressed: () => goBackOrParent(context, '/laporan'),
          ),
          title: const Text('Laporan Bulanan'),
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSurface,
          surfaceTintColor: Colors.transparent,
          shape: Border(bottom: BorderSide(color: colorScheme.outline)),
          elevation: 0,
        ),
        body: emptyBody,
      );
    }

    // Selalu sinkronkan dengan instansi kontrak terbaru dari ContractProvider,
    // serta utamakan kontrak yang memiliki kegiatan bila belum dipilih/kosong.
    if (_selectedContract != null &&
        contracts.any((c) => c.id == _selectedContract!.id)) {
      _selectedContract = contracts.firstWhere(
        (c) => c.id == _selectedContract!.id,
      );
    } else {
      _selectedContract = contracts.firstWhere(
        (c) => c.kegiatans.isNotEmpty,
        orElse: () => contracts.first,
      );
      _selectedKegiatanIndex = 0;
    }

    if (_selectedContract!.kegiatans.isEmpty) {
      final nonEmptyContracts = contracts.where((c) => c.kegiatans.isNotEmpty);
      if (nonEmptyContracts.isNotEmpty) {
        _selectedContract = nonEmptyContracts.first;
        _selectedKegiatanIndex = 0;
      }
    }

    if (_selectedContract!.kegiatans.isEmpty) {
      final emptyKegiatanBody = Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.assignment_late_outlined, size: 64, color: semantic.textSecondary),
              const SizedBox(height: 16),
              Text(
                'Belum Ada Kegiatan pada Kontrak "${_selectedContract!.namaKontrak}"',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Tambahkan kegiatan terlebih dahulu pada menu Kontrak agar laporan bulanan dapat dibuat.',
                style: TextStyle(fontSize: 13, color: semantic.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
      if (widget.isEmbedded) return emptyKegiatanBody;
      if (isDesktop) {
        return WebDashboardLayout(
          title: 'Laporan Bulanan',
          activeMenu: 'laporan_bulanan',
          showBackButton: true,
          child: emptyKegiatanBody,
        );
      }
      return Scaffold(
        backgroundColor: colorScheme.surfaceContainerLowest,
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
            onPressed: () => goBackOrParent(context, '/laporan'),
          ),
          title: const Text('Laporan Bulanan'),
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSurface,
          surfaceTintColor: Colors.transparent,
          shape: Border(bottom: BorderSide(color: colorScheme.outline)),
          elevation: 0,
        ),
        body: emptyKegiatanBody,
      );
    }

    if (_selectedKegiatanIndex < 0 || _selectedKegiatanIndex >= _selectedContract!.kegiatans.length) {
      _selectedKegiatanIndex = 0;
    }

    final kegMap = _selectedContract!.kegiatans[_selectedKegiatanIndex];
    final kegModel = KegiatanModel.fromJson(kegMap, fallbackContract: _selectedContract!);

    // Generate daftar Laporan Bulanan otomatis (tiap blok 4 minggu)
    final monthlyReports = MonthlyReportModel.generateFromWeeklyReports(
      contract: _selectedContract!,
      kegiatan: kegModel,
    );

    final headerActions = [
      IconButton(
        tooltip: 'Ganti Kegiatan',
        icon: Icon(Icons.swap_horiz, color: colorScheme.primary),
        onPressed: () => _showPilihKegiatanSheet(context, contracts),
      ),
    ];

    final mainBody = SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Project Selector Card
          _buildKegiatanSelectorCard(kegModel, contracts),
          const SizedBox(height: 16),

          // Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rekapitulasi Periode 4 Mingguan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${monthlyReports.length} Periode Bulan Tersedia',
                      style: TextStyle(
                        fontSize: 12,
                        color: semantic.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Otomatis Kumulatif',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // List of Month Cards (tanpa nested shrinkWrap ListView)
          for (int i = 0; i < monthlyReports.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _buildMonthCard(monthlyReports[i]),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );

    if (widget.isEmbedded) {
      return mainBody;
    }

    if (isDesktop) {
      return WebDashboardLayout(
        title: 'Laporan Bulanan',
        activeMenu: 'laporan_bulanan',
        showBackButton: true,
        child: mainBody,
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: colorScheme.outline)),
        title: Text(
          'Laporan Bulanan',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => goBackOrParent(context, '/laporan'),
        ),
        actions: headerActions,
      ),
      body: mainBody,
    );
  }

  Widget _buildKegiatanSelectorCard(KegiatanModel kegModel, List<ContractModel> contracts) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outline),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: colorScheme.onSurface.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.business_center_outlined,
                  color: colorScheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedContract!.namaKontrak,
                      style: TextStyle(
                        fontSize: 11,
                        color: semantic.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      kegModel.namaKegiatan.isNotEmpty
                          ? kegModel.namaKegiatan
                          : 'Pemeliharaan Berkala',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (ResponsiveBreakpoints.isDesktop(context)) ...[
                const SizedBox(width: 12),
                WebActionButton(
                  label: 'Ganti Kontrak',
                  icon: Icons.swap_horiz_rounded,
                  variant: WebButtonVariant.accentOutlined,
                  size: WebButtonSize.card,
                  onPressed: () => _showPilihKegiatanSheet(context, contracts),
                ),
              ] else
                OutlinedButton(
                  onPressed: () => _showPilihKegiatanSheet(context, contracts),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colorScheme.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Ganti',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: colorScheme.outline),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pelaksana Kontraktor', style: TextStyle(fontSize: 11, color: semantic.textSecondary)),
                    const SizedBox(height: 2),
                    Text(
                      kegModel.kontraktor.isNotEmpty ? kegModel.kontraktor : '-',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nilai Kontrak', style: TextStyle(fontSize: 11, color: semantic.textSecondary)),
                    const SizedBox(height: 2),
                    Text(
                      kegModel.nilaiKontrak.isNotEmpty ? kegModel.nilaiKontrak : _selectedContract!.nilaiKontrak,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colorScheme.primary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthCard(MonthlyReportModel report) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    Color statusBgColor;
    Color statusTextColor;
    Color statusBorderColor;
    IconData statusIcon;

    if (report.status == 'Selesai') {
      statusBgColor = semantic.successContainer;
      statusTextColor = semantic.success;
      statusBorderColor = semantic.success.withValues(alpha: 0.45);
      statusIcon = Icons.check_circle_outline;
    } else if (report.status == 'Sedang Berjalan') {
      statusBgColor = semantic.warningContainer;
      statusTextColor = semantic.warning;
      statusBorderColor = semantic.warning.withValues(alpha: 0.45);
      statusIcon = Icons.timelapse;
    } else {
      statusBgColor = semantic.surfaceVariant;
      statusTextColor = semantic.textSecondary;
      statusBorderColor = colorScheme.outline;
      statusIcon = Icons.hourglass_empty;
    }

    final hasData = report.status != 'Belum Ada Data' || report.totalBobotBulanIni > 0;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outline,
        ),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: colorScheme.onSurface.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            _openLembarLaporanBulanan(context, report);
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Roman Badge & Title + Status Chip
                LayoutBuilder(
                  builder: (context, headerConstraints) {
                    final titleSection = Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: hasData ? colorScheme.primaryContainer : semantic.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              report.bulanRomawi,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: hasData ? colorScheme.primary : semantic.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'BULAN ${report.bulanRomawi}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                report.namaBulan,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: semantic.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    );

                    final statusChip = Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: statusBorderColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 13, color: statusTextColor),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              report.status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: statusTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );

                    if (headerConstraints.maxWidth < 280) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          titleSection,
                          const SizedBox(height: 8),
                          statusChip,
                        ],
                      );
                    }

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: titleSection),
                        const SizedBox(width: 8),
                        Flexible(child: statusChip),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),

                // Periode Tanggal
                Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 13, color: semantic.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        report.periodeFormatted,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: colorScheme.outline),
                const SizedBox(height: 12),

                // Metrics (Rencana, Realisasi, Deviasi)
                if (hasData) ...[
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isDesktop = ResponsiveBreakpoints.isDesktop(context);
                      final isCompact = isDesktop
                          ? constraints.maxWidth < 680
                          : constraints.maxWidth < 520;
                      final canSign =
                          !(_tryReadUserProfile(context)?.isDinas ?? false);
                      final Widget signButton = canSign
                          ? (isDesktop
                              ? WebActionButton(
                                  label: 'Tanda Tangan',
                                  icon: Icons.draw_outlined,
                                  variant: WebButtonVariant.secondary,
                                  size: WebButtonSize.card,
                                  onPressed: () => _openTandaTanganBulananModal(
                                    context,
                                    report,
                                  ),
                                )
                              : OutlinedButton.icon(
                                  onPressed: () =>
                                      _openTandaTanganBulananModal(
                                    context,
                                    report,
                                  ),
                                  icon: Icon(
                                    Icons.draw_outlined,
                                    size: 13,
                                    color: colorScheme.primary,
                                  ),
                                  label: Text(
                                    'Tanda Tangan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                      color: colorScheme.primary,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ))
                          : const SizedBox.shrink();
                      final Widget openAction = isDesktop
                          ? WebActionButton(
                              label: 'Buka Laporan',
                              icon: Icons.open_in_new_rounded,
                              variant: WebButtonVariant.primary,
                              size: WebButtonSize.card,
                              onPressed: () =>
                                  _openLembarLaporanBulanan(context, report),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Buka',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  size: 16,
                                  color: colorScheme.primary,
                                ),
                              ],
                            );
                      final metricsRow = Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildMetricItem(
                              'Rencana',
                              '${report.rencanaFisikPersen.toStringAsFixed(2)}%',
                              colorScheme.onSurface,
                              isDesktop: isDesktop,
                            ),
                          ),
                          SizedBox(width: isDesktop ? 12 : 8),
                          Expanded(
                            child: _buildMetricItem(
                              'Realisasi',
                              '${report.realisasiKumulatifPersen.toStringAsFixed(2)}%',
                              colorScheme.primary,
                              bold: true,
                              isDesktop: isDesktop,
                            ),
                          ),
                          SizedBox(width: isDesktop ? 12 : 8),
                          Expanded(
                            child: _buildMetricItem(
                              'Deviasi',
                              '${report.deviasiPersen >= 0 ? '+' : ''}${report.deviasiPersen.toStringAsFixed(2)}%',
                              report.deviasiPersen >= 0
                                  ? semantic.success
                                  : semantic.danger,
                              bold: true,
                              isDesktop: isDesktop,
                            ),
                          ),
                        ],
                      );

                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            metricsRow,
                            SizedBox(height: isDesktop ? 14 : 12),
                            if (isDesktop)
                              Align(
                                alignment: Alignment.centerRight,
                                child: Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.end,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (canSign) signButton,
                                    openAction,
                                  ],
                                ),
                              )
                            else
                              Wrap(
                                alignment: canSign
                                    ? WrapAlignment.spaceBetween
                                    : WrapAlignment.end,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (canSign) signButton,
                                  openAction,
                                ],
                              ),
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: metricsRow),
                          SizedBox(width: isDesktop ? 20 : 12),
                          if (canSign) ...[
                            signButton,
                            SizedBox(width: isDesktop ? 10 : 8),
                          ],
                          openAction,
                        ],
                      );
                    },
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Belum ada laporan mingguan (Tap untuk buka)',
                          style: TextStyle(
                            fontSize: 12,
                            color: semantic.textSecondary,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Menunggu Periode',
                        style: TextStyle(
                          fontSize: 11,
                          color: semantic.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricItem(
    String label,
    String value,
    Color color, {
    bool bold = false,
    bool isDesktop = false,
  }) {
    final semantic = context.semantic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: isDesktop ? 12 : 11,
            color: semantic.textSecondary,
          ),
        ),
        SizedBox(height: isDesktop ? 4 : 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: isDesktop ? 16 : 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
