import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/models/kegiatan_model.dart';
import 'package:tata_saka_app/models/weekly_report_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/screens/buat_laporan_mingguan_screen.dart';
import 'package:tata_saka_app/screens/pdf_viewer_screen.dart';
import 'package:tata_saka_app/services/pdf_report_service.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/utils/execution_period_helper.dart';
import 'package:tata_saka_app/widgets/lembar_boq_mingguan_widget.dart';
import 'package:tata_saka_app/widgets/lembar_laporan_mingguan_widget.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class LaporanMingguanScreen extends StatefulWidget {
  final ContractModel? initialContract;
  final int initialKegiatanIndex;
  final bool isEmbedded;
  final DateTime? referenceDate;

  const LaporanMingguanScreen({
    super.key,
    this.initialContract,
    this.initialKegiatanIndex = 0,
    this.isEmbedded = false,
    this.referenceDate,
  });

  @override
  State<LaporanMingguanScreen> createState() => _LaporanMingguanScreenState();
}

class _LaporanMingguanScreenState extends State<LaporanMingguanScreen>
    with WidgetsBindingObserver {
  ContractModel? _selectedContract;
  int _selectedKegiatanIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedContract = widget.initialContract;
    _selectedKegiatanIndex = widget.initialKegiatanIndex;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  void _showPilihKegiatanSheet(
    BuildContext context,
    List<ContractModel> contracts,
  ) {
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
                    'Pilih kegiatan untuk melihat daftar periode Laporan Mingguan',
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 6,
                            ),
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
                            final kegModel = KegiatanModel.fromJson(
                              kegMap,
                              fallbackContract: contract,
                            );
                            final period =
                                ExecutionPeriodHelper.resolveExecutionPeriod(
                              kegMap,
                              contract: contract,
                            );
                            final isSelected =
                                (_selectedContract?.id == contract.id &&
                                    _selectedKegiatanIndex == kIdx);

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 2,
                              ),
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: isSelected
                                    ? cs.primary
                                    : cs.primaryContainer,
                                child: Icon(
                                  Icons.assignment_outlined,
                                  size: 18,
                                  color: isSelected
                                      ? cs.onPrimary
                                      : cs.primary,
                                ),
                              ),
                              title: Text(
                                kegModel.namaKegiatan.isNotEmpty
                                    ? kegModel.namaKegiatan
                                    : 'Kegiatan ${kIdx + 1}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? cs.primary
                                      : cs.onSurface,
                                ),
                              ),
                              subtitle: Text(
                                '${period.startFormatted.isNotEmpty ? "${period.startFormatted} - ${period.endFormatted}" : "Jadwal belum diset"} • ${kegModel.laporans.length} Lap. Harian',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: sem.textSecondary,
                                ),
                              ),
                              trailing: isSelected
                                  ? Icon(
                                      Icons.check_circle,
                                      color: cs.primary,
                                    )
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

  /// Role Dinas bersifat pemantau (tanpa hak isi/edit laporan).
  bool _isDinasViewer() {
    try {
      return Provider.of<UserProfileProvider>(context, listen: false).isDinas;
    } catch (_) {
      return false;
    }
  }

  /// Menyusun objek WeeklyReportModel sinkron untuk kebutuhan pratinjau / PDF
  /// dari data periode mingguan terpilih.
  WeeklyReportModel _buildEffectiveReport(
    WeeklyPeriodSummary item,
    ContractModel contract,
    Map<String, dynamic> kegMap,
    List<WeeklyPeriodSummary> allWeeks,
  ) {
    final kegModel = KegiatanModel.fromJson(kegMap, fallbackContract: contract);
    final saved = item.savedReport;

    final tabelRows = allWeeks.map((w) {
      final wRange = ExecutionPeriodHelper.calcWeekRange(
        w.mingguKe,
        w.startDate != null ? allWeeks.first.startDate : null,
        allWeeks.fold<int>(0, (sum, e) => sum + e.daysCount),
      );
      String docStatus = 'Kontrak';
      if (w.savedReport != null) {
        final match = w.savedReport!.tabelMingguan.where((tr) => tr.mingguKe == w.mingguKe);
        if (match.isNotEmpty) {
          docStatus = match.first.status == 'Adendum' ? 'Adendum' : 'Kontrak';
        }
      }
      final hasSaved = w.hasSavedReport;
      final hasReal = w.realisasiSdMingguIniPersen > 0;
      return WeeklyTableRow(
        status: docStatus,
        mingguKe: w.mingguKe,
        tglMulai: wRange.tglMulaiSlash,
        tglSelesai: wRange.tglSelesaiSlash,
        rencana: hasSaved ? w.rencanaPersen : null,
        realisasi: (hasSaved || hasReal) ? w.realisasiSdMingguIniPersen : null,
      );
    }).toList();

    final kegNilai = kegModel.nilaiKontrak.trim();
    final nilaiDisplay =
        kegNilai.isNotEmpty ? kegNilai : contract.nilaiKontrak;
    final noKontrak = kegModel.noSuratPesanan.isNotEmpty
        ? kegModel.noSuratPesanan
        : (contract.nomorSpk.isNotEmpty ? contract.nomorSpk : contract.nomorSpmk);
    final tglKontrak = kegModel.tglSuratPesanan.isNotEmpty
        ? kegModel.tglSuratPesanan
        : contract.tglMulaiSpk;

    return WeeklyReportModel(
      id: saved?.id ?? 'weekly-preview-m${item.mingguKe}',
      pekerjaan: kegModel.namaKegiatan.isNotEmpty
          ? kegModel.namaKegiatan
          : contract.namaKontrak,
      lokasiProyek: kegModel.lokasi,
      kontraktor: kegModel.kontraktor,
      jangkaWaktu: allWeeks.fold<int>(0, (sum, e) => sum + e.daysCount),
      nomorKontrak: noKontrak,
      tanggalKontrak: tglKontrak,
      nilaiKontrak: nilaiDisplay,
      nilaiKontrakNumeric: item.nilaiKontrakNumeric,
      tanggalSpmk: allWeeks.first.periodeAwal,
      mingguKe: item.mingguKe,
      totalMinggu: item.totalMinggu,
      periodeAwal: item.periodeAwal,
      periodeAkhir: item.periodeAkhir,
      rencanaPersen: item.rencanaPersen,
      rencanaNominal: item.rencanaNominal,
      realisasiPersen: item.realisasiSdMingguIniPersen,
      realisasiNominal: item.realisasiNominal,
      deviasiPersen: item.deviasiPersen,
      deviasiNominal: item.deviasiNominal,
      waktuTerpakai: item.waktuTerpakai,
      sisaWaktu: item.sisaWaktu,
      akhirMasaKontrak: item.akhirMasaKontrak,
      tabelMingguan: tabelRows,
      boqProgressList: item.boqResult.divisiList,
      ttdList: saved?.ttdList,
      ttdKontraktorNama: saved?.ttdKontraktorNama,
      ttdKontraktorJabatan: saved?.ttdKontraktorJabatan,
      ttdKontraktorSignature: saved?.ttdKontraktorSignature,
      ttdKontraktorTanggal: saved?.ttdKontraktorTanggal,
      ttdKonsultanNama: saved?.ttdKonsultanNama,
      ttdKonsultanJabatan: saved?.ttdKonsultanJabatan,
      ttdKonsultanSignature: saved?.ttdKonsultanSignature,
      ttdKonsultanTanggal: saved?.ttdKonsultanTanggal,
      ttdPpkNama: saved?.ttdPpkNama,
      ttdPpkJabatan: saved?.ttdPpkJabatan,
      ttdPpkSignature: saved?.ttdPpkSignature,
      ttdPpkTanggal: saved?.ttdPpkTanggal,
    );
  }

  Future<void> _openFormForWeek(
    WeeklyPeriodSummary item,
    ContractModel contract,
    Map<String, dynamic> kegMap,
    List<WeeklyPeriodSummary> allWeeks,
  ) async {
    final res = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BuatLaporanMingguanScreen(
          initialContract: contract,
          initialKegiatanIndex: _selectedKegiatanIndex,
          initialMingguKe: item.mingguKe,
          editReport: item.savedReport,
        ),
      ),
    );
    if (res == true && mounted) {
      setState(() {});
    }
  }

  void _openDetailModal(
    WeeklyPeriodSummary item,
    ContractModel contract,
    Map<String, dynamic> kegMap,
    List<WeeklyPeriodSummary> allWeeks,
  ) {
    final effectiveReport =
        _buildEffectiveReport(item, contract, kegMap, allWeeks);
    final isKonsultan = () {
      try {
        return Provider.of<UserProfileProvider>(context, listen: false)
            .isKonsultan;
      } catch (_) {
        return true;
      }
    }();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final cs = ctx.colorScheme;
        final sem = ctx.semantic;
        return Container(
          height: MediaQuery.of(ctx).size.height * 0.94,
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: cs.outline),
          ),
          child: DefaultTabController(
            length: 2,
            child: Column(
              children: [
                // Modal Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    border: Border(bottom: BorderSide(color: cs.outline)),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.date_range_outlined,
                              color: cs.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Laporan Mingguan (Minggu ${item.mingguKe})',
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
                      if (isKonsultan) ...[
                        if (ResponsiveBreakpoints.isDesktop(ctx))
                          WebActionButton(
                            label: 'Edit',
                            icon: Icons.edit_outlined,
                            variant: WebButtonVariant.secondary,
                            size: WebButtonSize.toolbar,
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openFormForWeek(
                                item,
                                contract,
                                kegMap,
                                allWeeks,
                              );
                            },
                          )
                        else
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _openFormForWeek(
                                item,
                                contract,
                                kegMap,
                                allWeeks,
                              );
                            },
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color: cs.primary,
                            ),
                            label: Text(
                              'Edit',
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
                        const SizedBox(width: 8),
                      ],
                      if (ResponsiveBreakpoints.isDesktop(ctx))
                        WebActionButton(
                          label: 'PDF',
                          icon: Icons.picture_as_pdf_outlined,
                          variant: WebButtonVariant.primary,
                          size: WebButtonSize.toolbar,
                          onPressed: () => _showExportPdfOptions(
                            effectiveReport,
                            contract,
                            kegMap,
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: () => _showExportPdfOptions(
                            effectiveReport,
                            contract,
                            kegMap,
                          ),
                          icon: Icon(
                            Icons.picture_as_pdf,
                            size: 14,
                            color: cs.onPrimary,
                          ),
                          label: Text(
                            'PDF',
                            style: TextStyle(fontSize: 12, color: cs.onPrimary),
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
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(Icons.close, color: cs.onSurface),
                        onPressed: () => Navigator.pop(ctx),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),

                TabBar(
                  labelColor: cs.primary,
                  unselectedLabelColor: sem.textSecondary,
                  indicatorColor: cs.primary,
                  dividerColor: cs.outline,
                  indicatorWeight: 2.5,
                  tabs: const [
                    Tab(text: '1. Ringkasan Mingguan'),
                    Tab(text: '2. Progress BoQ (14 Kolom)'),
                  ],
                ),

                Expanded(
                  child: TabBarView(
                    children: [
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: LembarLaporanMingguanWidget(
                            report: effectiveReport,
                            onDownloadPdf: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PdfViewerScreen(
                                    title:
                                        'Ringkasan Mingguan - Minggu ${item.mingguKe}',
                                    fileName:
                                        'Ringkasan_Mingguan_Minggu_${item.mingguKe}.pdf',
                                    buildPdf: () =>
                                        PdfReportService.generateLaporanMingguanPdf(
                                      report: effectiveReport,
                                      kegiatan: kegMap,
                                      contract: contract,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: LembarBoqMingguanWidget(
                            report: effectiveReport,
                            kegiatan: kegMap,
                            onDownloadPdf: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PdfViewerScreen(
                                    title: 'BoQ Mingguan - Minggu ${item.mingguKe}',
                                    fileName:
                                        'Lembar_BoQ_Mingguan_Minggu_${item.mingguKe}.pdf',
                                    pageFormat: PdfPageFormat.a4.landscape,
                                    buildPdf: () =>
                                        PdfReportService.generateLembarBoqMingguanPdf(
                                      report: effectiveReport,
                                      kegiatan: kegMap,
                                      contract: contract,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showExportPdfOptions(
    WeeklyReportModel report,
    ContractModel contract,
    Map<String, dynamic> kegMap,
  ) {
    final colorScheme = context.colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        side: BorderSide(color: colorScheme.outline),
      ),
      builder: (ctx) {
        final cs = ctx.colorScheme;
        final sem = ctx.semantic;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pilih Format Dokumen PDF Mingguan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cs.primaryContainer,
                    child: Icon(Icons.summarize_outlined, color: cs.primary),
                  ),
                  title: Text(
                    'Ringkasan Kegiatan Mingguan (Standar PU)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: cs.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Berisi bobot rencana, realisasi, deviasi, dan jadwal 13 minggu',
                    style: TextStyle(fontSize: 12, color: sem.textSecondary),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PdfViewerScreen(
                          title: 'Ringkasan Mingguan - Minggu ${report.mingguKe}',
                          fileName:
                              'Ringkasan_Mingguan_Minggu_${report.mingguKe}.pdf',
                          buildPdf: () =>
                              PdfReportService.generateLaporanMingguanPdf(
                            report: report,
                            kegiatan: kegMap,
                            contract: contract,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                Divider(height: 8, color: cs.outline),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: sem.successContainer,
                    child: Icon(Icons.table_chart_outlined, color: sem.success),
                  ),
                  title: Text(
                    'Lembar Progress BoQ 14 Kolom (Landscape)',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: cs.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Rincian volume & bobot minggu lalu, minggu ini, s/d minggu ini, dan sisa',
                    style: TextStyle(fontSize: 12, color: sem.textSecondary),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PdfViewerScreen(
                          title: 'BoQ Mingguan - Minggu ${report.mingguKe}',
                          fileName:
                              'Lembar_BoQ_Mingguan_Minggu_${report.mingguKe}.pdf',
                          pageFormat: PdfPageFormat.a4.landscape,
                          buildPdf: () =>
                              PdfReportService.generateLembarBoqMingguanPdf(
                            report: report,
                            kegiatan: kegMap,
                            contract: contract,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final contractProvider = Provider.of<ContractProvider>(context);
    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context, listen: false);
    } catch (_) {
      userProf = null;
    }

    List<ContractModel> contracts = contractProvider.contracts;
    if (userProf != null && userProf.isDinas) {
      contracts = contracts.where((c) {
        return c.isOwnedByDinas(
          dinasUserUid: userProf!.uid,
          companyOrAgency: userProf.companyOrAgency,
          userFullName: userProf.namaLengkap,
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
          title: 'Laporan Mingguan',
          activeMenu: 'laporan_mingguan',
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
          title: const Text('Laporan Mingguan'),
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSurface,
          surfaceTintColor: Colors.transparent,
          shape: Border(bottom: BorderSide(color: colorScheme.outline)),
          elevation: 0,
        ),
        body: emptyBody,
      );
    }

    // Selalu sinkronkan dengan instansi kontrak terbaru dari ContractProvider
    if (_selectedContract != null) {
      _selectedContract = contracts.firstWhere(
        (c) => c.id == _selectedContract!.id,
        orElse: () => contracts.first,
      );
    } else {
      _selectedContract = contracts.first;
    }
    if (_selectedKegiatanIndex >= _selectedContract!.kegiatans.length) {
      _selectedKegiatanIndex = 0;
    }

    if (_selectedContract!.kegiatans.isEmpty) {
      final noKegBody = Center(
        child: Text(
          'Kontrak terpilih belum memiliki kegiatan.',
          style: TextStyle(color: semantic.textSecondary),
        ),
      );
      if (widget.isEmbedded) return noKegBody;
      if (isDesktop) {
        return WebDashboardLayout(
          title: 'Laporan Mingguan',
          activeMenu: 'laporan_mingguan',
          showBackButton: true,
          child: noKegBody,
        );
      }
      return Scaffold(
        backgroundColor: colorScheme.surfaceContainerLowest,
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
            onPressed: () => goBackOrParent(context, '/laporan'),
          ),
          title: const Text('Laporan Mingguan'),
          backgroundColor: colorScheme.surface,
          foregroundColor: colorScheme.onSurface,
          surfaceTintColor: Colors.transparent,
          shape: Border(bottom: BorderSide(color: colorScheme.outline)),
          elevation: 0,
        ),
        body: noKegBody,
      );
    }

    final kegMap = _selectedContract!.kegiatans[_selectedKegiatanIndex];
    final kegModel =
        KegiatanModel.fromJson(kegMap, fallbackContract: _selectedContract!);
    final period = ExecutionPeriodHelper.resolveExecutionPeriod(
      kegMap,
      contract: _selectedContract!,
    );
    final weeklyPeriods = ExecutionPeriodHelper.generateWeeklyPeriods(
      contract: _selectedContract!,
      kegMap: kegMap,
      referenceDate: widget.referenceDate,
    );

    final headerActions = [
      IconButton(
        tooltip: 'Ganti Kegiatan',
        icon: Icon(
          Icons.swap_horiz,
          color: colorScheme.primary,
        ),
        onPressed: () => _showPilihKegiatanSheet(context, contracts),
      ),
    ];

    final mainBody = CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Project Selector & Schedule Info Card
                _buildKegiatanSelectorCard(kegModel, period, contracts),
                const SizedBox(height: 16),

                // Section Header
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daftar Periode Mingguan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${weeklyPeriods.length} Minggu Pelaksanaan (${period.durationDays} Hari Kalender)',
                          style: TextStyle(
                            fontSize: 12,
                            color: semantic.textSecondary,
                          ),
                        ),
                      ],
                    ),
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
                        'Otomatis Realisasi Harian',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // List of Week Cards (lazy/virtualized)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
          sliver: SliverList.separated(
            itemCount: weeklyPeriods.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = weeklyPeriods[index];
              return _buildWeekCard(
                item,
                _selectedContract!,
                kegMap,
                weeklyPeriods,
              );
            },
          ),
        ),
      ],
    );

    if (widget.isEmbedded) {
      return mainBody;
    }

    if (isDesktop) {
      return WebDashboardLayout(
        title: 'Laporan Mingguan',
        activeMenu: 'laporan_mingguan',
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
          'Laporan Mingguan',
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

  Widget _buildKegiatanSelectorCard(
    KegiatanModel kegModel,
    ExecutionPeriod period,
    List<ContractModel> contracts,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final periodStr = period.startFormatted.isNotEmpty
        ? '${period.startFormatted} s/d ${period.endFormatted}'
        : 'Jadwal pelaksanaan belum ditetapkan';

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
                          : 'Kegiatan',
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                    Text(
                      'Pelaksana Kontraktor',
                      style: TextStyle(fontSize: 11, color: semantic.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      kegModel.kontraktor.isNotEmpty ? kegModel.kontraktor : '-',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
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
                    Text(
                      'Nilai Kontrak',
                      style: TextStyle(fontSize: 11, color: semantic.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      kegModel.nilaiKontrak.isNotEmpty
                          ? kegModel.nilaiKontrak
                          : _selectedContract!.nilaiKontrak,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: semantic.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colorScheme.outline),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.date_range_outlined,
                  size: 14,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Periode Pelaksanaan: $periodStr (${period.durationDays} hari)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekCard(
    WeeklyPeriodSummary item,
    ContractModel contract,
    Map<String, dynamic> kegMap,
    List<WeeklyPeriodSummary> allWeeks,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    final Color statusBgColor;
    final Color statusTextColor;
    final Color statusBorderColor;
    final IconData statusIcon;

    switch (item.status) {
      case WeeklyPeriodStatus.completed:
        statusBgColor = semantic.successContainer;
        statusTextColor = semantic.success;
        statusBorderColor = semantic.success.withValues(alpha: 0.45);
        statusIcon = Icons.check_circle_outline;
        break;
      case WeeklyPeriodStatus.onProgress:
        statusBgColor = semantic.warningContainer;
        statusTextColor = semantic.warning;
        statusBorderColor = semantic.warning.withValues(alpha: 0.45);
        statusIcon = Icons.timelapse;
        break;
      case WeeklyPeriodStatus.upcoming:
        statusBgColor = semantic.surfaceVariant;
        statusTextColor = semantic.textSecondary;
        statusBorderColor = colorScheme.outline;
        statusIcon = Icons.schedule;
        break;
    }

    final isHighlighted = item.status != WeeklyPeriodStatus.upcoming;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.status == WeeklyPeriodStatus.onProgress
              ? semantic.warning.withValues(alpha: 0.55)
              : colorScheme.outline,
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
            // Dinas hanya boleh melihat: selalu buka pratinjau, bukan form
            // pengisian laporan mingguan.
            if (item.hasSavedReport || _isDinasViewer()) {
              _openDetailModal(item, contract, kegMap, allWeeks);
            } else {
              _openFormForWeek(item, contract, kegMap, allWeeks);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Week Badge & Title + Status Chip
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isHighlighted
                                  ? colorScheme.primaryContainer
                                  : semantic.surfaceVariant,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(
                              child: Text(
                                'M${item.mingguKe}',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: isHighlighted
                                      ? colorScheme.primary
                                      : semantic.textSecondary,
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
                                  'Minggu ${item.mingguKe}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  item.statusDetail,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: semantic.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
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
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: statusBorderColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 13, color: statusTextColor),
                          const SizedBox(width: 4),
                          Text(
                            item.statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: statusTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Periode Tanggal
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: semantic.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.periodeAwal.isNotEmpty
                            ? '${item.periodeAwal} - ${item.periodeAkhir} (${item.daysCount} hari)'
                            : item.periodeFormatted,
                        style: TextStyle(
                          fontSize: 12.5,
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

                // Metrics & Action Buttons
                if (ResponsiveBreakpoints.isDesktop(context))
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 680;
                      final metricsRow = Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildMetricItem(
                              'Rencana',
                              item.hasSavedReport
                                  ? '${item.rencanaPersen.toStringAsFixed(2)}%'
                                  : '-',
                              colorScheme.onSurface,
                              isDesktop: true,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildMetricItem(
                              'Realisasi',
                              '${item.realisasiSdMingguIniPersen.toStringAsFixed(2)}%',
                              colorScheme.primary,
                              bold: true,
                              isDesktop: true,
                              subText: item.realisasiMingguIniPersen > 0
                                  ? '+${item.realisasiMingguIniPersen.toStringAsFixed(2)}% mgg ini'
                                  : null,
                            ),
                          ),
                          if (item.hasSavedReport ||
                              item.realisasiSdMingguIniPersen > 0) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildMetricItem(
                                'Deviasi',
                                '${item.deviasiPersen >= 0 ? '+' : ''}${item.deviasiPersen.toStringAsFixed(2)}%',
                                item.deviasiPersen >= 0
                                    ? semantic.success
                                    : semantic.danger,
                                bold: true,
                                isDesktop: true,
                              ),
                            ),
                          ],
                        ],
                      );

                      final VoidCallback primaryTap =
                          (item.hasSavedReport || _isDinasViewer())
                              ? () => _openDetailModal(
                                    item,
                                    contract,
                                    kegMap,
                                    allWeeks,
                                  )
                              : () => _openFormForWeek(
                                    item,
                                    contract,
                                    kegMap,
                                    allWeeks,
                                  );

                      final List<Widget> actionButtons = item.hasSavedReport
                          ? [
                              // Dinas bersifat pemantau: tanpa tombol Edit.
                              if (!_isDinasViewer())
                                WebActionButton(
                                  label: 'Edit',
                                  icon: Icons.edit_outlined,
                                  variant: WebButtonVariant.secondary,
                                  size: WebButtonSize.card,
                                  onPressed: () => _openFormForWeek(
                                    item,
                                    contract,
                                    kegMap,
                                    allWeeks,
                                  ),
                                ),
                              WebActionButton(
                                label: 'Buka Laporan',
                                icon: Icons.open_in_new_rounded,
                                variant: WebButtonVariant.primary,
                                size: WebButtonSize.card,
                                onPressed: primaryTap,
                              ),
                            ]
                          : [
                              if (item.hasDailyReportsInWeek ||
                                  item.realisasiMingguIniPersen > 0)
                                WebActionButton(
                                  label: 'Lihat BOQ',
                                  icon: Icons.table_chart_outlined,
                                  variant: WebButtonVariant.secondary,
                                  size: WebButtonSize.card,
                                  onPressed: () => _openDetailModal(
                                    item,
                                    contract,
                                    kegMap,
                                    allWeeks,
                                  ),
                                ),
                              WebActionButton(
                                label: _isDinasViewer()
                                    ? 'Buka Laporan'
                                    : 'Buat Laporan',
                                icon: _isDinasViewer()
                                    ? Icons.open_in_new_rounded
                                    : Icons.note_add_outlined,
                                variant: WebButtonVariant.primary,
                                size: WebButtonSize.card,
                                onPressed: primaryTap,
                              ),
                            ];

                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            metricsRow,
                            const SizedBox(height: 14),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                alignment: WrapAlignment.end,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: actionButtons,
                              ),
                            ),
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: metricsRow),
                          const SizedBox(width: 20),
                          for (int i = 0; i < actionButtons.length; i++) ...[
                            if (i > 0) const SizedBox(width: 10),
                            actionButtons[i],
                          ],
                        ],
                      );
                    },
                  )
                else ...[
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricItem(
                          'Rencana',
                          item.hasSavedReport
                              ? '${item.rencanaPersen.toStringAsFixed(2)}%'
                              : '-',
                          colorScheme.onSurface,
                        ),
                      ),
                      Expanded(
                        child: _buildMetricItem(
                          'Realisasi',
                          '${item.realisasiSdMingguIniPersen.toStringAsFixed(2)}%',
                          colorScheme.primary,
                          bold: true,
                          subText: item.realisasiMingguIniPersen > 0
                              ? '+${item.realisasiMingguIniPersen.toStringAsFixed(2)}% mgg ini'
                              : null,
                        ),
                      ),
                      if (item.hasSavedReport ||
                          item.realisasiSdMingguIniPersen > 0)
                        Expanded(
                          child: _buildMetricItem(
                            'Deviasi',
                            '${item.deviasiPersen >= 0 ? '+' : ''}${item.deviasiPersen.toStringAsFixed(2)}%',
                            item.deviasiPersen >= 0
                                ? semantic.success
                                : semantic.danger,
                            bold: true,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: item.hasSavedReport
                        ? Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              // Dinas bersifat pemantau: tanpa tombol Edit.
                              if (!_isDinasViewer())
                                OutlinedButton(
                                  onPressed: () => _openFormForWeek(
                                      item, contract, kegMap, allWeeks),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                        color: colorScheme.primary),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    'Edit',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ),
                              Row(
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
                              ),
                            ],
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (item.hasDailyReportsInWeek ||
                                  item.realisasiMingguIniPersen > 0)
                                OutlinedButton(
                                  onPressed: () => _openDetailModal(
                                      item, contract, kegMap, allWeeks),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                        color: colorScheme.outline),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    'Lihat BOQ',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Buat Laporan',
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
                              ),
                            ],
                          ),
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
    String? subText,
    bool isDesktop = false,
  }) {
    final semantic = context.semantic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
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
            style: TextStyle(
              fontSize: isDesktop ? 16 : 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ),
        ),
        if (subText != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              subText,
              style: TextStyle(
                fontSize: isDesktop ? 11 : 9.5,
                fontWeight: FontWeight.w600,
                color: semantic.success,
              ),
            ),
          ),
      ],
    );
  }
}
