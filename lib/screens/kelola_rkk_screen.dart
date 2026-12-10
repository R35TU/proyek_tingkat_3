import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/utils/rupiah_input_formatter.dart';
import 'package:tata_saka_app/widgets/clean_text_form_field.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

class KelolaRkkScreen extends StatefulWidget {
  final ContractModel contract;
  final int kegiatanIndex;
  final bool? readOnly;
  final bool isEmbedded;

  const KelolaRkkScreen({
    super.key,
    required this.contract,
    required this.kegiatanIndex,
    this.readOnly,
    this.isEmbedded = false,
  });

  /// Format angka ke Rupiah dengan penanganan desimal sen (contoh: Rp 288.350.703,03)
  /// Jika [forceDecimals] bernilai true, nominal bulat tetap menyertakan ',00' (contoh: Rp 288.350.000,00)
  static String formatRupiah(num value, {bool forceDecimals = false}) {
    if (value == 0) return forceDecimals ? 'Rp 0,00' : 'Rp 0';
    final isNegative = value < 0;
    final absVal = value.abs();
    final parts = absVal.toStringAsFixed(2).split('.');
    final intPart = num.tryParse(parts[0]) ?? 0;
    final formattedInt = RupiahUtil.formatNumber(intPart);
    final decPart = parts.length > 1 ? parts[1] : '00';

    String result;
    if (forceDecimals || (decPart.isNotEmpty && decPart != '00')) {
      result = 'Rp $formattedInt,$decPart';
    } else {
      result = 'Rp $formattedInt';
    }
    return isNegative ? '-$result' : result;
  }

  @override
  State<KelolaRkkScreen> createState() => _KelolaRkkScreenState();
}

class _KelolaRkkScreenState extends State<KelolaRkkScreen> {
  late List<Map<String, dynamic>> _rkkDivisiList;
  late String _namaKegiatan;
  late double _nilaiKontrakKegiatan;
  bool _isModified = false;

  static const List<String> _romanNumerals = [
    'I',
    'II',
    'III',
    'IV',
    'V',
    'VI',
    'VII',
    'VIII',
    'IX',
    'X',
    'XI',
    'XII',
    'XIII',
    'XIV',
    'XV',
    'XVI',
    'XVII',
    'XVIII',
    'XIX',
    'XX',
  ];

  static String toRoman(int number) {
    if (number >= 1 && number <= _romanNumerals.length) {
      return _romanNumerals[number - 1];
    }
    return '$number';
  }

  /// Preset divisi standar PU / Bina Marga
  static const List<Map<String, String>> _standardDivisions = [
    {'nomor': '1', 'romawi': 'I', 'nama': 'DIVISI I. UMUM', 'short': 'UMUM'},
    {
      'nomor': '2',
      'romawi': 'II',
      'nama': 'DIVISI 2. DRAINASE',
      'short': 'DRAINASE',
    },
    {
      'nomor': '3',
      'romawi': 'III',
      'nama': 'DIVISI 3. PEKERJAAN TANAH & GEOSINTETIK',
      'short': 'PEKERJAAN TANAH',
    },
    {
      'nomor': '4',
      'romawi': 'IV',
      'nama': 'DIVISI 4. PEKERJAAN PREVENTIF',
      'short': 'PREVENTIF',
    },
    {
      'nomor': '5',
      'romawi': 'V',
      'nama': 'DIVISI 5. PERKERASAN BERBUTIR',
      'short': 'PERKERASAN BERBUTIR',
    },
    {
      'nomor': '6',
      'romawi': 'VI',
      'nama': 'DIVISI 6. PERKERASAN ASPAL',
      'short': 'PERKERASAN ASPAL',
    },
    {
      'nomor': '7',
      'romawi': 'VII',
      'nama': 'DIVISI 7 STRUKTUR',
      'short': 'STRUKTUR',
    },
    {
      'nomor': '8',
      'romawi': 'VIII',
      'nama': 'DIVISI 8. REHABILITASI JEMBATAN',
      'short': 'REHAB. JEMBATAN',
    },
    {
      'nomor': '9',
      'romawi': 'IX',
      'nama': 'DIVISI 9. PEKERJAAN HARIAN & LAIN-LAIN',
      'short': 'PEKERJAAN HARIAN',
    },
    {
      'nomor': '10',
      'romawi': 'X',
      'nama': 'DIVISI 10. PEMELIHARAAN KINERJA',
      'short': 'PEMELIHARAAN KINERJA',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadRkkData();
  }

  void _loadRkkData() {
    final keg = widget.contract.kegiatans[widget.kegiatanIndex];
    _namaKegiatan = keg['namaKegiatan'] ?? widget.contract.namaKontrak;

    final kegNilaiStr =
        keg['nilaiKontrak']?.toString() ?? widget.contract.nilaiKontrak;
    _nilaiKontrakKegiatan = RupiahUtil.parseToDouble(kegNilaiStr);

    final rawRkk =
        (keg['rkkKontrakAwal'] != null &&
            (keg['rkkKontrakAwal'] as List).isNotEmpty)
        ? keg['rkkKontrakAwal']
        : keg['rkkDivisiList'];
    if (rawRkk != null && (rawRkk as List).isNotEmpty) {
      _rkkDivisiList = (rawRkk as List).map((entry) {
        final dMap = Map<String, dynamic>.from(entry);
        if (dMap['nomorRomawi'] == null ||
            dMap['nomorRomawi'].toString().trim().isEmpty) {
          dMap['nomorRomawi'] = 'I';
        }
        final items = (dMap['items'] as List? ?? []).map((it) {
          final itMap = Map<String, dynamic>.from(it);
          if (!itMap.containsKey('volume') && itMap.containsKey('volumeCCO')) {
            itMap['volume'] = itMap['volumeCCO'];
          }
          if (!itMap.containsKey('volumeCCO') && itMap.containsKey('volume')) {
            itMap['volumeCCO'] = itMap['volume'];
          }
          return itMap;
        }).toList();
        dMap['items'] = items;
        return dMap;
      }).toList();
    } else {
      _rkkDivisiList = [];
    }

    // Inisialisasi fallback nilai kontrak jika belum pernah diinput sama sekali
    if (_nilaiKontrakKegiatan == 0 && _totalHargaRkk > 0) {
      _nilaiKontrakKegiatan = _totalHargaRkk;
    }

    // Otomatis hitung ulang seluruh bobot dengan presisi penuh saat data dimuat,
    // sehingga data lama yang tersimpan dengan pembagi tidak konsisten langsung terkalibrasi
    if (_totalHargaRkk > 0) {
      _recalculateAllBobot(notify: false);
    }
  }

  /// Format angka ke Rupiah dengan penanganan desimal sen (contoh: Rp 288.350.703,03)
  static String formatRupiah(num value, {bool forceDecimals = false}) =>
      KelolaRkkScreen.formatRupiah(value, forceDecimals: forceDecimals);

  /// Parse input angka desimal atau nominal rupiah secara fleksibel
  static double parseNumberInput(String text) {
    if (text.trim().isEmpty) return 0.0;
    final clean = text.trim().replaceAll('Rp', '').replaceAll(' ', '');
    if (RegExp(r'^\d+(\.\d+)?$').hasMatch(clean)) {
      return double.tryParse(clean) ?? 0.0;
    }
    return RupiahUtil.parseToDouble(clean);
  }

  /// Nilai pembagi (denominator) tetap untuk perhitungan bobot pekerjaan.
  /// Rumus: Bobot Pekerjaan (%) = (Total Harga Item / Nilai Kontrak Kegiatan) * 100%
  /// Nilai Kontrak Kegiatan menjadi acuan tetap, bukan total RAB yang sudah diinput.
  double _getEffectiveDivisor() {
    if (_nilaiKontrakKegiatan > 0) {
      return _nilaiKontrakKegiatan;
    }
    final totalRkk = _totalHargaRkk;
    return totalRkk > 0 ? totalRkk : 0.0;
  }

  double get _totalHargaRkk {
    double total = 0.0;
    for (final div in _rkkDivisiList) {
      final items = div['items'] as List? ?? [];
      for (final item in items) {
        final th = (item['totalHarga'] as num?)?.toDouble() ?? 0.0;
        if (th > 0) {
          total += th;
        } else {
          final hs = (item['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
          final vol =
              (item['volume'] ?? item['volumeCCO'] as num?)?.toDouble() ?? 0.0;
          total += (hs * vol);
        }
      }
    }
    return total;
  }

  double get _totalBobot {
    final divisor = _getEffectiveDivisor();
    if (divisor <= 0) return 0.0;
    return (_totalHargaRkk / divisor) * 100.0;
  }

  int get _totalItems {
    int count = 0;
    for (final div in _rkkDivisiList) {
      count += (div['items'] as List? ?? []).length;
    }
    return count;
  }

  double _getDivisiSubtotalHarga(Map<String, dynamic> div) {
    double total = 0.0;
    final items = div['items'] as List? ?? [];
    for (final item in items) {
      final th = (item['totalHarga'] as num?)?.toDouble() ?? 0.0;
      if (th > 0) {
        total += th;
      } else {
        final hs = (item['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
        final vol =
            (item['volume'] ?? item['volumeCCO'] as num?)?.toDouble() ?? 0.0;
        total += (hs * vol);
      }
    }
    return total;
  }

  double _getDivisiSubtotalBobot(Map<String, dynamic> div) {
    final divisor = _getEffectiveDivisor();
    if (divisor <= 0) return 0.0;
    final subtotalHarga = _getDivisiSubtotalHarga(div);
    return (subtotalHarga / divisor) * 100.0;
  }

  void _recalculateAllBobot({bool notify = true}) {
    final divisor = _getEffectiveDivisor();

    if (divisor > 0) {
      for (final div in _rkkDivisiList) {
        final rawItems = div['items'] as List? ?? [];
        for (final item in rawItems) {
          final itMap = item is Map<String, dynamic>
              ? item
              : Map<String, dynamic>.from(item as Map);
          final hs = (itMap['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
          final vol =
              (itMap['volume'] ?? itMap['volumeCCO'] as num?)?.toDouble() ??
              0.0;
          final itemTotal =
              (itMap['totalHarga'] as num?)?.toDouble() ?? (hs * vol);

          if (itemTotal > 0) {
            // Perhitungan bobot presisi penuh (tanpa pembulatan awal)
            itMap['nilaiBobot'] = (itemTotal / divisor) * 100.0;
          } else {
            itMap['nilaiBobot'] = 0.0;
          }
        }
      }
    }

    if (notify && mounted) {
      setState(() {
        _isModified = true;
      });
      final totalBobotStr = _totalBobot.toStringAsFixed(3);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Seluruh nilai bobot berhasil dihitung ulang otomatis (Total: $totalBobotStr%).',
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  void _saveRkk() {
    final keg = widget.contract.kegiatans[widget.kegiatanIndex];

    // Hitung ulang seluruh bobot dengan presisi penuh sebelum disimpan
    _recalculateAllBobot(notify: false);

    // 1. Simpan selalu ke rkkKontrakAwal sebagai Master Baseline
    keg['rkkKontrakAwal'] = _rkkDivisiList;

    final adds = (keg['addendums'] as List?) ?? [];
    if (adds.isEmpty) {
      // Jika belum ada Addendum CCO, RKK operasional adalah Kontrak Awal
      keg['rkkDivisiList'] = _rkkDivisiList;
      // CATATAN PENTING: Nilai kontrak awal (keg['nilaiKontrak']) adalah acuan tetap,
      // TIDAK BOLEH ditimpa secara otomatis oleh akumulasi RAB agar nilai awal tidak floating.
      // Hanya diinisialisasi jika nilaiKontrak awal masih kosong sama sekali.
      final currentNilaiStr = keg['nilaiKontrak']?.toString().trim() ?? '';
      if (currentNilaiStr.isEmpty || currentNilaiStr == 'Rp 0' || currentNilaiStr == '0') {
        final totalRkk = _totalHargaRkk;
        if (totalRkk > 0) {
          keg['nilaiKontrak'] = formatRupiah(totalRkk);
          _nilaiKontrakKegiatan = totalRkk;
        }
      }
    } else {
      // Jika sudah ada Addendum CCO, sinkronkan baseline baru ke seluruh Addendum tanpa menghapus Addendum
      _syncAddendumsWithNewBaseline(keg, _rkkDivisiList);
    }

    context.read<ContractProvider>().updateContract(widget.contract);
    try {
      final timeline = context.read<TimelineProvider>();
      final kName = keg['namaKegiatan']?.toString() ?? '';
      final kontraktor = keg['kontraktor']?.toString() ?? '';
      final dinas = widget.contract.instansiDinas.isNotEmpty
          ? widget.contract.instansiDinas.first
          : 'DPU-PR Kab. Purbalingga';
      timeline.logEvent(
        actorName: UserProfileProvider.actorNameOf(context),
        actorRole: UserProfileProvider.actorRoleOf(context),
        actionType: 'UPDATE',
        entityType: 'RKK',
        contractId: widget.contract.id,
        contractName: widget.contract.namaKontrak,
        kegiatanName: kName,
        kontraktorName: kontraktor,
        dinasName: dinas,
        title: 'Pembaruan Master RKK: $kName',
        description:
            'Data Master Rencana Kerja Kontrak (RKK) diperbarui ke sistem (Total ${keg['nilaiKontrak'] ?? 'disesuaikan'}).',
      );
    } catch (_) {}
    setState(() {
      _isModified = false;
    });

    final semantic = context.semantic;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: semantic.onSuccess,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                adds.isEmpty
                    ? 'Rincian Kuantitas Pekerjaan & Nilai Kontrak berhasil disimpan.'
                    : 'Master Kontrak Awal berhasil diperbarui & disinkronkan ke Addendum (${adds.length} CCO tetap aktif).',
                style: TextStyle(color: semantic.onSuccess),
              ),
            ),
          ],
        ),
        backgroundColor: semantic.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    Navigator.pop(context, true);
  }

  /// Menyelaraskan seluruh Addendum (CCO) yang telah dibuat dengan baseline Kontrak Awal yang baru diedit,
  /// tanpa menghapus Addendum atau volume perubahan lapangan yang sudah tercatat pada Addendum.
  void _syncAddendumsWithNewBaseline(
    Map<String, dynamic> keg,
    List<Map<String, dynamic>> newBaseline,
  ) {
    final rawAdds = keg['addendums'] as List?;
    if (rawAdds == null || rawAdds.isEmpty) return;

    final adds = rawAdds
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    List<Map<String, dynamic>> currentBase = newBaseline;

    for (int addIdx = 0; addIdx < adds.length; addIdx++) {
      final addMap = Map<String, dynamic>.from(adds[addIdx]);
      final oldAddRkk = (addMap['rkkDivisiList'] as List? ?? [])
          .map((d) => Map<String, dynamic>.from(d as Map))
          .toList();

      // Buat lookup item dari oldAddRkk
      final Map<String, Map<String, dynamic>> oldAddItems = {};
      for (final div in oldAddRkk) {
        final items = (div['items'] as List? ?? []);
        for (final it in items) {
          final itMap = Map<String, dynamic>.from(it as Map);
          final id = (itMap['id'] ?? '').toString().trim();
          final noMata = (itMap['noMataPembayaran'] ?? '').toString().trim();
          final uraian = (itMap['uraian'] ?? '')
              .toString()
              .trim()
              .toLowerCase();
          if (id.isNotEmpty) oldAddItems['id:$id'] = itMap;
          if (noMata.isNotEmpty) oldAddItems['no:$noMata'] = itMap;
          if (uraian.isNotEmpty) oldAddItems['u:$uraian'] = itMap;
        }
      }

      // Bangun ulang rkkDivisiList addendum berdasarkan struktur baseline baru
      final List<Map<String, dynamic>> syncedDivList = [];
      double addendumGrandTotal = 0.0;

      // Pass 1: Masukkan item-item baseline dengan mempertahankan volume penyesuaian CCO jika ada
      for (final baseDiv in currentBase) {
        final divNomor = baseDiv['nomorRomawi'] ?? 'I';
        final divNama = baseDiv['namaDivisi'] ?? '';
        final baseItems = (baseDiv['items'] as List? ?? []);

        final List<Map<String, dynamic>> syncedItems = [];
        for (final bIt in baseItems) {
          final bMap = Map<String, dynamic>.from(bIt as Map);
          final bId = (bMap['id'] ?? '').toString().trim();
          final bNo = (bMap['noMataPembayaran'] ?? '').toString().trim();
          final bUr = (bMap['uraian'] ?? '').toString().trim().toLowerCase();
          final bHarga = (bMap['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
          final bVol =
              (bMap['volume'] ?? bMap['volumeCCO'] as num?)?.toDouble() ?? 0.0;

          // Temukan apakah item ini memiliki catatan penyesuaian di addendum sebelumnya
          Map<String, dynamic>? match;
          if (bId.isNotEmpty && oldAddItems.containsKey('id:$bId')) {
            match = oldAddItems['id:$bId'];
          } else if (bNo.isNotEmpty && oldAddItems.containsKey('no:$bNo')) {
            match = oldAddItems['no:$bNo'];
          } else if (bUr.isNotEmpty && oldAddItems.containsKey('u:$bUr')) {
            match = oldAddItems['u:$bUr'];
          }

          double finalVol = bVol;
          if (match != null) {
            final oldVol =
                (match['volume'] ?? match['volumeCCO'] as num?)?.toDouble() ??
                0.0;
            // Pertahankan volume CCO yang sudah ditetapkan di addendum
            finalVol = oldVol;
          }

          final th = bHarga * finalVol;
          addendumGrandTotal += th;

          syncedItems.add(<String, dynamic>{
            ...bMap,
            'volume': finalVol,
            'volumeCCO': finalVol,
            'totalHarga': th,
            'nilaiBobot': 0.0,
          });
        }

        syncedDivList.add({
          'nomorRomawi': divNomor,
          'namaDivisi': divNama,
          'items': syncedItems,
        });
      }

      // Cek apakah ada item khusus yang hanya dibuat di addendum (pekerjaan baru CCO)
      for (final oldDiv in oldAddRkk) {
        final oldDivNomor = oldDiv['nomorRomawi'] ?? 'I';
        final oldDivNama = oldDiv['namaDivisi'] ?? '';
        final oldItems = (oldDiv['items'] as List? ?? []);

        for (final oldIt in oldItems) {
          final itMap = Map<String, dynamic>.from(oldIt as Map);
          final oId = (itMap['id'] ?? '').toString().trim();
          final oNo = (itMap['noMataPembayaran'] ?? '').toString().trim();
          final oUr = (itMap['uraian'] ?? '').toString().trim().toLowerCase();

          bool existsInBase = false;
          for (final bDiv in currentBase) {
            for (final bIt in (bDiv['items'] as List? ?? [])) {
              final bId = (bIt['id'] ?? '').toString().trim();
              final bNo = (bIt['noMataPembayaran'] ?? '').toString().trim();
              final bUr = (bIt['uraian'] ?? '').toString().trim().toLowerCase();
              if ((oId.isNotEmpty && oId == bId) ||
                  (oNo.isNotEmpty && oNo == bNo) ||
                  (oUr.isNotEmpty && oUr == bUr)) {
                existsInBase = true;
                break;
              }
            }
            if (existsInBase) break;
          }

          if (!existsInBase) {
            final targetDivIdx = syncedDivList.indexWhere(
              (d) =>
                  d['nomorRomawi'].toString().trim().toUpperCase() ==
                  oldDivNomor.toString().trim().toUpperCase(),
            );
            if (targetDivIdx == -1) {
              syncedDivList.add({
                'nomorRomawi': oldDivNomor,
                'namaDivisi': oldDivNama,
                'items': [itMap],
              });
            } else {
              (syncedDivList[targetDivIdx]['items'] as List).add(itMap);
            }
            addendumGrandTotal +=
                (itMap['totalHarga'] as num?)?.toDouble() ?? 0.0;
          }
        }
      }

      // Pass 2: Hitung ulang nilaiBobot per item berdasarkan addendumGrandTotal dengan presisi penuh
      final divisor = addendumGrandTotal > 0 ? addendumGrandTotal : 1.0;
      for (final div in syncedDivList) {
        for (final it in (div['items'] as List)) {
          final th = (it['totalHarga'] as num?)?.toDouble() ?? 0.0;
          it['nilaiBobot'] = (th / divisor) * 100.0;
        }
      }

      addMap['rkkDivisiList'] = syncedDivList;
      adds[addIdx] = addMap;
      currentBase = syncedDivList;
    }

    keg['addendums'] = adds;
    final latestAdd = adds.last;
    keg['rkkDivisiList'] = latestAdd['rkkDivisiList'];
    // JANGAN timpa keg['nilaiKontrak'] awal agar nilai kontrak awal tetap menjadi acuan tetap
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BOTTOM SHEET: TAMBAH / UBAH DIVISI (OPSI A: PRESET PU + EDIT MANUAL BEBAS)
  // ─────────────────────────────────────────────────────────────────────────
  void _showAddEditDivisiSheet({int? index}) {
    final isEdit = index != null;
    String currentRoman = isEdit
        ? (_rkkDivisiList[index]['nomorRomawi']?.toString().toUpperCase() ??
              'I')
        : toRoman(_rkkDivisiList.length + 1);

    final existingFullName = isEdit
        ? (_rkkDivisiList[index]['namaDivisi']?.toString() ?? '')
        : '';

    final romawiCtrl = TextEditingController(text: currentRoman);
    final namaDivisiCtrl = TextEditingController(text: existingFullName);

    final sheetColorScheme = context.colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetColorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: sheetColorScheme.outline),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final colorScheme = ctx.colorScheme;
          final semantic = ctx.semantic;
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Grabber
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Header & Roman Badge
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'DIVISI ${romawiCtrl.text.trim().isEmpty ? currentRoman : romawiCtrl.text.trim().toUpperCase()}',
                          style: TextStyle(
                            color: colorScheme.onPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isEdit
                              ? 'Ubah Divisi Pekerjaan'
                              : 'Tambah Divisi Pekerjaan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Urutan divisi dapat melompat sesuai dengan jenis pekerjaan proyek Anda. Pilih preset standar PU atau edit langsung di bawah.',
                    style: TextStyle(
                      fontSize: 12,
                      color: semantic.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Pilihan Cepat Standar PU / Bina Marga (Scrollable & Responsive)
                  Text(
                    'Pilihan Cepat Standar Bina Marga (PU):',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _standardDivisions.map((preset) {
                        final pRom = preset['romawi']!;
                        final pNom = preset['nomor']!;
                        final pNam = preset['nama']!;
                        final pShort = preset['short']!;
                        final isSelected =
                            romawiCtrl.text.trim().toUpperCase() == pRom;

                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () {
                              setSheetState(() {
                                romawiCtrl.text = pRom;
                                namaDivisiCtrl.text = pNam;
                                currentRoman = pRom;
                              });
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colorScheme.primary
                                    : semantic.surfaceVariant,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? colorScheme.primary
                                      : colorScheme.outline,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Divisi $pNom ($pRom)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                      color: isSelected
                                          ? colorScheme.onPrimary
                                          : colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    pShort,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w500,
                                      color: isSelected
                                          ? colorScheme.onPrimary.withValues(alpha: 0.78)
                                          : semantic.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Kolom Input Langsung (Dapat diedit bebas kapan saja)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 100,
                        child: CleanTextFormField(
                          controller: romawiCtrl,
                          label: 'No. Romawi *',
                          hintText: 'I, II, VI, VII',
                          onChanged: (val) {
                            setSheetState(() {
                              currentRoman = val.trim().toUpperCase();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CleanTextFormField(
                          controller: namaDivisiCtrl,
                          label: 'Nama / Judul Divisi *',
                          hintText: 'Misal: DIVISI 6. PERKERASAN ASPAL',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: ResponsiveBreakpoints.isDesktop(ctx)
                              ? WebButtonStyles.secondary(
                                  ctx,
                                  size: WebButtonSize.card,
                                )
                              : OutlinedButton.styleFrom(
                                  foregroundColor: semantic.textSecondary,
                                  side: BorderSide(color: colorScheme.outline),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text(
                            'Batal',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ResponsiveBreakpoints.isDesktop(ctx)
                              ? WebButtonStyles.primary(
                                  ctx,
                                  size: WebButtonSize.card,
                                )
                              : ElevatedButton.styleFrom(
                                  backgroundColor: colorScheme.primary,
                                  foregroundColor: colorScheme.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                          onPressed: () {
                            final rawName = namaDivisiCtrl.text.trim();
                            if (rawName.isEmpty) return;

                            final rom =
                                romawiCtrl.text.trim().toUpperCase().isNotEmpty
                                ? romawiCtrl.text.trim().toUpperCase()
                                : currentRoman;

                            String formattedTitle = rawName;
                            if (!formattedTitle.toUpperCase().startsWith(
                              'DIVISI',
                            )) {
                              formattedTitle = 'DIVISI $rom. $rawName';
                            }

                            setState(() {
                              if (isEdit) {
                                _rkkDivisiList[index]['nomorRomawi'] = rom;
                                _rkkDivisiList[index]['namaDivisi'] =
                                    formattedTitle;
                              } else {
                                _rkkDivisiList.add({
                                  'nomorRomawi': rom,
                                  'namaDivisi': formattedTitle,
                                  'items': <Map<String, dynamic>>[],
                                });
                              }
                              _isModified = true;
                            });
                            Navigator.pop(ctx);
                          },
                          child: Text(
                            isEdit
                                ? 'Simpan Perubahan'
                                : 'Tambahkan Divisi $currentRoman',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BOTTOM SHEET: TAMBAH / UBAH ITEM PEKERJAAN (LAYOUT ALAMI & FORMAT ELEGAN)
  // ─────────────────────────────────────────────────────────────────────────
  void _showAddEditItemSheet(int divIndex, {int? itemIndex}) {
    final isEdit = itemIndex != null;
    final items =
        _rkkDivisiList[divIndex]['items'] as List<Map<String, dynamic>>;
    final existing = isEdit ? items[itemIndex] : null;

    final noMataPembayaranCtrl = TextEditingController(
      text: existing?['noMataPembayaran']?.toString() ?? '',
    );
    final uraianCtrl = TextEditingController(
      text: existing?['uraian']?.toString() ?? '',
    );
    final satuanCtrl = TextEditingController(
      text: existing?['satuan']?.toString() ?? 'm3',
    );

    // Initial Volume
    final initialVol =
        (existing?['volume'] ?? existing?['volumeCCO'] as num?)?.toDouble() ??
        0.0;
    final volumeCtrl = TextEditingController(
      text: initialVol > 0
          ? (initialVol == initialVol.toInt()
                ? initialVol.toInt().toString()
                : initialVol.toString())
          : '',
    );

    // Initial Harga Satuan (format titik ribuan)
    final initialHs = (existing?['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
    final hargaSatuanCtrl = TextEditingController(
      text: initialHs > 0
          ? (initialHs == initialHs.toInt()
                ? RupiahUtil.formatNumber(initialHs)
                : formatRupiah(initialHs).replaceFirst('Rp ', ''))
          : '',
    );

    // Initial Total Harga
    final initialTotal =
        (existing?['totalHarga'] as num?)?.toDouble() ??
        (initialHs * initialVol);
    final totalHargaCtrl = TextEditingController(
      text: initialTotal > 0
          ? (initialTotal == initialTotal.toInt()
                ? initialTotal.toInt().toString()
                : initialTotal.toStringAsFixed(2))
          : '',
    );

    // Initial Bobot
    final initialBobot = (existing?['nilaiBobot'] as num?)?.toDouble() ?? 0.0;
    final bobotCtrl = TextEditingController(
      text: initialBobot > 0 ? initialBobot.toStringAsFixed(3) : '',
    );

    bool isCustomOverride = false;
    const commonSatuan = ['m3', 'm2', 'm1', 'Ls', 'liter', 'kg', 'Ton', 'Buah'];

    final sheetColorScheme = context.colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetColorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: sheetColorScheme.outline),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final colorScheme = ctx.colorScheme;
          final semantic = ctx.semantic;
          final isDark = ctx.isDarkMode;
          void recomputeFields() {
            final hs = parseNumberInput(hargaSatuanCtrl.text);
            final vol = parseNumberInput(volumeCtrl.text);
            final tot = hs * vol;

            if (!isCustomOverride) {
              if (tot > 0) {
                totalHargaCtrl.text = tot == tot.toInt()
                    ? tot.toInt().toString()
                    : tot.toStringAsFixed(2);
              } else if (vol == 0.0) {
                totalHargaCtrl.text = '0';
              }

              final double refTotal = _nilaiKontrakKegiatan > 0
                  ? _nilaiKontrakKegiatan
                  : (_totalHargaRkk > 0 ? _totalHargaRkk : 0.0);
              if (refTotal > 0 && tot > 0) {
                final bbt = (tot / refTotal) * 100.0;
                bobotCtrl.text = bbt.toStringAsFixed(3);
              } else if (tot == 0.0) {
                bobotCtrl.text = '0.000';
              }
            }
          }

          final liveHs = parseNumberInput(hargaSatuanCtrl.text);
          final liveVol = parseNumberInput(volumeCtrl.text);
          final liveTotal = parseNumberInput(totalHargaCtrl.text);
          final effectiveTotal = liveTotal > 0 ? liveTotal : (liveHs * liveVol);
          final liveBobot =
              double.tryParse(bobotCtrl.text.replaceAll(',', '.')) ?? 0.0;

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Grabber
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.assignment_outlined,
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
                              isEdit
                                  ? 'Ubah Item Pekerjaan (RAB)'
                                  : 'Tambah Item Pekerjaan (RAB)',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              _rkkDivisiList[divIndex]['namaDivisi'] ?? '',
                              style: TextStyle(
                                fontSize: 11.5,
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
                  const SizedBox(height: 20),

                  // ─── BAGIAN 1: IDENTITAS MATA PEMBAYARAN ───
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.surfaceVariant,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '1. IDENTITAS MATA PEMBAYARAN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: semantic.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Nomor Mata Pembayaran
                  CleanTextFormField(
                    controller: noMataPembayaranCtrl,
                    label: 'No. Mata Pembayaran *',
                    hintText: '1.2 / 2.3.(12) / Taksir',
                  ),
                  const SizedBox(height: 12),

                  // Uraian Pekerjaan
                  CleanTextFormField(
                    controller: uraianCtrl,
                    label: 'Uraian Pekerjaan *',
                    hintText: 'Contoh: Gorong-Gorong Kotak Beton Bertulang / Lapis Resap Pengikat',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 20),

                  // ─── BAGIAN 2: KUANTITAS & HARGA SATUAN ───
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.surfaceVariant,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '2. KUANTITAS & HARGA SATUAN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: semantic.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Volume & Satuan (Bersanding Alami)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: CleanTextFormField(
                          controller: volumeCtrl,
                          label: 'Volume Pekerjaan *',
                          hintText: 'Misal: 118.79 (0 jika taksiran)',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) {
                            setSheetState(() {
                              recomputeFields();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 4,
                        child: CleanTextFormField(
                          controller: satuanCtrl,
                          label: 'Satuan *',
                          hintText: 'm3, m2, Ls, liter',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Satuan Quick Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: commonSatuan.map((s) {
                        final isSel = satuanCtrl.text == s;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: Text(
                              s,
                              style: const TextStyle(fontSize: 11),
                            ),
                            backgroundColor: isSel
                                ? colorScheme.primaryContainer
                                : semantic.surfaceVariant,
                            labelStyle: TextStyle(
                              color: isSel
                                  ? colorScheme.primary
                                  : semantic.textSecondary,
                              fontWeight: isSel
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                            ),
                            padding: EdgeInsets.zero,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            side: BorderSide(
                              color: isSel
                                  ? colorScheme.primary
                                  : colorScheme.outline,
                            ),
                            onPressed: () {
                              setSheetState(() {
                                satuanCtrl.text = s;
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Harga Satuan (Rp)
                  CleanTextFormField(
                    controller: hargaSatuanCtrl,
                    label: 'Harga Satuan (Rp) *',
                    hintText: 'Misal: 25958 atau 2139059.32',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) {
                      setSheetState(() {
                        recomputeFields();
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  // ─── BAGIAN 3: LIVE SUMMARY CARD (HASIL KALKULASI ELEGAN) ───
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: semantic.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colorScheme.outline),
                      boxShadow: isDark
                          ? const []
                          : [
                              BoxShadow(
                                color: colorScheme.onSurface.withValues(alpha: 0.02),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.calculate_outlined,
                                  size: 16,
                                  color: colorScheme.onSurface,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'HASIL KALKULASI OTOMATIS',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: colorScheme.onSurface,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.successContainer,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: semantic.success.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                'Otomatis',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: semantic.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: colorScheme.outline),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TOTAL HARGA (RP)',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: semantic.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    effectiveTotal > 0
                                        ? formatRupiah(effectiveTotal)
                                        : '-',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 38,
                              color: colorScheme.outline,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'NILAI BOBOT (%)',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: semantic.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    liveBobot > 0
                                        ? '${liveBobot.toStringAsFixed(3)}%'
                                        : (bobotCtrl.text.isNotEmpty
                                              ? '${bobotCtrl.text}%'
                                              : '-'),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: semantic.success,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: colorScheme.outline),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 13,
                                color: semantic.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Rumus: Volume (${liveVol > 0 ? liveVol.toString() : '0'} ${satuanCtrl.text}) × Harga Satuan = ${formatRupiah(effectiveTotal)}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: semantic.textSecondary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Opsi Koreksi Manual (Bila Ada Pembulatan Spesifik Dokumen)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      style: ResponsiveBreakpoints.isDesktop(ctx)
                          ? WebButtonStyles.subtleText(
                              ctx,
                              size: WebButtonSize.compact,
                            )
                          : TextButton.styleFrom(
                              foregroundColor: semantic.textSecondary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                      onPressed: () {
                        setSheetState(() {
                          isCustomOverride = !isCustomOverride;
                        });
                      },
                      icon: Icon(
                        isCustomOverride ? Icons.lock_open : Icons.tune,
                        size: ResponsiveBreakpoints.isDesktop(ctx) ? 15 : 14,
                      ),
                      label: Text(
                        isCustomOverride
                            ? 'Tutup Penyesuaian Manual'
                            : 'Penyesuaian Manual / Pembulatan',
                        style: TextStyle(
                          fontSize:
                              ResponsiveBreakpoints.isDesktop(ctx) ? 12.5 : 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (isCustomOverride) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: CleanTextFormField(
                            controller: totalHargaCtrl,
                            label: 'Override Total (Rp)',
                            hintText: 'Misal: 10267484.74',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CleanTextFormField(
                            controller: bobotCtrl,
                            label: 'Override Bobot (%)',
                            hintText: 'Misal: 3.561',
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        final uraian = uraianCtrl.text.trim();
                        if (uraian.isEmpty) return;

                        final noMata = noMataPembayaranCtrl.text.trim();
                        final hs = parseNumberInput(hargaSatuanCtrl.text);
                        final vol = parseNumberInput(volumeCtrl.text);
                        var tot = parseNumberInput(totalHargaCtrl.text);
                        if (tot == 0.0 && hs > 0 && vol > 0) {
                          tot = hs * vol;
                        }

                        var manualBbt = 0.0;
                        if (isCustomOverride) {
                          manualBbt = double.tryParse(
                                bobotCtrl.text.trim().replaceAll(',', '.'),
                              ) ??
                              0.0;
                        }

                        setState(() {
                          final itemData = {
                            'no':
                                '${isEdit ? (existing?['no'] ?? ((itemIndex ?? 0) + 1)) : (items.length + 1)}',
                            'noMataPembayaran': noMata,
                            'uraian': uraian,
                            'satuan': satuanCtrl.text.trim().isNotEmpty
                                ? satuanCtrl.text.trim()
                                : 'Ls',
                            'hargaSatuan': hs,
                            'volume': vol,
                            'totalHarga': tot,
                            'nilaiBobot': manualBbt,
                            'volumeCCO': vol,
                            'isManualBobot': isCustomOverride,
                          };

                          if (isEdit) {
                            items[itemIndex] = itemData;
                          } else {
                            items.add(itemData);
                          }
                          _isModified = true;
                          // Hitung ulang seluruh bobot secara konsisten dengan presisi penuh
                          _recalculateAllBobot(notify: false);
                        });

                        Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.check, size: 18),
                      label: Text(
                        isEdit
                            ? 'Simpan Perubahan Item'
                            : 'Tambahkan Item ke Divisi',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDivisiActionSheet(int divIndex) {
    final div = _rkkDivisiList[divIndex];
    final romawi =
        div['nomorRomawi']?.toString().toUpperCase() ?? toRoman(divIndex + 1);
    final namaDiv = div['namaDivisi'] ?? 'DIVISI $romawi';
    final itemsCount = (div['items'] as List? ?? []).length;
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colorScheme.outline),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        romawi,
                        style: TextStyle(
                          color: colorScheme.onPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            namaDiv,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '$itemsCount Item Pekerjaan',
                            style: TextStyle(
                              fontSize: 11,
                              color: semantic.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: colorScheme.outline),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Ubah Nama / Nomor Divisi',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: colorScheme.onSurface,
                  ),
                ),
                subtitle: Text(
                  'Sesuaikan nomor romawi atau nama divisi',
                  style: TextStyle(fontSize: 11, color: semantic.textSecondary),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAddEditDivisiSheet(index: divIndex);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: semantic.dangerContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.delete_outline,
                    color: semantic.danger,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Hapus Divisi',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: semantic.danger,
                  ),
                ),
                subtitle: Text(
                  'Hapus divisi beserta seluruh item pekerjaan di dalamnya',
                  style: TextStyle(fontSize: 11, color: semantic.textSecondary),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDeleteDivisi(divIndex);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showItemActionSheet(int divIndex, int itemIndex) {
    final item = _rkkDivisiList[divIndex]['items'][itemIndex];
    final noMata = item['noMataPembayaran']?.toString() ?? '';
    final uraian = item['uraian'] ?? 'Item Pekerjaan';
    final vol =
        (item['volume'] ?? item['volumeCCO'] as num?)?.toDouble() ?? 0.0;
    final satuan = item['satuan'] ?? '';
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colorScheme.outline),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    if (noMata.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.accentContainer,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: semantic.accent.withValues(alpha: 0.45),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          noMata,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: semantic.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        uraian,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              if (vol > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 4),
                  child: Text(
                    'Volume: $vol $satuan',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: semantic.textSecondary,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Divider(height: 1, color: colorScheme.outline),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Ubah Item Pekerjaan',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: colorScheme.onSurface,
                  ),
                ),
                subtitle: Text(
                  'Edit volume, harga satuan, atau uraian pekerjaan',
                  style: TextStyle(fontSize: 11, color: semantic.textSecondary),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAddEditItemSheet(divIndex, itemIndex: itemIndex);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: semantic.dangerContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.delete_outline,
                    color: semantic.danger,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Hapus Item Pekerjaan',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: semantic.danger,
                  ),
                ),
                subtitle: Text(
                  'Hapus item ini dari rincian kuantitas',
                  style: TextStyle(fontSize: 11, color: semantic.textSecondary),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDeleteItem(divIndex, itemIndex);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteDivisi(int index) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outline),
        ),
        title: const Text('Hapus Divisi?'),
        content: Text(
          'Seluruh item pekerjaan di dalam "${_rkkDivisiList[index]['namaDivisi']}" akan ikut terhapus.',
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
                    : semantic.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            style: ResponsiveBreakpoints.isDesktop(ctx)
                ? WebButtonStyles.danger(ctx, size: WebButtonSize.dialog)
                : ElevatedButton.styleFrom(
                    backgroundColor: semantic.danger,
                    foregroundColor: semantic.onDanger,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _rkkDivisiList.removeAt(index);
                _isModified = true;
                _recalculateAllBobot(notify: false);
              });
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteItem(int divIndex, int itemIndex) {
    setState(() {
      final items =
          _rkkDivisiList[divIndex]['items'] as List<Map<String, dynamic>>;
      items.removeAt(itemIndex);
      for (int i = 0; i < items.length; i++) {
        items[i]['no'] = '${i + 1}';
      }
      _isModified = true;
      _recalculateAllBobot(notify: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context);
    } catch (_) {
      userProf = null;
    }
    final isReadOnly = widget.readOnly ?? !(userProf?.isKonsultan ?? true);
    final totalBobotVal = _totalBobot;
    final totalRkkHarga = _totalHargaRkk;
    final double diff = totalRkkHarga - _nilaiKontrakKegiatan;
    final bool isSesuai = _nilaiKontrakKegiatan > 0
        ? (diff.abs() <= 0.005)
        : ((totalBobotVal - 100.0).abs() < 0.05);
    final bool isKurang = _nilaiKontrakKegiatan > 0 ? (!isSesuai && diff < 0) : (!isSesuai && totalBobotVal < 100.0);
    final bool isMelebihi = _nilaiKontrakKegiatan > 0 ? (!isSesuai && diff > 0) : (!isSesuai && totalBobotVal > 100.0);
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: widget.isEmbedded
          ? null
          : AppBar(
              backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: colorScheme.onSurface,
            size: 18,
          ),
          onPressed: () {
            if (_isModified && !isReadOnly) {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: colorScheme.outline),
                  ),
                  title: const Text('Perubahan Belum Disimpan'),
                  content: const Text(
                    'Anda memiliki perubahan yang belum disimpan. Simpan sebelum kembali?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        } else {
                          goBackOrParent(context, '/kontrak/${widget.contract.id}/kegiatan/${widget.kegiatanIndex}');
                        }
                      },
                      style: ResponsiveBreakpoints.isDesktop(ctx)
                          ? WebButtonStyles.dangerOutlined(
                              ctx,
                              size: WebButtonSize.dialog,
                            )
                          : null,
                      child: Text(
                        'Tinggalkan',
                        style: TextStyle(
                          color: ResponsiveBreakpoints.isDesktop(ctx)
                              ? null
                              : semantic.danger,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      style: ResponsiveBreakpoints.isDesktop(ctx)
                          ? WebButtonStyles.primary(
                              ctx,
                              size: WebButtonSize.dialog,
                            )
                          : ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                            ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _saveRkk();
                      },
                      child: const Text('Simpan'),
                    ),
                  ],
                ),
              );
            } else {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                goBackOrParent(context, '/kontrak/${widget.contract.id}/kegiatan/${widget.kegiatanIndex}');
              }
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rincian Kuantitas Kontrak',
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              _namaKegiatan,
              style: TextStyle(color: semantic.textSecondary, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          if (!isReadOnly)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                style: ResponsiveBreakpoints.isDesktop(context)
                    ? WebButtonStyles.primary(
                        context,
                        size: WebButtonSize.toolbar,
                      )
                    : TextButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                onPressed: _saveRkk,
                icon: const Icon(Icons.save_outlined, size: 16),
                label: Text(
                  'Simpan',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize:
                        ResponsiveBreakpoints.isDesktop(context) ? 13 : 12.5,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Builder(
        builder: (context) {
          final keg = widget.contract.kegiatans[widget.kegiatanIndex];
          final adds = (keg['addendums'] as List?) ?? [];

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              // ─── BANNER INFORMASI JIKA SUDAH ADA ADDENDUM CCO ───
              if (adds.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: semantic.accentContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: semantic.accent.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: semantic.accent,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mode Master Kontrak Awal (RAB Baseline)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: semantic.accent,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Kegiatan ini memiliki ${adds.length} Addendum (CCO) yang telah diterbitkan. Anda tetap dapat mengedit Kontrak Awal di sini kapan saja (misal perbaikan typo atau kuantitas awal). Seluruh Addendum CCO akan tetap aman dan otomatis diselaraskan dengan baseline baru ini tanpa menghapus Addendum.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colorScheme.onSurface,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // ─── 1. EXECUTIVE PROGRESS CARD (TOTAL HARGA & BOBOT SESUAI KEGIATAN) ───
              Container(
                padding: const EdgeInsets.all(18),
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
                    // Top: Total Nilai Kontrak vs Total RAB
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TOTAL HARGA PEKERJAAN (RAB)',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: semantic.textSecondary,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                totalRkkHarga > 0
                                    ? formatRupiah(totalRkkHarga)
                                    : 'Rp 0',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              if (_nilaiKontrakKegiatan > 0) ...[
                                const SizedBox(height: 5),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Nilai Kontrak: ${formatRupiah(_nilaiKontrakKegiatan)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isSesuai
                                            ? semantic.success
                                            : (isKurang ? semantic.warning : semantic.danger),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (isKurang)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: semantic.warningContainer,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: semantic.warning.withValues(alpha: 0.45)),
                                        ),
                                        child: Text(
                                          'Kekurangan: ${formatRupiah(diff.abs())}',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            color: semantic.warning,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    if (isMelebihi)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: semantic.dangerContainer,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: semantic.danger.withValues(alpha: 0.45)),
                                        ),
                                        child: Text(
                                          'Kelebihan: ${formatRupiah(diff.abs())}',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            color: semantic.danger,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    if (isSesuai)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                        decoration: BoxDecoration(
                                          color: semantic.successContainer,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: semantic.success.withValues(alpha: 0.45)),
                                        ),
                                        child: Text(
                                          'RAB Sesuai Nilai Kontrak',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            color: semantic.success,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colorScheme.outline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${_rkkDivisiList.length} Divisi',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              Text(
                                '$_totalItems Item',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: semantic.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Divider(height: 1, color: colorScheme.outline),
                    const SizedBox(height: 12),

                    // Middle: Total Bobot & Status Sesuai 100%
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'Total Bobot: ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: semantic.textSecondary,
                              ),
                            ),
                            Text(
                              totalBobotVal.toStringAsFixed(3),
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: isSesuai
                                    ? semantic.success
                                    : (isKurang
                                        ? semantic.warning
                                        : semantic.danger),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '%',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: semantic.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isSesuai
                                ? semantic.successContainer
                                : (isKurang
                                    ? semantic.warningContainer
                                    : semantic.dangerContainer),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: (isSesuai
                                      ? semantic.success
                                      : (isKurang
                                          ? semantic.warning
                                          : semantic.danger))
                                  .withValues(alpha: 0.45),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isSesuai
                                    ? Icons.check_circle
                                    : (isKurang
                                        ? Icons.warning_amber_rounded
                                        : Icons.error_outline),
                                size: 12,
                                color: isSesuai
                                    ? semantic.success
                                    : (isKurang
                                        ? semantic.warning
                                        : semantic.danger),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isSesuai
                                    ? 'Sesuai 100%'
                                    : (isKurang ? 'Belum Sesuai' : 'Melebihi'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isSesuai
                                      ? semantic.success
                                      : (isKurang
                                          ? semantic.warning
                                          : semantic.danger),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (totalBobotVal / 100.0).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: semantic.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isSesuai
                              ? semantic.success
                              : (isKurang
                                  ? colorScheme.primary
                                  : semantic.danger),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Helper Quick Buttons
                    if (!isReadOnly)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            style: ResponsiveBreakpoints.isDesktop(context)
                                ? WebButtonStyles.secondary(
                                    context,
                                    size: WebButtonSize.toolbar,
                                  )
                                : OutlinedButton.styleFrom(
                                    foregroundColor: colorScheme.onSurface,
                                    side: BorderSide(color: colorScheme.outline),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                            onPressed: () => _recalculateAllBobot(notify: true),
                            icon: Icon(
                              Icons.calculate_outlined,
                              size: ResponsiveBreakpoints.isDesktop(context)
                                  ? 16
                                  : 14,
                            ),
                            label: Text(
                              'Hitung Ulang Bobot Otomatis',
                              style: TextStyle(
                                fontSize:
                                    ResponsiveBreakpoints.isDesktop(context)
                                        ? 13
                                        : 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: semantic.surfaceVariant,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: colorScheme.outline),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.info_outline, size: 13, color: semantic.textSecondary),
                                const SizedBox(width: 5),
                                Text(
                                  _nilaiKontrakKegiatan > 0
                                      ? 'Dasar Bobot: Nilai Kontrak (${formatRupiah(_nilaiKontrakKegiatan)})'
                                      : 'Dasar Bobot: Total Nilai RAB',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: semantic.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ─── 2. EMPTY STATE ───
              if (_rkkDivisiList.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 36,
                    horizontal: 24,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colorScheme.outline),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: semantic.surfaceVariant,
                          shape: BoxShape.circle,
                          border: Border.all(color: colorScheme.outline),
                        ),
                        child: Icon(
                          Icons.account_tree_outlined,
                          size: 30,
                          color: semantic.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isReadOnly
                            ? 'Belum Ada Rincian Kuantitas (RKK)'
                            : 'Mulai Susun Rincian Kuantitas (RKK)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isReadOnly
                            ? 'Rincian kuantitas pekerjaan (BoQ) belum diinput oleh konsultan pengawas.'
                            : 'Tambahkan divisi pekerjaan sesuai BoQ kontrak. Urutan divisi dapat melompat sesuai dengan jenis pekerjaan proyek Anda.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: semantic.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      if (!isReadOnly) ...[
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          style: ResponsiveBreakpoints.isDesktop(context)
                              ? WebButtonStyles.primary(
                                  context,
                                  size: WebButtonSize.card,
                                )
                              : ElevatedButton.styleFrom(
                                  backgroundColor: colorScheme.primary,
                                  foregroundColor: colorScheme.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 13,
                                  ),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                          onPressed: () => _showAddEditDivisiSheet(),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(
                            'Tambah Divisi Pertama',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize:
                                  ResponsiveBreakpoints.isDesktop(context)
                                      ? 13.5
                                      : 13,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              // ─── 3. DAFTAR DIVISI & ITEM PEKERJAAN (KARTU ELEGAN) ───
              if (_rkkDivisiList.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12, left: 4, right: 4),
                  child: Row(
                    children: [
                      Icon(
                        isReadOnly
                            ? Icons.visibility_outlined
                            : Icons.touch_app_outlined,
                        size: 14,
                        color: semantic.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isReadOnly
                              ? 'Mode Lihat Saja (Read-Only) • Rincian kuantitas & bobot pekerjaan resmi.'
                              : 'Ketuk untuk edit, tekan & tahan (hold) divisi atau item untuk opsi hapus.',
                          style: TextStyle(
                            fontSize: 11,
                            color: semantic.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                    ],
                  ),
                ),
              ),

              if (_rkkDivisiList.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.builder(
                    itemCount: _rkkDivisiList.length,
                    itemBuilder: (context, divIndex) {
                      final div = _rkkDivisiList[divIndex];
                      final items =
                          div['items'] as List<Map<String, dynamic>>? ?? [];
                      final romawi =
                          div['nomorRomawi']?.toString().toUpperCase() ??
                          toRoman(divIndex + 1);
                      final namaDiv = div['namaDivisi'] ?? 'DIVISI $romawi';
                      final subtotalHarga = _getDivisiSubtotalHarga(div);
                      final subtotalBobot = _getDivisiSubtotalBobot(div);

                return Container(
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colorScheme.outline),
                    boxShadow: isDark
                        ? const []
                        : [
                            BoxShadow(
                              color: colorScheme.onSurface.withValues(alpha: 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Divisi Header (Tap / Hold untuk opsi divisi)
                      InkWell(
                        onTap: isReadOnly
                            ? null
                            : () => _showDivisiActionSheet(divIndex),
                        onLongPress: isReadOnly
                            ? null
                            : () => _showDivisiActionSheet(divIndex),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          color: semantic.tableHeader,
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  romawi,
                                  style: TextStyle(
                                    color: colorScheme.onPrimary,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      namaDiv,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      '${items.length} Item • Subtotal: ${formatRupiah(subtotalHarga)} • Bobot: ${subtotalBobot.toStringAsFixed(3)}%',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: semantic.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isReadOnly) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.more_vert,
                                  size: 18,
                                  color: semantic.textSecondary,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      Divider(height: 1, color: colorScheme.outline),

                      // Items List
                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 24,
                            horizontal: 16,
                          ),
                          child: Center(
                            child: Text(
                              'Belum ada item pekerjaan di divisi ini.',
                              style: TextStyle(
                                fontSize: 12,
                                color: semantic.textSecondary,
                              ),
                            ),
                          ),
                        )
                      else
                        Column(
                          children: List.generate(items.length, (itemIndex) {
                            final item = items[itemIndex];
                            final noMata =
                                item['noMataPembayaran']?.toString() ?? '';
                            final uraian = item['uraian'] ?? '-';
                            final satuan = item['satuan'] ?? '-';
                            final vol =
                                (item['volume'] ?? item['volumeCCO'] as num?)
                                    ?.toDouble() ??
                                0.0;
                            final hs =
                                (item['hargaSatuan'] as num?)?.toDouble() ??
                                0.0;
                            final tot =
                                (item['totalHarga'] as num?)?.toDouble() ??
                                (hs * vol);
                            final bbt =
                                (item['nilaiBobot'] as num?)?.toDouble() ?? 0.0;

                            return Column(
                              children: [
                                if (itemIndex > 0)
                                  Divider(
                                    height: 1,
                                    color: colorScheme.outline,
                                  ),
                                InkWell(
                              onTap: isReadOnly
                                  ? null
                                  : () => _showAddEditItemSheet(
                                      divIndex,
                                      itemIndex: itemIndex,
                                    ),
                              onLongPress: isReadOnly
                                  ? null
                                  : () => _showItemActionSheet(
                                      divIndex,
                                      itemIndex,
                                    ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Number
                                    Container(
                                      width: 22,
                                      height: 22,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: semantic.surfaceVariant,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${itemIndex + 1}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10.5,
                                          color: semantic.textSecondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),

                                    // Content (7 Kolom Data)
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (noMata.isNotEmpty) ...[
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: semantic.accentContainer,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                    border: Border.all(
                                                      color: semantic.accent.withValues(alpha: 0.45),
                                                      width: 0.8,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    noMata,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: semantic.accent,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  uraian,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13,
                                                    color: colorScheme.onSurface,
                                                    height: 1.3,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 4,
                                            children: [
                                              _buildMetricTag('Satuan', satuan),
                                              _buildMetricTag(
                                                'Volume',
                                                vol > 0
                                                    ? (vol == vol.toInt()
                                                          ? vol
                                                                .toInt()
                                                                .toString()
                                                          : vol.toString())
                                                    : '-',
                                              ),
                                              if (hs > 0)
                                                _buildMetricTag(
                                                  'Harga Satuan',
                                                  formatRupiah(hs),
                                                ),
                                              if (tot > 0)
                                                _buildMetricTag(
                                                  'Total',
                                                  formatRupiah(tot),
                                                ),
                                              _buildMetricTag(
                                                'Bobot',
                                                bbt > 0
                                                    ? '${bbt.toStringAsFixed(3)}%'
                                                    : '-',
                                                highlight: true,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                              ],
                            );
                          }),
                        ),

                      // Button Tambah Item ke Divisi
                      if (!isReadOnly)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.tableStripe,
                            border: Border(
                              top: BorderSide(color: colorScheme.outline),
                            ),
                          ),
                          child: TextButton.icon(
                            style: ResponsiveBreakpoints.isDesktop(context)
                                ? WebButtonStyles.subtleText(
                                    context,
                                    size: WebButtonSize.toolbar,
                                  ).copyWith(
                                    alignment: Alignment.centerLeft,
                                  )
                                : TextButton.styleFrom(
                                    foregroundColor: colorScheme.primary,
                                    alignment: Alignment.centerLeft,
                                  ),
                            onPressed: () => _showAddEditItemSheet(divIndex),
                            icon: const Icon(
                              Icons.add_circle_outline,
                              size: 16,
                            ),
                            label: Text(
                              'Tambah Item Pekerjaan',
                              style: TextStyle(
                                fontSize:
                                    ResponsiveBreakpoints.isDesktop(context)
                                        ? 13
                                        : 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
                    },
                  ),
                ),

              // ─── 4. TOMBOL TAMBAH DIVISI BARU ───
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_rkkDivisiList.isNotEmpty && !isReadOnly)
                        OutlinedButton.icon(
                          style: ResponsiveBreakpoints.isDesktop(context)
                              ? WebButtonStyles.secondary(
                                  context,
                                  size: WebButtonSize.formSubmit,
                                )
                              : OutlinedButton.styleFrom(
                                  foregroundColor: colorScheme.onSurface,
                                  side: BorderSide(
                                    color: colorScheme.outline,
                                    width: 1.2,
                                  ),
                                  backgroundColor: colorScheme.surface,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                          onPressed: () => _showAddEditDivisiSheet(),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(
                            'Tambah Divisi Pekerjaan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize:
                                  ResponsiveBreakpoints.isDesktop(context)
                                      ? 14
                                      : 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMetricTag(String label, String value, {bool highlight = false}) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: highlight ? colorScheme.primaryContainer : semantic.surfaceVariant,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: highlight
              ? colorScheme.primary.withValues(alpha: 0.35)
              : colorScheme.outline,
          width: 0.6,
        ),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: highlight ? FontWeight.bold : FontWeight.w500,
          color: highlight ? colorScheme.primary : semantic.textSecondary,
        ),
      ),
    );
  }
}
