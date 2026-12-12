import 'package:flutter/material.dart';
import 'package:tata_saka_app/utils/image_memory_cache.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/models/weekly_report_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/screens/buat_laporan_screen.dart';
import 'package:tata_saka_app/utils/daily_report_personil_helper.dart';
import 'package:tata_saka_app/utils/plat_nomor_util.dart';
import 'package:tata_saka_app/utils/progress_calculator.dart';
import 'package:pdf/pdf.dart';
import 'package:tata_saka_app/screens/pdf_viewer_screen.dart';
import 'package:tata_saka_app/services/pdf_report_service.dart';
import 'package:tata_saka_app/widgets/horizontal_drag_scroll_area.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class DetailDataLaporanScreen extends StatefulWidget {
  final ContractModel contract;
  final int kegiatanIndex;
  final int initialTab; // 0 for Harian, 1 for Mingguan

  const DetailDataLaporanScreen({
    super.key,
    required this.contract,
    this.kegiatanIndex = 0,
    this.initialTab = 0,
  });

  @override
  State<DetailDataLaporanScreen> createState() => _DetailDataLaporanScreenState();
}

class _DetailDataLaporanScreenState extends State<DetailDataLaporanScreen> {
  late int _currentKegiatanIndex;
  late DateTime _selectedDate;
  late DateTime _currentWeekMonday;

  static const List<String> _namaBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _namaHariSingkat = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _namaHariPanjang = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  @override
  void initState() {
    super.initState();
    _currentKegiatanIndex = widget.kegiatanIndex;

    // Check if contract has existing reports to set initial selected date
    DateTime initialDate = DateTime.now();
    if (widget.contract.kegiatans.isNotEmpty &&
        _currentKegiatanIndex < widget.contract.kegiatans.length) {
      final keg = widget.contract.kegiatans[_currentKegiatanIndex];
      final List<dynamic> reports = (keg['laporans'] as List<dynamic>?) ?? [];
      if (reports.isNotEmpty) {
        DateTime? latestDate;
        for (final r in reports) {
          final dStr = r['tanggal']?.toString() ?? r['createdAt']?.toString();
          if (dStr != null) {
            final p = DateTime.tryParse(dStr);
            if (p != null) {
              if (latestDate == null || p.isAfter(latestDate)) {
                latestDate = p;
              }
            }
          }
        }
        if (latestDate != null) {
          initialDate = latestDate;
        }
      }
    }

    _selectedDate = DateTime(initialDate.year, initialDate.month, initialDate.day);
    _currentWeekMonday = _getMondayOfWeek(_selectedDate);
  }

  void _initSampleReportIfEmpty() {
    return; // Dikosongkan agar tidak memaksa data dummy laporan harian.
  }

  void _unusedLegacySampleReport() {
    final keg = _currentKegiatan;
    if (keg == null) return;

    List<dynamic> reports = keg['laporans'] ?? [];
    final bool needsUpdate = false;
    if (needsUpdate) {
      // Seed sample report matching the physical document of Buku Harian Standar
      final sample = {
        'id': 'sample-oct4',
        'tanggal': '2026-10-04',
        'tanggalFormatted': 'Minggu, 04 Oktober 2026',
        'namaKontrak': widget.contract.namaKontrak,
        'namaKegiatan': keg['namaKegiatan'] ?? widget.contract.namaKontrak,
        'lokasi': keg['lokasi'] ?? 'Kab. Purbalingga',
        'lokasiSta': keg['lokasi'] ?? 'Kab. Purbalingga',
        'sumberDana': widget.contract.sumberDana,
        'kontraktor': keg['kontraktor'] ?? 'CV. LANGGENG',

        // A. PEKERJAAN DENGAN SATU KESATUAN SUMBER DAYA (MATERIAL, ALAT, PERSONIL)
        'pekerjaanList': [
          {
            'no': '1',
            'jenis': 'Pekerjaan Galian Tanah untuk Saluran',
            'volume': '35 mÂ³',
            'lokasi': 'STA 0+150 - 0+300',
            'materials': [],
            'peralatans': [
              {
                'no': '1.1',
                'jenis': 'Excavator Mini PC 50',
                'cacahAktif': '1 Unit',
                'jumlah': '1 Unit',
                'noRusak': '-',
                'jenisRusak': '-',
                'kode': '-',
                'rusak': '-',
              },
            ],
            'personils': [
              {'no': '1.1', 'role': 'Pelaksana', 'cacah': '1', 'lokasi': 'STA 0+150'},
              {'no': '1.2', 'role': 'Pekerja Galian', 'cacah': '4', 'lokasi': 'STA 0+150'},
            ],
          },
          {
            'no': '2',
            'jenis': 'Pemasangan U-Ditch Precast 40x40',
            'volume': '20 Unit',
            'lokasi': 'STA 0+150 - 0+170',
            'materials': [
              {
                'no': '2.1',
                'jenis': 'U-Ditch Precast 40x40 cm',
                'volume': '20 Buah',
                'lokasiAwal': 'Basecamp',
                'lokasiTujuan': 'STA 0+150',
              },
              {
                'no': '2.2',
                'jenis': 'Pasir Urug / Pasang',
                'volume': '4 mÂ³',
                'lokasiAwal': 'Quarry',
                'lokasiTujuan': 'STA 0+150',
              },
            ],
            'peralatans': [
              {
                'no': '2.1',
                'jenis': 'Dump Truck 5 Ton',
                'cacahAktif': '1 Unit',
                'jumlah': '1 Unit',
                'noRusak': '1',
                'jenisRusak': 'Dump Truck',
                'kode': 'DT-02',
                'rusak': 'Hidrolik Bocor',
              },
            ],
            'personils': [
              {'no': '2.1', 'role': 'Kepala Tukang Precast', 'cacah': '1', 'lokasi': 'STA 0+150'},
              {'no': '2.2', 'role': 'Tukang Pasang', 'cacah': '4', 'lokasi': 'STA 0+150'},
              {'no': '2.3', 'role': 'Pekerja Bantu', 'cacah': '4', 'lokasi': 'STA 0+150'},
            ],
          },
        ],

        // B. MATERIAL DIGUNAKAN
        'materialList': [
          {
            'no': '1',
            'jenis': 'U-Ditch Precast 40x40 cm',
            'volume': '20 Buah',
            'lokasiAwal': 'Basecamp',
            'lokasiTujuan': 'STA 0+150',
          },
          {
            'no': '2',
            'jenis': 'Pasir Urug / Pasang',
            'volume': '4 mÂ³',
            'lokasiAwal': 'Quarry',
            'lokasiTujuan': 'STA 0+150',
          },
        ],

        // C. JENIS PERALATAN YANG DIGUNAKAN
        'peralatanList': [
          {
            'no': '1',
            'jenis': 'Excavator Mini PC 50',
            'cacahAktif': '1 Unit',
            'jumlah': '1 Unit',
            'noRusak': '-',
            'jenisRusak': '-',
            'kode': '-',
            'rusak': '-',
          },
          {
            'no': '2',
            'jenis': 'Dump Truck 5 Ton',
            'cacahAktif': '1 Unit',
            'jumlah': '1 Unit',
            'noRusak': '1',
            'jenisRusak': 'Dump Truck',
            'kode': 'DT-02',
            'rusak': 'Hidrolik Bocor',
          },
        ],

        // D. PERSONAL PROYEK PENGAWAS DAN KONTRAKTOR
        'personilList': [
          {'no': '1', 'role': 'Pengawas DPU', 'cacah': '1', 'lokasi': 'Ruas Jalan'},
          {'no': '2', 'role': 'Konsultan Pengawas', 'cacah': '2', 'lokasi': 'STA 0+150'},
          {'no': '3', 'role': 'Pelaksana', 'cacah': '1', 'lokasi': 'STA 0+150'},
          {'no': '4', 'role': 'Logistik', 'cacah': '1', 'lokasi': 'Basecamp'},
          {'no': '5', 'role': 'Kepala Tukang', 'cacah': '1', 'lokasi': 'STA 0+150'},
          {'no': '6', 'role': 'Tukang', 'cacah': '4', 'lokasi': 'STA 0+150'},
          {'no': '7', 'role': 'Pekerja', 'cacah': '8', 'lokasi': 'STA 0+150'},
        ],

        // E. CUACA/BENCANA/KEJADIAN PENGHAMBAT PEKERJAAN
        'cuacaKejadianList': [
          {'no': '1', 'jenisKejadian': 'Hujan Lebat', 'cuaca': 'Hujan Lebat', 'jenis': 'Hujan Lebat', 'jam': '-', 'lokasi': '-', 'tanggungJawab': 'Tidak', 'akibat': '-'},
          {'no': '2', 'jenisKejadian': 'Pekerjaan Tertunda', 'cuaca': 'Gerimis', 'jenis': 'Gerimis', 'jam': '14:00 - 15:00', 'lokasi': 'STA 0+150', 'tanggungJawab': 'Tidak', 'akibat': 'Pekerjaan dihentikan sementara'},
          {'no': '3', 'jenisKejadian': 'Genangan Air', 'cuaca': 'Hujan', 'jenis': 'Banjir / genangan air', 'jam': '-', 'lokasi': '-', 'tanggungJawab': 'Tidak', 'akibat': '-'},
          {'no': '4', 'jenisKejadian': 'Longsor', 'cuaca': 'Hujan Lebat', 'jenis': 'Longsor', 'jam': '-', 'lokasi': '-', 'tanggungJawab': 'Tidak', 'akibat': '-'},
        ],

        // F. INSTRUKSI DAN SARAN-SARAN
        'instruksiList': [
          {
            'no': '1',
            'pihak': 'Kontraktor Pelaksana (CV. Langgeng)',
            'uraian': 'Lanjutkan pekerjaan galian tanah dan rapikan buangan material di bahu jalan sebelum malam.',
          },
          {
            'no': '2',
            'pihak': 'Petugas Teknis Dinas PU',
            'uraian': 'Pemasangan precast harus memperhatikan kemiringan elevasi saluran agar air mengalir lancar.',
          },
          {
            'no': '3',
            'pihak': 'Konsultan Supervisi (CV. Tata Saka Consultant)',
            'uraian': 'Pekerjaan pemasangan U-Ditch disetujui, pastikan pemadatan dasar pasir urug.',
          },
        ],

        // Custom Fields
        'customFields': [
          {
            'nama': 'Catatan Khusus K3',
            'isi': 'Seluruh pekerja wajib memakai helm dan rompi keselamatan saat alat berat excavator beroperasi.',
          },
        ],

        // Dokumen Rekapitulasi Aspal (Sample Multi-Halaman)
        'hasRekapSuhuLapangan': true,
        'rekapSuhuLapanganList': [
          {
            'no': '1',
            'nomorKendaraan': 'R 1234 AB',
            'jamDatang': '08:30',
            'suhuDatang': '150Â°C',
            'suhu': '145Â°C',
            'jamMulaiTuang': '08:45',
            'jamSelesaiTuang': '09:15',
            'suhuPemadatanAkhir': '95Â°C',
            'jamPulang': '09:20',
          },
          {
            'no': '2',
            'nomorKendaraan': 'R 5678 CD',
            'jamDatang': '09:10',
            'suhuDatang': '148Â°C',
            'suhu': '142Â°C',
            'jamMulaiTuang': '09:20',
            'jamSelesaiTuang': '09:50',
            'suhuPemadatanAkhir': '92Â°C',
            'jamPulang': '09:55',
          },
        ],
        'hasRekapSuhuAmp': true,
        'rekapSuhuAmpList': [
          {
            'no': '1',
            'nomorKendaraan': 'R 1234 AB',
            'jamPergi': '07:30',
            'suhuAmp': '160Â°C',
            'jamPulang': '10:00',
          },
          {
            'no': '2',
            'nomorKendaraan': 'R 5678 CD',
            'jamPergi': '08:15',
            'suhuAmp': '158Â°C',
            'jamPulang': '10:45',
          },
        ],
        'hasRekapTonaseAspal': true,
        'rekapTonaseAspalList': [
          {
            'no': '1',
            'nomorKendaraan': 'R 1234 AB',
            'tonaseTiket': '10',
            'jumlahKumulatif': '10',
          },
          {
            'no': '2',
            'nomorKendaraan': 'R 1234 AC',
            'tonaseTiket': '10',
            'jumlahKumulatif': '20',
          },
        ],

        'cuaca': 'Gerimis',
        'temuan': 'Pekerjaan Galian Tanah untuk Saluran (35 mÂ³), Pemasangan U-Ditch Precast 40x40 (20 Unit)',
        'instruksi': 'Lanjutkan pekerjaan galian tanah dan rapikan buangan material di bahu jalan.',
        'rekomendasi': 'CV. Tata Saka Consultant: Pemasangan U-Ditch disetujui, pastikan pemadatan dasar pasir.',
        'auditor': 'CV. Tata Saka Consultant',
        'status': 'Terverifikasi',
        'fotoCount': 2,
        'fotoList': ['Foto Galian STA 0+150', 'Foto Pemasangan U-Ditch'],
        'createdAt': DateTime(2026, 10, 4, 15, 30).toIso8601String(),
      };
      reports = [sample];
      keg['laporans'] = reports;
      widget.contract.kegiatans[_currentKegiatanIndex] = keg;

      widgetsBindingInstance();
    }
  }

  void widgetsBindingInstance() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<ContractProvider>(context, listen: false).updateContract(widget.contract);
      }
    });
  }

  DateTime _getMondayOfWeek(DateTime d) {
    return DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatDateKey(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  bool _matchReportDate(dynamic r, DateTime targetDate) {
    if (r == null) return false;
    final targetKey = _formatDateKey(targetDate);
    final String? rawDate = r['tanggal'] != null ? r['tanggal'].toString().trim() : null;
    if (rawDate != null && rawDate.isNotEmpty) {
      if (rawDate == targetKey || rawDate.startsWith(targetKey)) {
        return true;
      }
      final parsed = DateTime.tryParse(rawDate) ??
          WeeklyReportModel.parseIndonesianDate(rawDate);
      if (parsed != null && _isSameDay(parsed, targetDate)) {
        return true;
      }
    }
    final String? formatted = r['tanggalFormatted'] != null ? r['tanggalFormatted'].toString().trim() : null;
    if (formatted != null && formatted.isNotEmpty) {
      final parsed = WeeklyReportModel.parseIndonesianDate(formatted);
      if (parsed != null && _isSameDay(parsed, targetDate)) {
        return true;
      }
    }
    final String? createdAt = r['createdAt'] != null ? r['createdAt'].toString().trim() : null;
    if (createdAt != null && createdAt.isNotEmpty) {
      final parsed = DateTime.tryParse(createdAt) ??
          WeeklyReportModel.parseIndonesianDate(createdAt);
      if (parsed != null && _isSameDay(parsed, targetDate)) {
        return true;
      }
    }
    return false;
  }

  List<Map<String, dynamic>> _getReportsForDate(DateTime d) {
    final keg = _currentKegiatan;
    if (keg == null) return [];
    final rawReports = keg['laporans'] as List<dynamic>? ?? [];
    return rawReports
        .where((r) => _matchReportDate(r, d))
        .map((r) => Map<String, dynamic>.from(r))
        .toList();
  }

  bool _hasReportOnDate(DateTime d) {
    return _getReportsForDate(d).isNotEmpty;
  }

  void _goToPreviousWeek() {
    setState(() {
      _currentWeekMonday = _currentWeekMonday.subtract(const Duration(days: 7));
      _selectedDate = _selectedDate.subtract(const Duration(days: 7));
    });
  }

  void _goToNextWeek() {
    setState(() {
      _currentWeekMonday = _currentWeekMonday.add(const Duration(days: 7));
      _selectedDate = _selectedDate.add(const Duration(days: 7));
    });
  }

  ContractModel get _liveContract {
    try {
      final contractProvider = Provider.of<ContractProvider>(context, listen: false);
      return contractProvider.contracts.firstWhere(
        (c) => c.id == widget.contract.id,
        orElse: () => widget.contract,
      );
    } catch (_) {
      return widget.contract;
    }
  }

  Map<String, dynamic>? get _currentKegiatan {
    final live = _liveContract;
    if (live.kegiatans.isNotEmpty &&
        _currentKegiatanIndex < live.kegiatans.length) {
      return live.kegiatans[_currentKegiatanIndex];
    }
    return null;
  }

  Future<void> _editReport(Map<String, dynamic> report) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BuatLaporanScreen(
          initialContract: _liveContract,
          initialKegiatanIndex: _currentKegiatanIndex,
          initialDate: _selectedDate,
          editReport: report,
        ),
      ),
    );
    if (result == true && mounted) {
      setState(() {});
    }
  }

  void _confirmDeleteReport(String reportId) {
    showDialog(
      context: context,
      builder: (ctx) {
        final cs = ctx.colorScheme;
        final sem = ctx.semantic;
        return AlertDialog(
          backgroundColor: cs.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.outline),
          ),
          title: Text(
            'Hapus Laporan',
            style: TextStyle(fontWeight: FontWeight.bold, color: cs.onSurface),
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus dokumen laporan ini?',
            style: TextStyle(color: sem.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: ResponsiveBreakpoints.isDesktop(ctx)
                  ? WebButtonStyles.secondary(ctx, size: WebButtonSize.dialog)
                  : null,
              child: Text(
                'Batal',
                style: TextStyle(
                  color: ResponsiveBreakpoints.isDesktop(ctx)
                      ? null
                      : sem.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ResponsiveBreakpoints.isDesktop(ctx)
                  ? WebButtonStyles.danger(ctx, size: WebButtonSize.dialog)
                  : ElevatedButton.styleFrom(
                      backgroundColor: sem.danger,
                      foregroundColor: sem.onDanger,
                    ),
              onPressed: () {
                final live = _liveContract;
                final keg = _currentKegiatan;
                if (keg != null) {
                  final List<dynamic> reports = List.from(keg['laporans'] ?? []);
                  reports.removeWhere((r) => r['id'] == reportId);
                  keg['laporans'] = reports;
                  live.kegiatans[_currentKegiatanIndex] = keg;
                  Provider.of<ContractProvider>(context, listen: false).updateContract(live);
                  try {
                    final timeline = Provider.of<TimelineProvider>(context, listen: false);
                    final kName = keg['namaKegiatan']?.toString() ?? '';
                    final kontraktor = keg['kontraktor']?.toString() ?? '';
                    final dinas = live.instansiDinas.isNotEmpty ? live.instansiDinas.first : 'DPU-PR Kab. Purbalingga';
                    timeline.logEvent(
                      actorName: UserProfileProvider.actorNameOf(context),
                      actorRole: UserProfileProvider.actorRoleOf(context),
                      actionType: 'DELETE',
                      entityType: 'LAPORAN_HARIAN',
                      contractId: live.id,
                      contractName: live.namaKontrak,
                      kegiatanName: kName,
                      kontraktorName: kontraktor,
                      dinasName: dinas,
                      title: 'Penghapusan Laporan Harian: $kName',
                      description: 'Dokumen Buku Harian Standar telah dihapus dari sistem.',
                    );
                  } catch (_) {}
                }
                Navigator.pop(ctx);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Laporan berhasil dihapus')),
                );
              },
              child: Text('Hapus', style: TextStyle(color: sem.onDanger)),
            ),
          ],
        );
      },
    );
  }

  // MODAL DETAIL LAPORAN: SEMIRIP MUNGKIN DENGAN LEMBAR DOKUMEN FISIK GAMBAR 2
  void _showDetailLaporanModal(Map<String, dynamic> report) {
    final materialList = (report['materialList'] as List<dynamic>?) ?? [];
    final peralatanList = (report['peralatanList'] as List<dynamic>?) ?? [];
    final personilList = (report['personilList'] as List<dynamic>?) ?? [];
    final cuacaKejadianList = (report['cuacaKejadianList'] as List<dynamic>?) ?? [];
    final customFields = (report['customFields'] as List<dynamic>?) ?? [];
    final fotoList = (report['fotoList'] as List<dynamic>?) ?? [];

    final String namaKegiatan = _currentKegiatan?['namaKegiatan'] ?? widget.contract.namaKontrak;
    final String lokasi = report['lokasi'] ?? _currentKegiatan?['lokasi'] ?? 'Kab. Purbalingga';
    final String dana = report['sumberDana'] ?? widget.contract.sumberDana;
    final String kontraktor = report['kontraktor'] ?? _currentKegiatan?['kontraktor'] ?? 'CV. LANGGENG';

    // Build Normalized Pekerjaan List with their own Materials, Peralatans, and Personils
    final List<Map<String, dynamic>> normalizedPekerjaanList =
        DailyReportPersonilHelper.normalizePekerjaanList(report: report);

    if (normalizedPekerjaanList.isEmpty) {
      normalizedPekerjaanList.add({
        'jenis': report['temuan']?.toString().isNotEmpty == true ? report['temuan'].toString() : 'Pekerjaan Lapangan',
        'volume': '-',
        'lokasi': lokasi,
        'materials': materialList,
        'peralatans': peralatanList,
        'personils': personilList,
      });
    }

    // Rekapitulasi Dokumen (Halaman Terpisah)
    final hasRekapSuhuLapangan = report['hasRekapSuhuLapangan'] == true &&
        (report['rekapSuhuLapanganList'] as List?)?.isNotEmpty == true;
    final rekapSuhuLapanganList = (report['rekapSuhuLapanganList'] as List<dynamic>?) ?? [];

    final hasRekapSuhuAmp = report['hasRekapSuhuAmp'] == true &&
        (report['rekapSuhuAmpList'] as List?)?.isNotEmpty == true;
    final rekapSuhuAmpList = (report['rekapSuhuAmpList'] as List<dynamic>?) ?? [];

    final hasRekapTonaseAspal = report['hasRekapTonaseAspal'] == true &&
        (report['rekapTonaseAspalList'] as List?)?.isNotEmpty == true;
    final rekapTonaseAspalList = (report['rekapTonaseAspalList'] as List<dynamic>?) ?? [];

    final hasRekapBeton = (report['hasRekapBeton'] == true || report['hasRekapitulasiBeton'] == true) &&
        (report['rekapPengecoranBetonList'] as List?)?.isNotEmpty == true;
    final rekapPengecoranBetonList = (report['rekapPengecoranBetonList'] as List<dynamic>?) ?? [];

    final bool hasDataPerjalananDt = (report['hasRekapPerjalananDt'] == true ||
            report['hasRekapitulasiAspal'] == true) ||
        (hasRekapSuhuLapangan && hasRekapSuhuAmp);

    int totalPages = 2;
    if (hasRekapSuhuLapangan) totalPages++;
    if (hasRekapSuhuAmp) totalPages++;
    if (hasRekapTonaseAspal) totalPages++;
    if (hasDataPerjalananDt) totalPages++;
    if (hasRekapBeton) totalPages++;

    int pageCounter = 2;
    final int suhuLapPage = hasRekapSuhuLapangan ? ++pageCounter : 0;
    final int suhuAmpPage = hasRekapSuhuAmp ? ++pageCounter : 0;
    final int tonasePage = hasRekapTonaseAspal ? ++pageCounter : 0;
    final int perjalananDtPage = hasDataPerjalananDt ? ++pageCounter : 0;
    final int betonPage = hasRekapBeton ? ++pageCounter : 0;

    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context, listen: false);
    } catch (_) {
      userProf = null;
    }
    final isKonsultan = userProf?.isKonsultan ?? true;

    final modalBackdropColor = context.colorScheme.surfaceContainerLowest;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: modalBackdropColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final cs = ctx.colorScheme;
        final sem = ctx.semantic;
        final isDark = ctx.isDarkMode;
        return DraggableScrollableSheet(
          initialChildSize: 0.92,
          maxChildSize: 0.98,
          minChildSize: 0.5,
          expand: false,
          builder: (_, scrollController) => Column(
            children: [
              // Top Toolbar Actions
              Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.close, color: cs.onSurface),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lembar Buku Harian Standar',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: cs.onSurface),
                          ),
                          Text(
                            totalPages > 2
                                ? '$totalPages Lembar Dokumen (Lembar Rekapan PU, Rincian, & Lampiran)'
                                : '2 Lembar Dokumen Utama',
                            style: TextStyle(fontSize: 11, color: sem.textSecondary),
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
                            _editReport(report);
                          },
                        )
                      else
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _editReport(report);
                          },
                          icon: const Icon(Icons.edit, size: 14),
                          label: const Text(
                            'Edit',
                            style: TextStyle(fontSize: 12),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: cs.primary,
                            side: BorderSide(color: cs.primary),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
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
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PdfViewerScreen(
                                title:
                                    'Buku Harian Standar - ${report['tanggalFormatted'] ?? report['tanggal'] ?? ''}',
                                fileName:
                                    'Buku_Harian_${(report['tanggalFormatted'] ?? report['tanggal'] ?? 'Laporan').toString().replaceAll(' ', '_')}.pdf',
                                pageFormat: PdfPageFormat.a4,
                                buildPdf: () =>
                                    PdfReportService.generateLaporanHarianPdf(
                                  report: report,
                                  namaKegiatan: namaKegiatan,
                                  lokasi: lokasi,
                                  dana: dana,
                                  kontraktor: kontraktor,
                                  konsultan: 'CV. TATA SAKA CONSULTANT',
                                  normalizedPekerjaanList:
                                      normalizedPekerjaanList,
                                  cuacaKejadianList: cuacaKejadianList
                                      .map((e) => Map<String, dynamic>.from(
                                          e is Map ? e : {}))
                                      .toList(),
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
                                    'Buku Harian Standar - ${report['tanggalFormatted'] ?? report['tanggal'] ?? ''}',
                                fileName:
                                    'Buku_Harian_${(report['tanggalFormatted'] ?? report['tanggal'] ?? 'Laporan').toString().replaceAll(' ', '_')}.pdf',
                                pageFormat: PdfPageFormat.a4,
                                buildPdf: () =>
                                    PdfReportService.generateLaporanHarianPdf(
                                  report: report,
                                  namaKegiatan: namaKegiatan,
                                  lokasi: lokasi,
                                  dana: dana,
                                  kontraktor: kontraktor,
                                  konsultan: 'CV. TATA SAKA CONSULTANT',
                                  normalizedPekerjaanList:
                                      normalizedPekerjaanList,
                                  cuacaKejadianList: cuacaKejadianList
                                      .map((e) => Map<String, dynamic>.from(
                                          e is Map ? e : {}))
                                      .toList(),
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
                          'PDF',
                          style: TextStyle(fontSize: 12, color: cs.onPrimary),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cs.primary,
                          foregroundColor: cs.onPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Divider(height: 1, color: cs.outline),

              // LEMBAR FISIK DOKUMEN (Scrollable Sheet)
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // LEMBAR 1: BUKU HARIAN STANDAR
                          Container(
                            decoration: BoxDecoration(
                              color: cs.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: cs.outline, width: 1.0),
                              boxShadow: isDark
                                  ? const []
                                  : [
                                      BoxShadow(
                                        color: sem.documentInk.withValues(alpha: 0.08),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                          // KOP DOKUMEN
                          Center(
                            child: Column(
                              children: [
                                Text(
                                  'BUKU HARIAN STANDAR',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: cs.onSurface, decoration: TextDecoration.underline, letterSpacing: 0.5),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Catatan Harian',
                                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: sem.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),

                        // INFORMASI IDENTITAS PROYEK
                        _buildDocMetaRow('Hari / Tanggal', ':  ${report['tanggalFormatted'] ?? report['tanggal']}'),
                        _buildDocMetaRow('Nama Kegiatan', ':  $namaKegiatan'),
                        _buildDocMetaRow('Lokasi', ':  $lokasi'),
                        _buildDocMetaRow('Dana', ':  $dana'),
                        const SizedBox(height: 14),

                        // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
                        // 1. REKAPAN FORMAT LAMA (RINGKASAN BUKU HARIAN STANDAR)
                        // Persis seperti dokumen fisik acuan: A, B, C, D, E
                        // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
                        _buildRekapanFormatLamaSection(
                          normalizedPekerjaanList: normalizedPekerjaanList,
                          cuacaKejadianList: cuacaKejadianList,
                          defaultLokasi: lokasi,
                        ),
                        const SizedBox(height: 14),

                        // F. INSTRUKSI DAN SARAN-SARAN (LEMBAR 1 DENGAN TTD RESMI KONSULTAN)
                        _buildDocSectionLabel('F.   INSTRUKSI DAN SARAN-SARAN'),
                        const SizedBox(height: 4),
                        _buildDocTableSectionF(report, kontraktor),

                        // Footer Lembar 1
                        const SizedBox(height: 16),
                        Divider(height: 1, color: cs.outline),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('BUKU HARIAN STANDAR â€¢ CATATAN HARIAN', style: TextStyle(fontSize: 9, color: sem.textSecondary)),
                            Text('Halaman 1 dari $totalPages', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: cs.onSurface)),
                          ],
                        ),
                            ],
                          ),
                        ),

                        // PEMISAH HALAMAN LEMBAR 1 KE LEMBAR 2
                        _buildPageSeparator('RINCIAN OPERASIONAL ITEM PEKERJAAN', 2, totalPages),

                        // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
                        // LEMBAR 2: RINCIAN OPERASIONAL PER ITEM PEKERJAAN (FORMAT BARU)
                        // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
                        Container(
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: cs.outline, width: 1.0),
                            boxShadow: isDark
                                ? const []
                                : [
                                    BoxShadow(
                                      color: sem.documentInk.withValues(alpha: 0.08),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // KOP DOKUMEN LEMBAR 2
                              Center(
                                child: Column(
                                  children: [
                                    Text(
                                      'BUKU HARIAN STANDAR',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: cs.onSurface, decoration: TextDecoration.underline, letterSpacing: 0.5),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Rincian Operasional Item Pekerjaan',
                                      style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: sem.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // INFORMASI IDENTITAS PROYEK
                              _buildDocMetaRow('Hari / Tanggal', ':  ${report['tanggalFormatted'] ?? report['tanggal']}'),
                              _buildDocMetaRow('Nama Kegiatan', ':  $namaKegiatan'),
                              _buildDocMetaRow('Lokasi', ':  $lokasi'),
                              _buildDocMetaRow('Dana', ':  $dana'),
                              const SizedBox(height: 14),

                              // SUB-BANNER RINCIAN OPERASIONAL
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: sem.surfaceVariant,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: cs.outline, width: 0.8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.view_agenda_outlined, size: 14, color: cs.onSurface),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'RINCIAN OPERASIONAL PER ITEM PEKERJAAN',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: cs.onSurface,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),

                              // 2. FORMAT STANDAR OPERASIONAL: SEKAT PER PEKERJAAN
                              // (MASING-MASING MEMILIKI A, B, C, D)
                              ...normalizedPekerjaanList.asMap().entries.map((entry) {
                          final index = entry.key;
                          final p = entry.value;
                          final pIdx = index + 1;
                          final pJenis = p['jenis']?.toString() ?? 'Pekerjaan #$pIdx';
                          final pVolume = p['volume']?.toString() ?? '-';
                          final pLokasi = p['lokasi']?.toString() ?? lokasi;

                          final mats = (p['materials'] as List<dynamic>?) ?? [];
                          final alats = (p['peralatans'] as List<dynamic>?) ?? [];

                          final List<List<String>> jobRows = [
                            [
                              '1',
                              pJenis.isNotEmpty ? pJenis : '-',
                              pVolume.isNotEmpty ? pVolume : '-',
                              pLokasi.isNotEmpty ? pLokasi : lokasi,
                            ],
                          ];

                          final List<List<String>> matRows = mats.isNotEmpty
                              ? mats.asMap().entries.map((mEntry) {
                                  final m = mEntry.value is Map ? (mEntry.value as Map) : <String, dynamic>{};
                                  return [
                                    '${mEntry.key + 1}',
                                    m['jenis']?.toString() ?? '-',
                                    m['volume']?.toString() ?? '-',
                                    m['lokasiAwal']?.toString() ?? '-',
                                    m['lokasiTujuan']?.toString() ?? '-',
                                  ];
                                }).toList()
                              : [
                                  ['1', 'Tidak ada penggunaan material pada pekerjaan ini', '-', '-', '-']
                                ];

                          final List<List<String>> alatRows = alats.isNotEmpty
                              ? alats.asMap().entries.map((aEntry) {
                                  final a = aEntry.value is Map ? (aEntry.value as Map) : <String, dynamic>{};
                                  return [
                                    '${aEntry.key + 1}',
                                    a['jenis']?.toString() ?? '-',
                                    a['cacahAktif']?.toString() ?? a['jumlah']?.toString() ?? '-',
                                    a['jumlah']?.toString() ?? '-',
                                    a['noRusak']?.toString().isNotEmpty == true
                                        ? a['noRusak'].toString()
                                        : (a['jenisRusak']?.toString().isNotEmpty == true ? '${aEntry.key + 1}' : '-'),
                                    a['jenisRusak']?.toString().isNotEmpty == true ? a['jenisRusak'].toString() : '-',
                                    a['kode']?.toString().isNotEmpty == true ? a['kode'].toString() : '-',
                                    a['rusak']?.toString().isNotEmpty == true ? a['rusak'].toString() : '-',
                                  ];
                                }).toList()
                              : [
                                  ['1', 'Pekerjaan manual / tanpa peralatan mekanis', '-', '-', '-', '-', '-', '-']
                                ];

                          final List<List<String>> persRows =
                              DailyReportPersonilHelper.buildDetailRowsForPekerjaan(p);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildPekerjaanPartitionHeader(
                                  index: pIdx,
                                  title: pJenis,
                                  volume: pVolume,
                                  lokasi: pLokasi,
                                ),
                                const SizedBox(height: 6),

                                // A. PEKERJAAN
                                _buildDocSectionLabel('A.   PEKERJAAN'),
                                const SizedBox(height: 4),
                                _buildDocTable(
                                  colWidths: const {
                                    0: FixedColumnWidth(30),
                                    1: FlexColumnWidth(4),
                                    2: FlexColumnWidth(2),
                                    3: FlexColumnWidth(2.5),
                                  },
                                  headers: ['No', 'JENIS PEKERJAAN', 'VOLUME', 'LOKASI'],
                                  rows: jobRows,
                                ),
                                const SizedBox(height: 10),

                                // B. MATERIAL DIGUNAKAN
                                _buildDocSectionLabel('B.   MATERIAL DIGUNAKAN'),
                                const SizedBox(height: 4),
                                _buildDocTable(
                                  colWidths: const {
                                    0: FixedColumnWidth(30),
                                    1: FlexColumnWidth(3),
                                    2: FlexColumnWidth(2),
                                    3: FlexColumnWidth(2),
                                    4: FlexColumnWidth(2),
                                  },
                                  headers: ['No', 'Jenis', 'Cacah Volume', 'Lokasi Awal', 'Lokasi Tujuan'],
                                  rows: matRows,
                                ),
                                const SizedBox(height: 10),

                                // C. JENIS PERALATAN YANG DIGUNAKAN
                                _buildDocSectionLabel('C.   JENIS PERALATAN YANG DIGUNAKAN'),
                                const SizedBox(height: 4),
                                _buildDocTable(
                                  colWidths: const {
                                    0: FixedColumnWidth(26),
                                    1: FlexColumnWidth(2.8),
                                    2: FlexColumnWidth(1.6),
                                    3: FlexColumnWidth(1.4),
                                    4: FixedColumnWidth(26),
                                    5: FlexColumnWidth(2.0),
                                    6: FlexColumnWidth(1.4),
                                    7: FlexColumnWidth(1.6),
                                  },
                                  headers: ['No', 'Jenis Peralatan', 'Cacah aktif', 'Jumlah', 'No', 'Jenis', 'Kode', 'Rusak'],
                                  rows: alatRows,
                                ),
                                const SizedBox(height: 10),

                                // D. PERSONAL PROYEK PENGAWAS DAN KONTRAKTOR
                                _buildDocSectionLabel('D.   PERSONAL PROYEK PENGAWAS DAN KONTRAKTOR'),
                                const SizedBox(height: 4),
                                _buildDocTable(
                                  colWidths: const {
                                    0: FixedColumnWidth(30),
                                    1: FlexColumnWidth(4),
                                    2: FlexColumnWidth(2),
                                    3: FlexColumnWidth(2.5),
                                  },
                                  headers: ['No', 'Personil proyek', 'Cacah', 'Lokasi'],
                                  rows: persRows,
                                ),
                              ],
                            ),
                          );
                        }).toList(),

                        const SizedBox(height: 4),
                        Divider(height: 18, thickness: 1.5, color: cs.outline),
                        const SizedBox(height: 8),

                        // E. CUACA/BENCANA/KEJADIAN PENGHAMBAT PEKERJAAN
                        _buildDocSectionLabel('E.   CUACA/BENCANA/KEJADIAN PENGHAMBAT PEKERJAAN'),
                        const SizedBox(height: 4),
                        _buildDocTable(
                          colWidths: const {
                            0: FixedColumnWidth(28),
                            1: FlexColumnWidth(1.8),
                            2: FlexColumnWidth(2.2),
                            3: FlexColumnWidth(1.6),
                            4: FlexColumnWidth(1.6),
                            5: FlexColumnWidth(2.0),
                            6: FlexColumnWidth(2.2),
                          },
                          headers: ['No', 'Cuaca', 'Jenis Kejadian', 'Jam', 'Lokasi', 'Tanggung Jwb Kontraktor\n(Ya / Tidak)', 'Akibat'],
                          rows: cuacaKejadianList.isNotEmpty
                              ? cuacaKejadianList.asMap().entries.map((e) {
                                  final item = e.value is Map ? (e.value as Map) : <String, dynamic>{};
                                  final cuacaVal = item['cuaca']?.toString() ?? '-';
                                  final jk = item['jenisKejadian']?.toString() ?? item['jenis']?.toString() ?? '-';
                                  return [
                                    '${e.key + 1}',
                                    cuacaVal.isNotEmpty ? cuacaVal : '-',
                                    jk.isNotEmpty ? jk : '-',
                                    item['jam']?.toString() ?? '-',
                                    item['lokasi']?.toString() ?? '-',
                                    item['tanggungJawab']?.toString() ?? 'Tidak',
                                    item['akibat']?.toString() ?? '-',
                                  ];
                                }).toList()
                              : [
                                  ['1', '-', '-', '-', '-', '-', '-'],
                                ],
                        ),
                        const SizedBox(height: 12),

                        // F. INSTRUKSI DAN SARAN-SARAN (DENGAN TTD RESMI KONSULTAN SUPERVISI)
                        _buildDocSectionLabel('F.   INSTRUKSI DAN SARAN-SARAN'),
                        const SizedBox(height: 4),
                        _buildDocTableSectionF(report, kontraktor),
                        const SizedBox(height: 14),

                        // FIELD TAMBAHAN / CUSTOM (Jika Ada)
                        if (customFields.isNotEmpty) ...[
                          _buildDocSectionLabel('G.   FIELD TAMBAHAN / CATATAN KHUSUS'),
                          const SizedBox(height: 4),
                          _buildDocTable(
                            colWidths: const {
                              0: FixedColumnWidth(30),
                              1: FlexColumnWidth(3),
                              2: FlexColumnWidth(7),
                            },
                            headers: ['No', 'Nama Field', 'Keterangan / Uraian'],
                            rows: customFields.asMap().entries.map((e) => [
                              '${e.key + 1}',
                              e.value['nama']?.toString() ?? '',
                              e.value['isi']?.toString() ?? '',
                            ]).toList(),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // DOKUMENTASI FOTO LAPANGAN
                        if (fotoList.isNotEmpty) ...[
                          _buildDocSectionLabel(customFields.isNotEmpty ? 'H.   DOKUMENTASI FOTO LAPANGAN' : 'G.   DOKUMENTASI FOTO LAPANGAN'),
                          const SizedBox(height: 6),
                          _buildDocSectionFoto(fotoList),
                          const SizedBox(height: 14),
                        ],

                        // Footer Halaman 2
                        const SizedBox(height: 16),
                        Divider(height: 1, color: cs.outline),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('BUKU HARIAN STANDAR â€¢ RINCIAN OPERASIONAL', style: TextStyle(fontSize: 9, color: sem.textSecondary)),
                            Text('Halaman 2 dari $totalPages', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: cs.onSurface)),
                          ],
                        ),
                            ],
                          ),
                        ),

                        // HALAMAN 3+: LAMPIRAN REKAPITULASI PADA LEMBAR TERPISAH
                        if (hasRekapSuhuLapangan) ...[
                          _buildPageSeparator('REKAP WAKTU & SUHU LAPANGAN', suhuLapPage, totalPages),
                          _buildSheetRekapSuhuLapangan(
                            namaKegiatan: namaKegiatan,
                            kontraktor: kontraktor,
                            rows: rekapSuhuLapanganList,
                            page: suhuLapPage,
                            totalPages: totalPages,
                          ),
                        ],

                        if (hasRekapSuhuAmp) ...[
                          _buildPageSeparator('REKAP WAKTU & SUHU AMP', suhuAmpPage, totalPages),
                          _buildSheetRekapSuhuAmp(
                            namaKegiatan: namaKegiatan,
                            kontraktor: kontraktor,
                            rows: rekapSuhuAmpList,
                            page: suhuAmpPage,
                            totalPages: totalPages,
                          ),
                        ],

                        if (hasRekapTonaseAspal) ...[
                          _buildPageSeparator('REKAP TONASE ASPAL', tonasePage, totalPages),
                          _buildSheetRekapTonaseAspal(
                            namaKegiatan: namaKegiatan,
                            kontraktor: kontraktor,
                            rows: rekapTonaseAspalList,
                            page: tonasePage,
                            totalPages: totalPages,
                          ),
                        ],

                        if (hasDataPerjalananDt) ...[
                          _buildPageSeparator('DATA PERJALANAN DT (AMP - LAPANGAN - AMP)', perjalananDtPage, totalPages),
                          _buildSheetDataPerjalananDt(
                            namaKegiatan: namaKegiatan,
                            lokasi: lokasi,
                            kontraktor: kontraktor,
                            report: report,
                            page: perjalananDtPage,
                            totalPages: totalPages,
                          ),
                        ],

                        if (hasRekapBeton) ...[
                          _buildPageSeparator('REKAP PENGECORAN BETON READY MIX', betonPage, totalPages),
                          _buildSheetRekapBeton(
                            namaKegiatan: namaKegiatan,
                            penyediaJasa: report['penyediaJasaBeton']?.toString().isNotEmpty == true
                                ? report['penyediaJasaBeton'].toString()
                                : kontraktor,
                            jenisBeton: report['jenisBeton']?.toString().isNotEmpty == true
                                ? report['jenisBeton'].toString()
                                : '-',
                            rows: rekapPengecoranBetonList,
                            page: betonPage,
                            totalPages: totalPages,
                          ),
                        ],
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      },
    );
  }

  Widget _buildPekerjaanPartitionHeader({
    required int index,
    required String title,
    String? volume,
    String? lokasi,
  }) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;
    return Container(
      margin: EdgeInsets.only(top: index == 1 ? 4 : 14, bottom: 8),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: cs.outline, width: 1.0),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: sem.documentInk.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: cs.primary,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'PEKERJAAN #$index',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 10.5,
                color: cs.onPrimary,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title.isNotEmpty ? title.toUpperCase() : 'PEKERJAAN KE-$index',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                color: cs.onSurface,
                letterSpacing: 0.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (volume != null && volume.trim().isNotEmpty && volume != '-') ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: cs.outline),
              ),
              child: Text(
                'Vol: $volume',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: cs.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          if (lokasi != null && lokasi.trim().isNotEmpty && lokasi != '-') ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: cs.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on, size: 10, color: sem.textSecondary),
                  const SizedBox(width: 3),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      lokasi,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: cs.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDocMetaRow(String label, String value) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: cs.onSurface)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 11, color: sem.textSecondary)),
          ),
        ],
      ),
    );
  }

  Widget _buildRekapanFormatLamaSection({
    required List<dynamic> normalizedPekerjaanList,
    required List<dynamic> cuacaKejadianList,
    required String defaultLokasi,
  }) {
    // 1. A. PEKERJAAN (Kompilasi semua pekerjaan)
    final List<List<String>> allJobRows = normalizedPekerjaanList.asMap().entries.map((entry) {
      final p = entry.value is Map ? (entry.value as Map) : <String, dynamic>{};
      final pJenis = p['jenis']?.toString() ?? '-';
      final pVol = p['volume']?.toString() ?? '-';
      final pLok = p['lokasi']?.toString() ?? defaultLokasi;
      return [
        '${entry.key + 1}',
        pJenis.isNotEmpty ? pJenis : '-',
        pVol.isNotEmpty ? pVol : '-',
        pLok.isNotEmpty ? pLok : defaultLokasi,
      ];
    }).toList();
    if (allJobRows.isEmpty) {
      allJobRows.add(['1', 'Tidak ada data pekerjaan', '-', defaultLokasi]);
    }

    // 2. B. MATERIAL (Kompilasi seluruh material dari semua pekerjaan)
    final List<List<String>> allMatRows = [];
    int mCount = 1;
    for (final p in normalizedPekerjaanList) {
      final mats = (p is Map ? p['materials'] : null) as List<dynamic>? ?? [];
      for (final m in mats) {
        if (m is Map) {
          allMatRows.add([
            '$mCount',
            m['jenis']?.toString() ?? '-',
            m['volume']?.toString() ?? '-',
            m['lokasiAwal']?.toString() ?? '-',
            m['lokasiTujuan']?.toString() ?? '-',
          ]);
          mCount++;
        }
      }
    }
    if (allMatRows.isEmpty) {
      allMatRows.add(['1', 'Nihil / Tanpa material', '-', '-', '-']);
    }

    // 3. C. JENIS PERALATAN YANG DIGUNAKAN
    final List<List<String>> allAlatRows = [];
    int aCount = 1;
    for (final p in normalizedPekerjaanList) {
      final alats = (p is Map ? p['peralatans'] : null) as List<dynamic>? ?? [];
      for (final a in alats) {
        if (a is Map) {
          allAlatRows.add([
            '$aCount',
            a['jenis']?.toString() ?? '-',
            a['cacahAktif']?.toString() ?? a['jumlah']?.toString() ?? '-',
            a['jumlah']?.toString() ?? '-',
            a['noRusak']?.toString().isNotEmpty == true
                ? a['noRusak'].toString()
                : (a['jenisRusak']?.toString().isNotEmpty == true ? '$aCount' : '-'),
            a['jenisRusak']?.toString().isNotEmpty == true ? a['jenisRusak'].toString() : '-',
            a['kode']?.toString().isNotEmpty == true ? a['kode'].toString() : '-',
            a['rusak']?.toString().isNotEmpty == true ? a['rusak'].toString() : '-',
          ]);
          aCount++;
        }
      }
    }
    if (allAlatRows.isEmpty) {
      allAlatRows.add(['1', 'Pekerjaan manual / Nihil', '-', '-', '-', '-', '-', '-']);
    }

    // 4. D. PERSONAL PROYEK PENGAWAS DAN KONTRAKTOR
    final List<List<String>> allPersRows = DailyReportPersonilHelper.buildRecapRows(
      normalizedPekerjaanList: normalizedPekerjaanList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );

    // 5. E. CUACA/BENCANA/KEJADIAN PENGHAMBAT PEKERJAAN
    final List<List<String>> allCuacaRows = cuacaKejadianList.isNotEmpty
        ? cuacaKejadianList.asMap().entries.map((e) {
            final item = e.value is Map ? (e.value as Map) : <String, dynamic>{};
            final cuacaVal = item['cuaca']?.toString() ?? '-';
            final jk = item['jenisKejadian']?.toString() ?? item['jenis']?.toString() ?? '-';
            return [
              '${e.key + 1}',
              cuacaVal.isNotEmpty ? cuacaVal : '-',
              jk.isNotEmpty ? jk : '-',
              item['jam']?.toString() ?? '-',
              item['lokasi']?.toString() ?? '-',
              item['tanggungJawab']?.toString() ?? 'Tidak',
              item['akibat']?.toString() ?? '-',
            ];
          }).toList()
        : [
            ['1', 'Cerah', 'Nihil', '08:00 - 17:00', defaultLokasi, 'Tidak', '-'],
          ];

    Widget buildHorizontalScroll(Widget child) {
      return HorizontalDragScrollArea(child: child);
    }

    Widget buildScrollableBox({
      required String label,
      required Map<int, TableColumnWidth> colWidths,
      required List<String> headers,
      required List<List<String>> rows,
      double minWidth = 320,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildDocSectionLabel(label),
          const SizedBox(height: 4),
          buildHorizontalScroll(
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: minWidth),
                child: _buildDocTable(
                  colWidths: colWidths,
                  headers: headers,
                  rows: rows,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final tableA = buildScrollableBox(
      label: 'A.   PEKERJAAN',
      colWidths: const {
        0: FixedColumnWidth(26),
        1: FlexColumnWidth(3.8),
        2: FlexColumnWidth(2.0),
        3: FlexColumnWidth(2.2),
      },
      headers: ['No', 'JENIS PEKERJAAN', 'VOLUME', 'LOKASI'],
      rows: allJobRows,
      minWidth: 320,
    );

    final tableD = buildScrollableBox(
      label: 'D.   PERSONAL PROYEK PENGAWAS DAN KONTRAKTOR',
      colWidths: const {
        0: FixedColumnWidth(26),
        1: FlexColumnWidth(3.8),
        2: FlexColumnWidth(1.8),
        3: FlexColumnWidth(2.2),
      },
      headers: ['No', 'Personil proyek', 'Cacah', 'Lokasi'],
      rows: allPersRows,
      minWidth: 300,
    );

    final tableB = buildScrollableBox(
      label: 'B.   MATERIAL',
      colWidths: const {
        0: FixedColumnWidth(24),
        1: FlexColumnWidth(2.4),
        2: FlexColumnWidth(1.8),
        3: FlexColumnWidth(1.8),
        4: FlexColumnWidth(1.8),
      },
      headers: ['No', 'Jenis', 'Cacah Volume', 'Lokasi Awal', 'Lokasi Tujuan'],
      rows: allMatRows,
      minWidth: 340,
    );

    final tableC = buildScrollableBox(
      label: 'C.   JENIS PERALATAN YANG DIGUNAKAN',
      colWidths: const {
        0: FixedColumnWidth(22),
        1: FlexColumnWidth(2.4),
        2: FlexColumnWidth(1.3),
        3: FlexColumnWidth(1.1),
        4: FixedColumnWidth(22),
        5: FlexColumnWidth(1.6),
        6: FlexColumnWidth(1.1),
        7: FlexColumnWidth(1.1),
      },
      headers: ['No', 'Jenis Peralatan', 'Cacah aktif', 'Jumlah', 'No', 'Jenis', 'Kode', 'Rusak'],
      rows: allAlatRows,
      minWidth: 420,
    );

    final tableE = buildScrollableBox(
      label: 'E.   CUACA/BENCANA/KEJADIAN PENGHAMBAT PEKERJAAN',
      colWidths: const {
        0: FixedColumnWidth(24),
        1: FlexColumnWidth(1.8),
        2: FlexColumnWidth(2.0),
        3: FlexColumnWidth(1.4),
        4: FlexColumnWidth(1.5),
        5: FlexColumnWidth(1.8),
        6: FlexColumnWidth(1.8),
      },
      headers: ['No', 'Cuaca', 'Jenis Kejadian', 'Jam', 'Lokasi', 'Tanggung Jwb Kontraktor\n(Ya / Tidak)', 'Akibat'],
      rows: allCuacaRows,
      minWidth: 420,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final double minContainerWidth = 740;
        final double effectiveWidth = constraints.maxWidth < minContainerWidth
            ? minContainerWidth
            : constraints.maxWidth;

        return buildHorizontalScroll(
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: effectiveWidth,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Kolom Kiri: A & D (persis tata letak dokumen fisik dinas PU)
                  Expanded(
                    flex: 48,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        tableA,
                        const SizedBox(height: 12),
                        tableD,
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Kolom Kanan: B, C, E (persis tata letak dokumen fisik dinas PU)
                  Expanded(
                    flex: 52,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        tableB,
                        const SizedBox(height: 12),
                        tableC,
                        const SizedBox(height: 12),
                        tableE,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDocSectionLabel(String title) {
    final cs = context.colorScheme;
    return Text(
      title,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: cs.onSurface),
    );
  }

  Widget _buildDocTable({
    required Map<int, TableColumnWidth> colWidths,
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    return Table(
      columnWidths: colWidths,
      border: TableBorder.all(color: cs.outline, width: 0.8),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        // Header Row
        TableRow(
          decoration: BoxDecoration(color: sem.tableHeader),
          children: headers.map((h) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            child: Text(
              h,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: cs.onSurface),
              textAlign: TextAlign.center,
            ),
          )).toList(),
        ),
        // Data Rows
        ...rows.asMap().entries.map((rowEntry) {
          final isStriped = rowEntry.key.isOdd;
          final row = rowEntry.value;
          return TableRow(
            decoration: BoxDecoration(
              color: isStriped ? sem.tableStripe : cs.surface,
            ),
            children: row.asMap().entries.map((entry) {
              final colIdx = entry.key;
              final text = entry.value;
              final isCenter = colIdx == 0 || colIdx == 2;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Text(
                  text,
                  style: TextStyle(fontSize: 10, color: cs.onSurface),
                  textAlign: isCenter ? TextAlign.center : TextAlign.left,
                ),
              );
            }).toList(),
          );
        }),
      ],
    );
  }

  Widget _buildDocTableSectionF(Map<String, dynamic> report, [String? _]) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final instruksiKonsultan = report['instruksiKonsultan']?.toString() ??
        report['instruksi']?.toString() ??
        (report['instruksiSaran'] is Map ? report['instruksiSaran']['konsultanUraian']?.toString() : '') ?? '';

    // Ambil list penandatangan pengawas jika ada
    final ttdPengawasListRaw = report['ttdPengawasList'] as List<dynamic>?;
    final List<Map<String, String?>> signers = [];

    if (ttdPengawasListRaw != null && ttdPengawasListRaw.isNotEmpty) {
      for (var t in ttdPengawasListRaw) {
        if (t is Map) {
          final n = t['nama']?.toString().trim() ?? '';
          final j = t['jabatan']?.toString().trim() ?? '';
          final s = t['signature']?.toString();
          if (n.isNotEmpty || j.isNotEmpty || (s != null && s.isNotEmpty)) {
            signers.add({'nama': n, 'jabatan': j, 'signature': s});
          }
        }
      }
    }

    if (signers.isEmpty) {
      final rawNama = report['ttdNama']?.toString().trim() ?? '';
      final rawJabatan = report['ttdJabatan']?.toString().trim() ?? '';
      final ttdSig = report['ttdSignature']?.toString().trim();
      if (rawNama.isNotEmpty ||
          rawJabatan.isNotEmpty ||
          (ttdSig != null && ttdSig.isNotEmpty)) {
        signers.add({
          'nama': rawNama,
          'jabatan': rawJabatan,
          'signature': ttdSig,
        });
      }
    }

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(4.0),
        1: FlexColumnWidth(5.8),
        2: FlexColumnWidth(3.2),
      },
      border: TableBorder.all(color: cs.outline, width: 0.8),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        // Header: Kolom kiri kosong (Pihak/Petugas dihapus), tengah Uraian dan Saran - Saran, kanan ttd
        TableRow(
          decoration: BoxDecoration(color: sem.tableHeader),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
              child: Text(
                '',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: cs.onSurface),
                textAlign: TextAlign.center,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
              child: Text(
                'Uraian dan Saran - Saran',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: cs.onSurface),
                textAlign: TextAlign.center,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
              child: Text(
                'ttd',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: cs.onSurface),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        // Satu-satunya Baris Konten: Konsultan Supervisi CV. TATA SAKA CONSULTANT
        TableRow(
          decoration: BoxDecoration(color: cs.surface),
          children: [
            // Kolom paling kiri: Konsultan Supervisi & CV. TATA SAKA CONSULTANT
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Konsultan Supervisi',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9.5, color: cs.onSurface),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'CV. TATA SAKA CONSULTANT',
                    style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w600, color: sem.textSecondary),
                  ),
                ],
              ),
            ),
            // Kolom tengah: Uraian dan Saran - Saran dari input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Text(
                instruksiKonsultan.isNotEmpty ? instruksiKonsultan : '-',
                style: TextStyle(fontSize: 9.5, color: cs.onSurface),
              ),
            ),
            // Kolom paling kanan: TTD Konsultan (Mendukung Multi-Penandatangan)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                children: signers.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final s = entry.value;
                  final ttdNama = s['nama'] ?? '';
                  final ttdJabatan = s['jabatan'] ?? '';
                  final ttdSig = s['signature'];

                  return Column(
                    children: [
                      if (idx > 0) ...[
                        const SizedBox(height: 8),
                        Divider(height: 1, thickness: 0.5, color: cs.outline),
                        const SizedBox(height: 6),
                      ],
                      if (ttdSig != null && ttdSig.isNotEmpty)
                        Container(
                          height: 44,
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          decoration: BoxDecoration(
                            color: sem.documentPaper,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: cs.outline, width: 0.8),
                          ),
                          child: _buildSignatureImagePreview(ttdSig),
                        )
                      else
                        const SizedBox(height: 28),
                      if (ttdNama.isNotEmpty)
                        Text(
                          ttdNama,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 9,
                            color: cs.onSurface,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      if (ttdJabatan.isNotEmpty)
                        Text(
                          ttdJabatan,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 8.5, color: sem.textSecondary),
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSignatureImagePreview(String b64) {
    return buildCachedImageWidget(
      b64,
      fit: BoxFit.contain,
      height: 34,
      cacheHeight: 108,
      errorWidget: const SizedBox(height: 20),
    );
  }

  Widget _buildDocSectionFoto(List<dynamic> fotoList) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: fotoList.asMap().entries.map((entry) {
        final idx = entry.key;
        final foto = entry.value.toString();
        return _buildDocPhotoItem(idx, foto);
      }).toList(),
    );
  }

  Widget _buildDocPhotoItem(int idx, String foto) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isBase64 = foto.startsWith('data:image') || (!foto.startsWith('Foto ') && foto.length > 50);

    return InkWell(
      onTap: () => _showDocPhotoDialog(idx, foto),
      child: Container(
        width: 140,
        height: 110,
        decoration: BoxDecoration(
          color: sem.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: cs.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: isBase64
            ? Stack(
                fit: StackFit.expand,
                children: [
                  _buildPhotoWidget(foto, fit: BoxFit.cover, cacheWidth: 360),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      color: sem.documentInk.withValues(alpha: 0.72),
                      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                      child: Text(
                        'Foto #${idx + 1}',
                        style: TextStyle(color: sem.documentPaper, fontSize: 8.5, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.image, size: 36, color: cs.primary),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      foto,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: cs.onSurface),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildPhotoWidget(
    String b64, {
    BoxFit fit = BoxFit.cover,
    int? cacheWidth,
  }) {
    final sem = context.semantic;
    return buildCachedImageWidget(
      b64,
      fit: fit,
      cacheWidth: cacheWidth,
      errorWidget: Center(
        child: Icon(Icons.broken_image, size: 28, color: sem.textSecondary),
      ),
    );
  }

  void _showDocPhotoDialog(int idx, String foto) {
    final isBase64 = foto.startsWith('data:image') || (!foto.startsWith('Foto ') && foto.length > 50);

    showDialog(
      context: context,
      builder: (ctx) {
        final cs = ctx.colorScheme;
        final sem = ctx.semantic;
        return Dialog(
          backgroundColor: cs.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: sem.surfaceVariant,
                  border: Border(bottom: BorderSide(color: cs.outline)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Foto Dokumentasi Lapangan #${idx + 1}',
                      style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: cs.onSurface, size: 18),
                      onPressed: () => Navigator.pop(ctx),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.75,
                  maxWidth: 650,
                ),
                child: isBase64
                    ? _buildPhotoWidget(foto, fit: BoxFit.contain, cacheWidth: 1200)
                    : Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.image, size: 60, color: sem.textSecondary),
                            const SizedBox(height: 12),
                            Text(foto, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onSurface)),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- SEPARATOR ANTAR HALAMAN FISIK ---
  Widget _buildPageSeparator(String title, int page, int totalPages) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          Expanded(child: Divider(color: cs.outline, thickness: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.outline),
                boxShadow: isDark
                    ? const []
                    : [
                        BoxShadow(
                          color: sem.documentInk.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.description, size: 14, color: sem.warning),
                  const SizedBox(width: 6),
                  Text(
                    'LEMBAR $page DARI $totalPages : $title',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: cs.onSurface,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: Divider(color: cs.outline, thickness: 1)),
        ],
      ),
    );
  }

  // --- TABEL DOKUMEN DENGAN DUA BARIS HEADER (NAMA KOLOM & HURUF a,b,c...) ---
  Widget _buildDocTableWithSubheader({
    required Map<int, TableColumnWidth> colWidths,
    required List<String> headers,
    required List<String> subLetters,
    required List<List<String>> rows,
  }) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    return Table(
      columnWidths: colWidths,
      border: TableBorder.all(color: cs.outline, width: 0.8),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        // Main Headers (Baris 1)
        TableRow(
          decoration: BoxDecoration(color: sem.surfaceVariant),
          children: headers.map((h) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
            child: Text(
              h,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 8.5, color: cs.onSurface),
              textAlign: TextAlign.center,
            ),
          )).toList(),
        ),
        // Sub-letter Row (Baris 2: a, b, c, d...)
        TableRow(
          decoration: BoxDecoration(color: sem.tableHeader),
          children: subLetters.map((l) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: Text(
              l,
              style: TextStyle(fontSize: 8, fontStyle: FontStyle.italic, color: sem.textSecondary),
              textAlign: TextAlign.center,
            ),
          )).toList(),
        ),
        // Data Rows
        ...rows.asMap().entries.map((rowEntry) {
          final isStriped = rowEntry.key.isOdd;
          final row = rowEntry.value;
          return TableRow(
            decoration: BoxDecoration(
              color: isStriped ? sem.tableStripe : cs.surface,
            ),
            children: row.asMap().entries.map((entry) {
              final colIdx = entry.key;
              final text = entry.value;
              final isCenter = colIdx == 0 || colIdx >= 2;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                child: Text(
                  text,
                  style: TextStyle(fontSize: 9.5, color: cs.onSurface),
                  textAlign: isCenter ? TextAlign.center : TextAlign.left,
                ),
              );
            }).toList(),
          );
        }),
      ],
    );
  }

  // --- LEMBAR REKAPITULASI 1: SUHU DI LAPANGAN (9 Kolom: a s/d i) ---
  Widget _buildSheetRekapSuhuLapangan({
    required String namaKegiatan,
    required String kontraktor,
    required List<dynamic> rows,
    required int page,
    required int totalPages,
  }) {
    const colWidths = <int, TableColumnWidth>{
      0: FixedColumnWidth(24), // No [a]
      1: FlexColumnWidth(2.3), // NOMOR KENDARAAN [b]
      2: FlexColumnWidth(1.8), // JAM DATANG KE LAPANGAN [c]
      3: FlexColumnWidth(1.6), // SUHU DATANG [d]
      4: FlexColumnWidth(1.6), // SUHU HAMPAR [e]
      5: FlexColumnWidth(1.9), // JAM MULAI TUANG KE FINISHER [f]
      6: FlexColumnWidth(1.9), // JAM SELESEI TUANG KE FINISHER [g]
      7: FlexColumnWidth(1.8), // SUHU PEMADATAN AKHIR [h]
      8: FlexColumnWidth(1.8), // JAM PULANG KE LAPANGAN [i]
    };

    final headers = [
      'No',
      'NOMOR\nKENDARAAN',
      'JAM DATANG\nKE LAPANGAN',
      'SUHU\nDATANG',
      'SUHU\nHAMPAR',
      'JAM MULAI TUANG\nKE FINISHER',
      'JAM SELESEI TUANG\nKE FINISHER',
      'SUHU PEMADATAN\nAKHIR',
      'JAM PULANG\nKE LAPANGAN',
    ];
    final subLetters = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i'];

    String formatSuhu(dynamic val) {
      if (val == null) return '-';
      final s = val.toString().trim();
      if (s.isEmpty || s == '-') return '-';
      return s.endsWith('Â°C') ? s : '$sÂ°C';
    }

    final tableRows = rows.isNotEmpty
        ? rows.asMap().entries.map((entry) {
            final item = entry.value as Map<String, dynamic>;
            final rawSuhuDatang = item['suhuDatang'];
            final rawSuhuHampar = item['suhuHampar'] ?? item['suhuLap'] ?? item['suhu'];
            final rawSuhuAkhir = item['suhuPemadatanAkhir'] ?? item['suhuAkhir'];

            return [
              '${entry.key + 1}',
              PlatNomorUtil.normalize(item['nomorKendaraan']?.toString() ?? ''),
              item['jamDatang']?.toString().isNotEmpty == true ? item['jamDatang'].toString() : '-',
              formatSuhu(rawSuhuDatang),
              formatSuhu(rawSuhuHampar),
              item['jamMulaiTuang']?.toString().isNotEmpty == true ? item['jamMulaiTuang'].toString() : '-',
              item['jamSelesaiTuang']?.toString().isNotEmpty == true ? item['jamSelesaiTuang'].toString() : '-',
              formatSuhu(rawSuhuAkhir),
              item['jamPulang']?.toString().isNotEmpty == true ? item['jamPulang'].toString() : '-',
            ];
          }).toList()
        : [
            ['1', '-', '-', '-', '-', '-', '-', '-', '-'],
          ];

    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline, width: 1.0),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: sem.documentInk.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Judul
          Center(
            child: Text(
              'REKAPITULASI WAKTU TEMPUH DT & SUHU DI LAPANGAN',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: cs.onSurface,
                decoration: TextDecoration.underline,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 14),

          // Metadata Kegiatan, Penyedia Jasa, Konsultan Pengawas
          _buildDocMetaRow('KEGIATAN', ':  $namaKegiatan'),
          _buildDocMetaRow('PENYEDIA JASA', ':  $kontraktor'),
          _buildDocMetaRow('KONSULTAN PENGAWAS', ':  CV. Tata Saka Consultant'),
          const SizedBox(height: 12),

          // Tabel 9 Kolom (a s/d i)
          _buildDocTableWithSubheader(
            colWidths: colWidths,
            headers: headers,
            subLetters: subLetters,
            rows: tableRows,
          ),

          // Footer Lembar Rekapitulasi
          const SizedBox(height: 20),
          Divider(height: 1, color: cs.outline),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'REKAPITULASI WAKTU TEMPUH DT & SUHU DI LAPANGAN',
                style: TextStyle(fontSize: 8.5, color: sem.textSecondary),
              ),
              Text(
                'Halaman $page dari $totalPages',
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: cs.onSurface),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- LEMBAR REKAPITULASI 2: SUHU DI AMP (5 Kolom: a s/d e) ---
  Widget _buildSheetRekapSuhuAmp({
    required String namaKegiatan,
    required String kontraktor,
    required List<dynamic> rows,
    required int page,
    required int totalPages,
  }) {
    const colWidths = <int, TableColumnWidth>{
      0: FixedColumnWidth(28), // No [a]
      1: FlexColumnWidth(2.8), // NOMOR KENDARAAN [b]
      2: FlexColumnWidth(2.2), // JAM PERGI / DARI AMP [c]
      3: FlexColumnWidth(2.0), // SUHU DI AMP [d]
      4: FlexColumnWidth(2.2), // JAM PULANG KE AMP [e]
    };

    final headers = [
      'No',
      'NOMOR KENDARAAN',
      'JAM PERGI / DARI AMP',
      'SUHU DI AMP',
      'JAM PULANG KE AMP',
    ];
    final subLetters = ['a', 'b', 'c', 'd', 'e'];

    final tableRows = rows.isNotEmpty
        ? rows.asMap().entries.map((entry) {
            final item = entry.value as Map<String, dynamic>;
            return [
              '${entry.key + 1}',
              PlatNomorUtil.normalize(item['nomorKendaraan']?.toString() ?? ''),
              item['jamPergi']?.toString() ?? '',
              item['suhuAmp']?.toString() ?? '',
              item['jamPulang']?.toString() ?? '',
            ];
          }).toList()
        : [
            ['1', '-', '-', '-', '-'],
          ];

    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline, width: 1.0),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: sem.documentInk.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Judul
          Center(
            child: Text(
              'REKAPITULASI WAKTU TEMPUH DT & SUHU DI AMP',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: cs.onSurface,
                decoration: TextDecoration.underline,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 14),

          // Metadata Kegiatan, Penyedia Jasa, Konsultan Pengawas
          _buildDocMetaRow('KEGIATAN', ':  $namaKegiatan'),
          _buildDocMetaRow('PENYEDIA JASA', ':  $kontraktor'),
          _buildDocMetaRow('KONSULTAN PENGAWAS', ':  CV. Tata Saka Consultant'),
          const SizedBox(height: 12),

          // Tabel 5 Kolom
          _buildDocTableWithSubheader(
            colWidths: colWidths,
            headers: headers,
            subLetters: subLetters,
            rows: tableRows,
          ),

          // Footer Lembar Rekapitulasi
          const SizedBox(height: 20),
          Divider(height: 1, color: cs.outline),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'REKAPITULASI WAKTU TEMPUH DT & SUHU DI AMP',
                style: TextStyle(fontSize: 8.5, color: sem.textSecondary),
              ),
              Text(
                'Halaman $page dari $totalPages',
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: cs.onSurface),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- LEMBAR REKAPITULASI 3: TONASE ASPAL (4 Kolom: a s/d d) ---
  Widget _buildSheetRekapTonaseAspal({
    required String namaKegiatan,
    required String kontraktor,
    required List<dynamic> rows,
    required int page,
    required int totalPages,
  }) {
    const colWidths = <int, TableColumnWidth>{
      0: FixedColumnWidth(30), // No [a]
      1: FlexColumnWidth(3.5), // NOMOR KENDARAAN [b]
      2: FlexColumnWidth(2.5), // TONASE TIKET [c]
      3: FlexColumnWidth(2.5), // JUMLAH KUMULATIF [d]
    };

    final headers = [
      'No',
      'NOMOR KENDARAAN',
      'TONASE TIKET',
      'JUMLAH KUMULATIF',
    ];
    final subLetters = ['a', 'b', 'c', 'd'];

    final tableRows = rows.isNotEmpty
        ? rows.asMap().entries.map((entry) {
            final item = entry.value as Map<String, dynamic>;
            return [
              '${entry.key + 1}',
              PlatNomorUtil.normalize(item['nomorKendaraan']?.toString() ?? ''),
              item['tonaseTiket']?.toString() ?? '',
              item['jumlahKumulatif']?.toString() ?? '',
            ];
          }).toList()
        : [
            ['1', '-', '-', '-'],
          ];

    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline, width: 1.0),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: sem.documentInk.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Judul
          Center(
            child: Text(
              'REKAPITULASI TONASE ASPAL',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: cs.onSurface,
                decoration: TextDecoration.underline,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 14),

          // Metadata Kegiatan & Kontraktor
          _buildDocMetaRow('KEGIATAN', ':  $namaKegiatan'),
          _buildDocMetaRow('PENYEDIA JASA', ':  $kontraktor'),
          _buildDocMetaRow('KONSULTAN PENGAWAS', ':  CV. Tata Saka Consultant'),
          const SizedBox(height: 12),

          // Tabel 4 Kolom
          _buildDocTableWithSubheader(
            colWidths: colWidths,
            headers: headers,
            subLetters: subLetters,
            rows: tableRows,
          ),

          // Footer Lembar Rekapitulasi
          const SizedBox(height: 20),
          Divider(height: 1, color: cs.outline),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'REKAPITULASI TONASE ASPAL',
                style: TextStyle(fontSize: 8.5, color: sem.textSecondary),
              ),
              Text(
                'Halaman $page dari $totalPages',
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: cs.onSurface),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- LEMBAR REKAPITULASI BETON READY MIX (7 Kolom: a s/d g) ---
  Widget _buildSheetRekapBeton({
    required String namaKegiatan,
    required String penyediaJasa,
    required String jenisBeton,
    required List<dynamic> rows,
    required int page,
    required int totalPages,
  }) {
    const colWidths = <int, TableColumnWidth>{
      0: FixedColumnWidth(26), // No [a]
      1: FlexColumnWidth(2.3), // NOMOR KENDARAAN [b]
      2: FlexColumnWidth(2.5), // BATCHING PLANT [c]
      3: FlexColumnWidth(1.9), // JAM BERANGKAT DARI BP [d]
      4: FlexColumnWidth(1.9), // JAM DATANG DI LAPANGAN [e]
      5: FlexColumnWidth(1.9), // JAM BERANGKAT DARI LAPANGAN [f]
      6: FlexColumnWidth(1.9), // JAM TIBA DI BATCHING PLANT [g]
      7: FlexColumnWidth(1.6), // SLUMP TEST [h]
      8: FlexColumnWidth(1.6), // VOLUME [i]
    };

    final headers = [
      'No',
      'NOMOR KENDARAAN\n(TRUCK MIXER)',
      'BATCHING PLANT\nREADY MIX',
      'JAM BERANGKAT\nDARI BP',
      'JAM DATANG\nDI LAPANGAN',
      'JAM BERANGKAT\nDARI LAPANGAN',
      'JAM TIBA DI\nBATCHING PLANT',
      'SLUMP TEST\n(CM)',
      'VOLUME\n(MÂ³)',
    ];
    final subLetters = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i'];

    final double totalVolume = rows.fold(0.0, (sum, item) {
      if (item is Map) {
        final val = double.tryParse((item['volume']?.toString() ?? '').replaceAll(',', '.')) ?? 0.0;
        return sum + val;
      }
      return sum;
    });

    final String formattedTotal = totalVolume % 1 == 0
        ? totalVolume.toInt().toString()
        : totalVolume.toStringAsFixed(2).replaceAll('.', ',');

    final tableRows = rows.isNotEmpty
        ? rows.asMap().entries.map((entry) {
            final item = entry.value as Map<String, dynamic>;
            final rawVol = item['volume']?.toString() ?? '-';
            final jamBerangkat = item['jamBerangkat']?.toString() ?? '';
            final jamDatang = item['jamDatang']?.toString() ?? '';
            final jamBerangkatLap = item['jamBerangkatLap']?.toString() ??
                item['jamBerangkatLapangan']?.toString() ??
                '';
            final jamTibaPlant = item['jamTibaPlant']?.toString() ??
                item['jamTibaBatchingPlant']?.toString() ??
                '';
            return [
              '${entry.key + 1}',
              PlatNomorUtil.normalize(item['nomorKendaraan']?.toString() ?? ''),
              item['batchingPlant']?.toString().isNotEmpty == true ? item['batchingPlant'].toString() : '-',
              jamBerangkat.isNotEmpty ? jamBerangkat : '-',
              jamDatang.isNotEmpty ? jamDatang : '-',
              jamBerangkatLap.isNotEmpty ? jamBerangkatLap : '-',
              jamTibaPlant.isNotEmpty ? jamTibaPlant : '-',
              item['slumpTest']?.toString().isNotEmpty == true ? item['slumpTest'].toString() : '-',
              rawVol.isNotEmpty ? (rawVol.endsWith('mÂ³') ? rawVol : '$rawVol mÂ³') : '-',
            ];
          }).toList()
        : [
            ['1', '-', '-', '-', '-', '-', '-', '-', '-'],
          ];

    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline, width: 1.0),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: sem.documentInk.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Judul
          Center(
            child: Text(
              'REKAPITULASI PENGIRIMAN & PENGECORAN BETON READY MIX',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: cs.onSurface,
                decoration: TextDecoration.underline,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 14),

          // Metadata Kegiatan, Penyedia Jasa, Konsultan Pengawas, Jenis Beton
          _buildDocMetaRow('KEGIATAN', ':  $namaKegiatan'),
          _buildDocMetaRow('PENYEDIA JASA', ':  $penyediaJasa'),
          _buildDocMetaRow('KONSULTAN PENGAWAS', ':  CV. Tata Saka Consultant'),
          _buildDocMetaRow('JENIS BETON', ':  $jenisBeton'),
          const SizedBox(height: 12),

          // Tabel 7 Kolom
          _buildDocTableWithSubheader(
            colWidths: colWidths,
            headers: headers,
            subLetters: subLetters,
            rows: tableRows,
          ),

          // Ringkasan Total Volume Kubikasi
          Container(
            decoration: BoxDecoration(
              color: sem.tableStripe,
              border: Border(
                left: BorderSide(color: cs.outline, width: 0.8),
                right: BorderSide(color: cs.outline, width: 0.8),
                bottom: BorderSide(color: cs.outline, width: 0.8),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TOTAL VOLUME PENGECORAN BETON',
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: cs.onSurface),
                ),
                Text(
                  '$formattedTotal mÂ³',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: cs.onSurface),
                ),
              ],
            ),
          ),

          // Footer Lembar Rekapitulasi
          const SizedBox(height: 20),
          Divider(height: 1, color: cs.outline),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'REKAPITULASI PENGECORAN BETON READY MIX',
                style: TextStyle(fontSize: 8.5, color: sem.textSecondary),
              ),
              Text(
                'Halaman $page dari $totalPages',
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: cs.onSurface),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- LEMBAR REKAPITULASI 4: DATA PERJALANAN DT (AMP - LAPANGAN - AMP) (21 Kolom: a s/d u) ---
  Widget _buildSheetDataPerjalananDt({
    required String namaKegiatan,
    required String lokasi,
    required String kontraktor,
    required Map<String, dynamic> report,
    required int page,
    required int totalPages,
  }) {
    final jenisMaterial = (report['jenisMaterialAspal']?.toString().isNotEmpty == true)
        ? report['jenisMaterialAspal'].toString()
        : 'AC - WC';
    final penyediaAmp = (report['penyediaAmp']?.toString().isNotEmpty == true)
        ? report['penyediaAmp'].toString()
        : 'CV. SATYA WIGUNA';
    final jarakTempuhVal = report['jarakTempuh']?.toString() ?? '35.5';
    final double jarakKm = double.tryParse(jarakTempuhVal.replaceAll(',', '.')) ?? 35.5;
    final jarakTempuhText = '${PlatNomorUtil.formatDecimal(jarakKm, fractionDigits: 1)} km';

    final hari = report['hari']?.toString() ?? '';
    final tanggal = report['tanggal']?.toString() ?? '';
    final hariTanggal = (hari.isNotEmpty && tanggal.isNotEmpty)
        ? '$hari, $tanggal'
        : (tanggal.isNotEmpty ? tanggal : '-');

    final rawLapList = (report['rekapSuhuLapanganList'] as List<dynamic>?) ?? [];
    final rawDtList = (report['rekapPengirimanDtList'] as List<dynamic>?) ?? [];
    final lapanganList = rawLapList.isNotEmpty
        ? rawLapList.asMap().entries.map((e) {
            final m = Map<String, dynamic>.from(e.value as Map);
            if ((m['waktuAntrian'] == null || m['waktuAntrian'].toString().isEmpty) &&
                e.key < rawDtList.length &&
                rawDtList[e.key] is Map) {
              m['waktuAntrian'] = (rawDtList[e.key] as Map)['waktuAntrian'];
            }
            return m;
          }).toList()
        : (rawDtList.isNotEmpty
            ? rawDtList.map((m) => {
                'nomorKendaraan': m['nomorKendaraan'],
                'jamDatang': m['jamDatangLap'] ?? m['jamDatang'],
                'suhuDatang': m['suhuDatang'],
                'suhu': m['suhuLap'] ?? m['suhu'],
                'suhuLap': m['suhuLap'] ?? m['suhu'],
                'jamMulaiTuang': m['jamMulaiTuang'],
                'jamSelesaiTuang': m['jamSelesaiTuang'],
                'suhuPemadatanAkhir': m['suhuPemadatanAkhir'],
                'jamPulang': m['jamPulangLap'] ?? m['jamPulang'],
                'waktuAntrian': m['waktuAntrian'],
              }).toList()
            : []);

    final rows = PlatNomorUtil.computeDataPerjalananRows(
      lapanganList: lapanganList,
      ampList: (report['rekapSuhuAmpList'] as List<dynamic>?) ?? [],
      tonaseList: (report['rekapTonaseAspalList'] as List<dynamic>?) ?? [],
      jarakKm: jarakKm,
    );

    final double totalTonase = rows.fold(0.0, (sum, r) => sum + (r['beratAc'] as double));

    const colWidths = <int, TableColumnWidth>{
      0: FixedColumnWidth(28), // No [a]
      1: FixedColumnWidth(34), // HURUF DEPAN [b]
      2: FixedColumnWidth(50), // ANGKA [c]
      3: FixedColumnWidth(40), // HURUF BELAKANG [d]
      4: FixedColumnWidth(34), // RIT [e]
      5: FixedColumnWidth(56), // DARI AMP [f]
      6: FixedColumnWidth(56), // TIBA LOKASI [g]
      7: FixedColumnWidth(56), // DARI LOKASI [h]
      8: FixedColumnWidth(56), // TIBA AMP [i]
      9: FixedColumnWidth(66), // WAKTU BRKT [j]
      10: FixedColumnWidth(62), // WAKTU ANTRI [k]
      11: FixedColumnWidth(62), // WAKTU HAMPAR [l]
      12: FixedColumnWidth(66), // WAKTU PULANG [m]
      13: FixedColumnWidth(62), // TOTAL JAM [n]
      14: FixedColumnWidth(44), // SUHU AMP [o]
      15: FixedColumnWidth(46), // SUHU LOKASI [p]
      16: FixedColumnWidth(46), // SELISIH SUHU [q]
      17: FixedColumnWidth(62), // TURUN/JAM [r]
      18: FixedColumnWidth(66), // KEC. BRKT [s]
      19: FixedColumnWidth(66), // KEC. PULANG [t]
      20: FixedColumnWidth(64), // BERAT AC [u]
    };

    final headers = [
      'No',
      'HURUF\nDEPAN',
      'ANGKA',
      'HURUF\nBLKG',
      'RIT\nKE-',
      'DARI\nAMP',
      'TIBA DI\nLOKASI',
      'DARI\nLOKASI',
      'TIBA\nDI AMP',
      'WAKTU\nBRKT (J)',
      'WAKTU\nANTRI',
      'WAKTU\nHAMPAR',
      'WAKTU\nPLNG (J)',
      'TOTAL\n(JAM)',
      'SUHU\nAMP',
      'SUHU\nLOK.',
      'SELISIH\nSUHU',
      'TURUN /\nJAM',
      'KEC. BRKT\n(KM/JAM)',
      'KEC. PLNG\n(KM/JAM)',
      'BERAT AC\n(TON)',
    ];

    final subLetters = [
      'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j',
      'k', 'l', 'm', 'n', 'o', 'p', 'q', 'r', 's', 't', 'u'
    ];

    final tableRows = rows.isNotEmpty
        ? rows.asMap().entries.map((entry) {
            final idx = entry.key;
            final r = entry.value;
            return [
              '${idx + 1}',
              r['platePrefix']?.toString() ?? '',
              r['plateNumber']?.toString() ?? '',
              r['plateSuffix']?.toString() ?? '',
              '${r['rit'] ?? 1}',
              r['jamDariAmp']?.toString() ?? '',
              r['jamTibaLokasi']?.toString() ?? '',
              r['jamDariLokasi']?.toString() ?? '',
              r['jamTibaAmp']?.toString() ?? '',
              PlatNomorUtil.formatDecimal(r['waktuBerangkatJam'] as double, fractionDigits: 3),
              r['waktuAntrian']?.toString() ?? '0:05:00',
              r['waktuHampar']?.toString() ?? '0:08:28',
              PlatNomorUtil.formatDecimal(r['waktuPulangJam'] as double, fractionDigits: 3),
              PlatNomorUtil.formatDecimal(r['totalJam'] as double, fractionDigits: 3),
              (r['suhuAmp'] as double) > 0 ? PlatNomorUtil.formatDecimal(r['suhuAmp'] as double, fractionDigits: 0) : '-',
              (r['suhuLokasi'] as double) > 0 ? PlatNomorUtil.formatDecimal(r['suhuLokasi'] as double, fractionDigits: 0) : '-',
              (r['selisihSuhu'] as double) > 0 ? PlatNomorUtil.formatDecimal(r['selisihSuhu'] as double, fractionDigits: 0) : '-',
              (r['turunPerJam'] as double) > 0 ? PlatNomorUtil.formatDecimal(r['turunPerJam'] as double, fractionDigits: 3) : '-',
              (r['kecepatanBerangkat'] as double) > 0 ? PlatNomorUtil.formatDecimal(r['kecepatanBerangkat'] as double, fractionDigits: 3) : '-',
              (r['kecepatanPulang'] as double) > 0 ? PlatNomorUtil.formatDecimal(r['kecepatanPulang'] as double, fractionDigits: 3) : '-',
              PlatNomorUtil.formatDecimal(r['beratAc'] as double, fractionDigits: 2),
            ];
          }).toList()
        : [
            List.filled(21, '-'),
          ];

    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline, width: 1.0),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: sem.documentInk.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Judul
          Center(
            child: Text(
              'DATA PERJALANAN DT (AMP - LAPANGAN - AMP)',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: cs.onSurface,
                decoration: TextDecoration.underline,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 14),

          // Metadata Dokumen
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDocMetaRow('KEGIATAN', ':  $namaKegiatan'),
                    _buildDocMetaRow('LOKASI', ':  $lokasi'),
                    _buildDocMetaRow('PENYEDIA JASA', ':  $kontraktor'),
                    _buildDocMetaRow('PENGAWAS', ':  CV. Tata Saka Consultant'),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDocMetaRow('JENIS MATERIAL', ':  $jenisMaterial'),
                    _buildDocMetaRow('PENYEDIA (AMP)', ':  $penyediaAmp'),
                    _buildDocMetaRow('JARAK TEMPUH', ':  $jarakTempuhText'),
                    _buildDocMetaRow('HARI / TANGGAL', ':  $hariTanggal'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Tabel 21 Kolom dalam Scroll Horizontal
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 1176),
              child: Table(
                columnWidths: colWidths,
                border: TableBorder.all(color: cs.outline, width: 0.8),
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  // Baris Header 1: Nama Kolom
                  TableRow(
                    decoration: BoxDecoration(color: sem.surfaceVariant),
                    children: headers.map((h) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                      child: Text(
                        h,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 8.2, color: cs.onSurface),
                        textAlign: TextAlign.center,
                      ),
                    )).toList(),
                  ),
                  // Baris Header 2: Sub-letter (a s/d u)
                  TableRow(
                    decoration: BoxDecoration(color: sem.tableHeader),
                    children: subLetters.map((l) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                      child: Text(
                        l,
                        style: TextStyle(fontSize: 8, fontStyle: FontStyle.italic, color: sem.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    )).toList(),
                  ),
                  // Data Rows
                  ...tableRows.asMap().entries.map((rowEntry) {
                    final isStriped = rowEntry.key.isOdd;
                    final row = rowEntry.value;
                    return TableRow(
                      decoration: BoxDecoration(
                        color: isStriped ? sem.tableStripe : cs.surface,
                      ),
                      children: row.asMap().entries.map((entry) {
                        final text = entry.value;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                          child: Text(
                            text,
                            style: TextStyle(fontSize: 8.5, color: cs.onSurface),
                            textAlign: TextAlign.center,
                          ),
                        );
                      }).toList(),
                    );
                  }),
                  // Summary Total Row
                  TableRow(
                    decoration: BoxDecoration(color: sem.tableHeader),
                    children: [
                      ...List.generate(20, (cIdx) {
                        if (cIdx == 0) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                            child: Text(
                              'JUMLAH',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 8.5, color: cs.onSurface),
                              textAlign: TextAlign.center,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                        child: Text(
                          PlatNomorUtil.formatDecimal(totalTonase, fractionDigits: 2),
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 8.5, color: cs.onSurface),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Footer Lembar Rekapitulasi
          const SizedBox(height: 20),
          Divider(height: 1, color: cs.outline),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DATA PERJALANAN DT (AMP - LAPANGAN - AMP)',
                style: TextStyle(fontSize: 8.5, color: sem.textSecondary),
              ),
              Text(
                'Halaman $page dari $totalPages',
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.bold, color: cs.onSurface),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    ContractProvider? contractProvider;
    try {
      contractProvider = Provider.of<ContractProvider>(context);
    } catch (_) {
      contractProvider = null;
    }
    final liveContract = contractProvider?.contracts.firstWhere(
      (c) => c.id == widget.contract.id,
      orElse: () => widget.contract,
    ) ?? widget.contract;

    final kegiatan = (liveContract.kegiatans.isNotEmpty &&
            _currentKegiatanIndex < liveContract.kegiatans.length)
        ? liveContract.kegiatans[_currentKegiatanIndex]
        : _currentKegiatan;
    final String namaKegiatan = kegiatan?['namaKegiatan'] ?? liveContract.namaKontrak;
    final String lokasi = kegiatan?['lokasi'] ?? '-';
    final String kontraktor = kegiatan?['kontraktor'] ?? '-';
    final double kegProgress = kegiatan != null
        ? ProgressCalculator.calculateKegiatanProgress(
            kegiatan,
            contract: liveContract,
          )
        : liveContract.progressPercent;
    final reportsOnSelectedDate = _getReportsForDate(_selectedDate);

    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context);
    } catch (_) {
      userProf = null;
    }
    final isKonsultan = userProf?.isKonsultan ?? true;
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);

    final headerActions = [
      if (liveContract.kegiatans.length > 1) ...[
        PopupMenuButton<int>(
          tooltip: 'Ganti Kegiatan',
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: colorScheme.outline),
          ),
          icon: Container(
            padding: ResponsiveBreakpoints.isDesktop(context)
                ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
                : const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(
                ResponsiveBreakpoints.isDesktop(context) ? 9 : 8,
              ),
              border: Border.all(
                color: ResponsiveBreakpoints.isDesktop(context)
                    ? colorScheme.primary.withValues(alpha: 0.45)
                    : colorScheme.outline,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.swap_horiz,
                  color: colorScheme.primary,
                  size: 18,
                ),
                SizedBox(
                  width: ResponsiveBreakpoints.isDesktop(context) ? 6 : 4,
                ),
                Text(
                  'Kegiatan',
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: ResponsiveBreakpoints.isDesktop(context) ? 13 : 12,
                  ),
                ),
              ],
            ),
          ),
          onSelected: (idx) {
            setState(() {
              _currentKegiatanIndex = idx;
            });
          },
          itemBuilder: (ctx) {
            final menuCs = ctx.colorScheme;
            final menuSem = ctx.semantic;
            return liveContract.kegiatans.asMap().entries.map((e) {
              return PopupMenuItem<int>(
                value: e.key,
                child: Row(
                  children: [
                    Icon(
                      e.key == _currentKegiatanIndex ? Icons.check_circle : Icons.circle_outlined,
                      color: e.key == _currentKegiatanIndex ? menuCs.primary : menuSem.textSecondary,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        e.value['namaKegiatan'] ?? 'Kegiatan ${e.key + 1}',
                        style: TextStyle(
                          fontWeight: e.key == _currentKegiatanIndex ? FontWeight.bold : FontWeight.normal,
                          color: menuCs.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }).toList();
          },
        ),
        const SizedBox(width: 8),
      ],
    ];

    final showContractSub = liveContract.namaKontrak.trim().isNotEmpty &&
        liveContract.namaKontrak.trim().toLowerCase() !=
            namaKegiatan.trim().toLowerCase();

    final statusAndMetaChips = Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: semantic.successContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, size: 6.5, color: semantic.success),
              const SizedBox(width: 4),
              Text(
                liveContract.status == 'Selesai' ? 'Selesai' : 'Progres',
                style: TextStyle(
                  color: semantic.success,
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: semantic.accentContainer,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: semantic.accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.trending_up, size: 11.5, color: semantic.accent),
              const SizedBox(width: 4),
              Text(
                'Progres: ${kegProgress.toStringAsFixed(2)}%',
                style: TextStyle(
                  color: semantic.accent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        if (lokasi != '-')
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: semantic.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.location_on_outlined, size: 11.5, color: semantic.textSecondary),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    lokasi,
                    style: TextStyle(color: semantic.textSecondary, fontSize: 10.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        if (kontraktor != '-')
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: semantic.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person_outline, size: 11.5, color: semantic.textSecondary),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    kontraktor,
                    style: TextStyle(color: semantic.textSecondary, fontSize: 10.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    final mainBody = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card (Kegiatan & Kontrak Info) — Compact Strip
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(bottom: BorderSide(color: colorScheme.outline.withValues(alpha: 0.7))),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 20 : 14,
              vertical: 10,
            ),
            child: SakaCenteredContent(
              maxWidth: 1240,
              child: LayoutBuilder(
                builder: (context, headerConstraints) {
                  final inlineChipsOnRight =
                      isDesktop && headerConstraints.maxWidth >= 980;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: isDesktop ? 36 : 40,
                        height: isDesktop ? 36 : 40,
                        decoration: BoxDecoration(
                          color: semantic.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colorScheme.outline),
                        ),
                        child: Icon(
                          Icons.work_outline,
                          color: colorScheme.primary,
                          size: isDesktop ? 18 : 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Tooltip(
                              message: namaKegiatan,
                              child: Text(
                                namaKegiatan,
                                style: TextStyle(
                                  fontSize: isDesktop ? 14.5 : 15,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (showContractSub) ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(
                                    Icons.description_outlined,
                                    size: 12.5,
                                    color: semantic.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      liveContract.namaKontrak,
                                      style: TextStyle(
                                        color: semantic.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (!inlineChipsOnRight) ...[
                              const SizedBox(height: 5),
                              statusAndMetaChips,
                            ],
                          ],
                        ),
                      ),
                      if (inlineChipsOnRight) ...[
                        const SizedBox(width: 14),
                        Flexible(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: statusAndMetaChips,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),

          // Calendar Section with Week navigation & Green Dots for reports
          Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(bottom: BorderSide(color: colorScheme.outline.withValues(alpha: 0.7))),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 20 : 8,
                vertical: isDesktop ? 7 : 8,
              ),
              child: SakaCenteredContent(
                maxWidth: 1240,
                child: GestureDetector(
                onHorizontalDragEnd: (details) {
                  if (details.primaryVelocity != null) {
                    if (details.primaryVelocity! < -200) {
                      _goToNextWeek();
                    } else if (details.primaryVelocity! > 200) {
                      _goToPreviousWeek();
                    }
                  }
                },
                child: isDesktop
                    ? Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.chevron_left, color: colorScheme.onSurface, size: 20),
                            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                            padding: EdgeInsets.zero,
                            splashRadius: 18,
                            tooltip: 'Minggu Sebelumnya',
                            onPressed: _goToPreviousWeek,
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _selectedDate,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (picked != null) {
                                setState(() {
                                  _selectedDate = DateTime(picked.year, picked.month, picked.day);
                                  _currentWeekMonday = _getMondayOfWeek(_selectedDate);
                                });
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${_namaBulan[_selectedDate.month - 1]} ${_selectedDate.year}',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(Icons.arrow_drop_down, size: 18, color: colorScheme.primary),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.chevron_right, color: colorScheme.onSurface, size: 20),
                            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                            padding: EdgeInsets.zero,
                            splashRadius: 18,
                            tooltip: 'Minggu Selanjutnya',
                            onPressed: _goToNextWeek,
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 1,
                            height: 28,
                            color: colorScheme.outline.withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Row(
                              children: List.generate(7, (i) {
                                final dayDate = _currentWeekMonday.add(Duration(days: i));
                                final dayName = _namaHariSingkat[i];
                                return Expanded(
                                  child: Center(
                                    child: _buildDayItem(dayName, dayDate, compact: true),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          // Month Header with Nav Buttons
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.chevron_left, color: colorScheme.onSurface, size: 22),
                                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                                  padding: EdgeInsets.zero,
                                  splashRadius: 18,
                                  tooltip: 'Minggu Sebelumnya',
                                  onPressed: _goToPreviousWeek,
                                ),
                                Flexible(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate: _selectedDate,
                                        firstDate: DateTime(2020),
                                        lastDate: DateTime(2035),
                                      );
                                      if (picked != null) {
                                        setState(() {
                                          _selectedDate = DateTime(picked.year, picked.month, picked.day);
                                          _currentWeekMonday = _getMondayOfWeek(_selectedDate);
                                        });
                                      }
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '${_namaBulan[_selectedDate.month - 1]} ${_selectedDate.year}',
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.bold,
                                                color: colorScheme.onSurface,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Icon(Icons.arrow_drop_down, color: colorScheme.primary, size: 20),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.chevron_right, color: colorScheme.onSurface, size: 22),
                                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                                  padding: EdgeInsets.zero,
                                  splashRadius: 18,
                                  tooltip: 'Minggu Selanjutnya',
                                  onPressed: _goToNextWeek,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          // 7 Days of the Week
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: List.generate(7, (i) {
                                final dayDate = _currentWeekMonday.add(Duration(days: i));
                                final dayName = _namaHariSingkat[i];
                                return _buildDayItem(dayName, dayDate, compact: true);
                              }),
                            ),
                          ),
                        ],
                      ),
                ),
              ),
            ),

            // Date Subtitle
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
              child: SakaCenteredContent(
                maxWidth: 1240,
                child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${_namaHariPanjang[_selectedDate.weekday - 1]}, ${_selectedDate.day.toString().padLeft(2, '0')} ${_namaBulan[_selectedDate.month - 1]} ${_selectedDate.year}',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (reportsOnSelectedDate.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${reportsOnSelectedDate.length} Laporan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ],
                ),
              ),
            ),

            // Report Content List OR Empty State
            Expanded(
              child: reportsOnSelectedDate.isNotEmpty
                  ? ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                      itemCount: reportsOnSelectedDate.length,
                      itemBuilder: (context, index) {
                        final report = reportsOnSelectedDate[index];
                        return SakaCenteredContent(
                          maxWidth: 1240,
                          child: _buildReportItem(report, index, isKonsultan: isKonsultan),
                        );
                      },
                    )
                  : Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 56,
                              color: semantic.textSecondary.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Tidak ada laporan pada hari ini',
                              style: TextStyle(
                                color: semantic.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (isKonsultan) ...[
                              const SizedBox(height: 18),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => BuatLaporanScreen(
                                        initialContract: widget.contract,
                                        initialKegiatanIndex: _currentKegiatanIndex,
                                        initialDate: _selectedDate,
                                      ),
                                    ),
                                  );
                                  if (result == true && mounted) {
                                    setState(() {});
                                  }
                                },
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Buat Laporan untuk Hari Ini'),
                                style: ResponsiveBreakpoints.isDesktop(context)
                                    ? WebButtonStyles.primary(
                                        context,
                                        size: WebButtonSize.card,
                                      )
                                    : ElevatedButton.styleFrom(
                                        backgroundColor: colorScheme.primary,
                                        foregroundColor: colorScheme.onPrimary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                      ),
                              ),
                            ],
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
            ),
        ],
      );

    if (isDesktop) {
      return WebDashboardLayout(
        title: 'Laporan Harian: $namaKegiatan',
        activeMenu: 'laporan_harian',
        showBackButton: true,
        actions: headerActions,
        child: mainBody,
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => goBackOrParent(context, '/laporan/data'),
        ),
        title: Text(
          'Laporan Harian',
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        actions: headerActions,
      ),
      body: mainBody,
    );
  }

  Widget _buildDayItem(String dayName, DateTime date, {bool compact = false}) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    final isDark = context.isDarkMode;
    final bool isSelected = _isSameDay(date, _selectedDate);
    final bool hasReport = _hasReportOnDate(date);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _selectedDate = date;
        });
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 1 : 0,
          vertical: compact ? 2 : 0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              dayName,
              style: TextStyle(
                fontSize: compact ? 10.5 : 12,
                color: isSelected ? cs.primary : sem.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
            SizedBox(height: compact ? 3 : 8),
            Container(
              width: compact ? 28 : 38,
              height: compact ? 28 : 38,
              decoration: BoxDecoration(
                color: isSelected ? cs.primary : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  date.day.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontSize: compact ? 12.5 : 14,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? cs.onPrimary : cs.onSurface,
                  ),
                ),
              ),
            ),
            SizedBox(height: compact ? 3 : 4),
            // Green Dot for Report marker (titik warna hijau indikator laporan)
            Container(
              width: compact ? 6 : 7,
              height: compact ? 6 : 7,
              decoration: BoxDecoration(
                color: hasReport ? sem.success : Colors.transparent,
                shape: BoxShape.circle,
                boxShadow: (hasReport && !isDark)
                    ? [
                        BoxShadow(
                          color: sem.success.withValues(alpha: 0.5),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : const [],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportItem(Map<String, dynamic> report, int index, {bool isKonsultan = true}) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    return SakaSurfaceCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.zero,
      enableHover: true,
      accentTopColor: sem.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header File Dokumen Laporan
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: sem.surfaceVariant,
              border: Border(bottom: BorderSide(color: cs.outline.withValues(alpha: 0.7))),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: cs.outline),
                  ),
                  child: Icon(Icons.description, color: cs.primary, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Laporan Pengawasan Harian',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: cs.onSurface,
                            ),
                          ),
                          SakaStatusBadge(
                            label: report['status'] ?? 'Terverifikasi',
                            foregroundColor: sem.success,
                            backgroundColor: sem.successContainer,
                            icon: Icons.check_circle,
                            fontSize: 10.5,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${report['tanggalFormatted'] ?? report['tanggal']} • ${report['auditor'] ?? 'CV. Tata Saka'}',
                        style: TextStyle(color: sem.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Content Preview
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _buildReportChip(Icons.location_on_outlined, report['lokasiSta'] ?? '-'),
                    _buildReportChip(Icons.wb_sunny_outlined, report['cuaca'] ?? 'Cerah'),
                    if (report['customFields'] != null && (report['customFields'] as List).isNotEmpty)
                      _buildReportChip(Icons.extension_outlined, '${(report['customFields'] as List).length} Field Kustom'),
                    if (report['hasRekapitulasiAspal'] == true ||
                        report['hasRekapPerjalananDt'] == true ||
                        report['hasRekapSuhuLapangan'] == true)
                      _buildReportChip(Icons.local_shipping_outlined, 'Pengawasan Aspal & DT'),
                    if (report['hasRekapBeton'] == true || report['hasRekapitulasiBeton'] == true)
                      _buildReportChip(Icons.domain_outlined, 'Pengecoran Beton Ready Mix'),
                    _buildReportChip(Icons.photo_camera_outlined, '${report['fotoCount'] ?? 0} Foto'),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Temuan Lapangan:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: cs.onSurface)),
                const SizedBox(height: 4),
                Text(
                  report['temuan'] ?? '-',
                  style: TextStyle(color: cs.onSurface, fontSize: 13, height: 1.4),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                Text('Instruksi kepada Kontraktor:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: cs.onSurface)),
                const SizedBox(height: 4),
                Text(
                  report['instruksi'] ?? '-',
                  style: TextStyle(color: cs.onSurface, fontSize: 13, height: 1.4),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: cs.outline),
                const SizedBox(height: 12),
                if (ResponsiveBreakpoints.isDesktop(context))
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (isKonsultan) ...[
                          WebActionButton(
                            label: 'Edit',
                            tooltip: 'Edit Laporan',
                            icon: Icons.edit_outlined,
                            variant: WebButtonVariant.secondary,
                            size: WebButtonSize.card,
                            onPressed: () => _editReport(report),
                          ),
                          WebIconActionButton(
                            icon: Icons.delete_outline,
                            tooltip: 'Hapus Laporan',
                            isDanger: true,
                            size: WebButtonSize.card,
                            onPressed: () => _confirmDeleteReport(report['id']),
                          ),
                        ],
                        WebActionButton(
                          label: 'Buka & Lihat Dokumen Laporan',
                          icon: Icons.remove_red_eye_outlined,
                          variant: WebButtonVariant.primary,
                          size: WebButtonSize.card,
                          onPressed: () => _showDetailLaporanModal(report),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showDetailLaporanModal(report),
                          icon: const Icon(
                            Icons.remove_red_eye_outlined,
                            size: 16,
                          ),
                          label: const Text('Buka & Lihat Dokumen Laporan'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: cs.primary,
                            side: BorderSide(color: cs.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      if (isKonsultan) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          icon: Icon(
                            Icons.edit_outlined,
                            color: cs.primary,
                            size: 20,
                          ),
                          tooltip: 'Edit Laporan',
                          onPressed: () => _editReport(report),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: sem.danger,
                            size: 20,
                          ),
                          tooltip: 'Hapus Laporan',
                          onPressed: () => _confirmDeleteReport(report['id']),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportChip(IconData icon, String label) {
    final cs = context.colorScheme;
    final sem = context.semantic;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: sem.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: cs.primary),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: cs.onSurface),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
