import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/models/kegiatan_model.dart';
import 'package:tata_saka_app/screens/kelola_rkk_screen.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class FormAddendumScreen extends StatefulWidget {
  final ContractModel contract;
  final int kegiatanIndex;
  final Map<String, dynamic>? initialAddendum;
  final int addendumSequence; // 1 untuk Addendum 01, 2 untuk Addendum 02, dst.

  const FormAddendumScreen({
    super.key,
    required this.contract,
    required this.kegiatanIndex,
    this.initialAddendum,
    this.addendumSequence = 1,
  });

  @override
  State<FormAddendumScreen> createState() => _FormAddendumScreenState();
}

class _FormAddendumScreenState extends State<FormAddendumScreen> {
  late TextEditingController _nomorAddendumCtrl;
  late TextEditingController _judulCtrl;
  late TextEditingController _nomorSpkCtrl;
  late TextEditingController _tanggalCtrl;
  late TextEditingController _keteranganCtrl;

  late List<Map<String, dynamic>> _baselineDivisiList;
  late List<Map<String, dynamic>> _workingDivisiList;

  // Controllers per item: key = '$divIndex-$itemIndex'
  final Map<String, TextEditingController> _volumeControllers = {};

  @override
  void initState() {
    super.initState();
    final keg = widget.contract.kegiatans[widget.kegiatanIndex];
    final kegiatanModel = KegiatanModel.fromJson(keg, fallbackContract: widget.contract);

    final seqStr = widget.addendumSequence.toString().padLeft(2, '0');
    final isEdit = widget.initialAddendum != null;

    _nomorAddendumCtrl = TextEditingController(
      text: widget.initialAddendum?['nomorAddendum']?.toString() ?? seqStr,
    );
    _judulCtrl = TextEditingController(
      text: widget.initialAddendum?['judul'] ?? 'Daftar Perhitungan Tambah Kurang Ke - $seqStr',
    );
    _nomorSpkCtrl = TextEditingController(
      text: widget.initialAddendum?['nomorSpkAddendum'] ?? '',
    );
    _tanggalCtrl = TextEditingController(
      text: widget.initialAddendum?['tanggalAddendum'] ?? _formatToday(),
    );
    _keteranganCtrl = TextEditingController(
      text: widget.initialAddendum?['keterangan'] ?? 'Penyesuaian volume hasil rekayasa lapangan (CCO $seqStr)',
    );

    // 1. Tentukan Baseline: Jika Addendum 1, baseline = rkkKontrakAwal (atau rkkDivisiList).
    // Jika Addendum > 1, baseline = addendum sebelumnya.
    if (widget.addendumSequence > 1 && kegiatanModel.addendums.length >= (widget.addendumSequence - 1)) {
      final prevAdd = kegiatanModel.addendums[widget.addendumSequence - 2];
      _baselineDivisiList = _cloneDivisiList(prevAdd['rkkDivisiList'] as List? ?? []);
    } else {
      _baselineDivisiList = _cloneDivisiList(
        kegiatanModel.rkkKontrakAwal.isNotEmpty
            ? kegiatanModel.rkkKontrakAwal
            : kegiatanModel.rkkDivisiList,
      );
    }

    // 2. Tentukan Working List (data yang diedit)
    if (isEdit) {
      _workingDivisiList = _cloneDivisiList(widget.initialAddendum!['rkkDivisiList'] as List? ?? []);
    } else {
      _workingDivisiList = _cloneDivisiList(_baselineDivisiList);
    }

    // 3. Inisialisasi controller volume
    for (int d = 0; d < _workingDivisiList.length; d++) {
      final items = _workingDivisiList[d]['items'] as List? ?? [];
      for (int i = 0; i < items.length; i++) {
        final it = items[i];
        final vol = (it['volume'] ?? it['volumeCCO'] as num?)?.toDouble() ?? 0.0;
        final key = '$d-$i';
        _volumeControllers[key] = TextEditingController(
          text: vol > 0 ? (vol == vol.toInt() ? vol.toInt().toString() : vol.toString()) : '0',
        );
      }
    }
  }

  List<Map<String, dynamic>> _cloneDivisiList(List raw) {
    return raw.map((d) {
      final dMap = Map<String, dynamic>.from(d);
      final items = (dMap['items'] as List? ?? []).map((it) {
        return Map<String, dynamic>.from(it);
      }).toList();
      dMap['items'] = items;
      return dMap;
    }).toList();
  }

  String _formatToday() {
    final now = DateTime.now();
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  @override
  void dispose() {
    _nomorAddendumCtrl.dispose();
    _judulCtrl.dispose();
    _nomorSpkCtrl.dispose();
    _tanggalCtrl.dispose();
    _keteranganCtrl.dispose();
    for (final c in _volumeControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  // --- Real-time Calculations ---

  double get _totalBaselineHarga {
    double tot = 0.0;
    for (final div in _baselineDivisiList) {
      final items = div['items'] as List? ?? [];
      for (final it in items) {
        final hs = (it['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
        final vol = (it['volume'] ?? it['volumeCCO'] as num?)?.toDouble() ?? 0.0;
        tot += (it['totalHarga'] as num?)?.toDouble() ?? (hs * vol);
      }
    }
    return tot;
  }

  double get _totalWorkingHarga {
    double tot = 0.0;
    for (int d = 0; d < _workingDivisiList.length; d++) {
      final items = _workingDivisiList[d]['items'] as List? ?? [];
      for (int i = 0; i < items.length; i++) {
        final it = items[i];
        final hs = (it['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
        final vol = double.tryParse(_volumeControllers['$d-$i']?.text ?? '0') ?? 0.0;
        tot += (hs * vol);
      }
    }
    return tot;
  }

  double get _totalPekerjaanTambahHarga {
    double tot = 0.0;
    for (int d = 0; d < _workingDivisiList.length; d++) {
      final items = _workingDivisiList[d]['items'] as List? ?? [];
      final baseItems = d < _baselineDivisiList.length ? (_baselineDivisiList[d]['items'] as List? ?? []) : [];
      for (int i = 0; i < items.length; i++) {
        final it = items[i];
        final hs = (it['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
        final v1 = double.tryParse(_volumeControllers['$d-$i']?.text ?? '0') ?? 0.0;
        final v0 = i < baseItems.length ? ((baseItems[i]['volume'] ?? baseItems[i]['volumeCCO'] as num?)?.toDouble() ?? 0.0) : 0.0;
        if (v1 > v0) {
          tot += (v1 - v0) * hs;
        }
      }
    }
    return tot;
  }

  double get _totalPekerjaanKurangHarga {
    double tot = 0.0;
    for (int d = 0; d < _workingDivisiList.length; d++) {
      final items = _workingDivisiList[d]['items'] as List? ?? [];
      final baseItems = d < _baselineDivisiList.length ? (_baselineDivisiList[d]['items'] as List? ?? []) : [];
      for (int i = 0; i < items.length; i++) {
        final it = items[i];
        final hs = (it['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
        final v1 = double.tryParse(_volumeControllers['$d-$i']?.text ?? '0') ?? 0.0;
        final v0 = i < baseItems.length ? ((baseItems[i]['volume'] ?? baseItems[i]['volumeCCO'] as num?)?.toDouble() ?? 0.0) : 0.0;
        if (v1 < v0) {
          tot += (v0 - v1) * hs;
        }
      }
    }
    return tot;
  }

  void _saveAddendum() {
    final t1 = _totalWorkingHarga;
    if (t1 <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Total harga addendum tidak boleh 0.')),
      );
      return;
    }

    // Update workingDivisiList dengan volume baru dan hitung ulang totalHarga & nilaiBobot
    for (int d = 0; d < _workingDivisiList.length; d++) {
      final items = _workingDivisiList[d]['items'] as List;
      for (int i = 0; i < items.length; i++) {
        final it = items[i] as Map<String, dynamic>;
        final hs = (it['hargaSatuan'] as num?)?.toDouble() ?? 0.0;
        final v1 = double.tryParse(_volumeControllers['$d-$i']?.text ?? '0') ?? 0.0;
        final th1 = hs * v1;
        final b1 = t1 > 0 ? (th1 / t1) * 100.0 : 0.0;

        it['volume'] = v1;
        it['volumeCCO'] = v1;
        it['totalHarga'] = th1;
        it['nilaiBobot'] = double.parse(b1.toStringAsFixed(3));
      }
    }

    final addendumMap = <String, dynamic>{
      'id': widget.initialAddendum?['id'] ?? 'addendum-${widget.addendumSequence}-${DateTime.now().millisecondsSinceEpoch}',
      'nomorAddendum': _nomorAddendumCtrl.text.trim(),
      'judul': _judulCtrl.text.trim(),
      'nomorSpkAddendum': _nomorSpkCtrl.text.trim(),
      'tanggalAddendum': _tanggalCtrl.text.trim(),
      'keterangan': _keteranganCtrl.text.trim(),
      'parentVersion': widget.addendumSequence == 1 ? 'kontrak_awal' : 'addendum-${widget.addendumSequence - 1}',
      'rkkDivisiList': _workingDivisiList,
      'createdAt': DateTime.now().toIso8601String(),
    };

    Navigator.pop(context, addendumMap);
  }

  @override
  Widget build(BuildContext context) {
    final baseTotal = _totalBaselineHarga;
    final newTotal = _totalWorkingHarga;
    final tambahTotal = _totalPekerjaanTambahHarga;
    final kurangTotal = _totalPekerjaanKurangHarga;
    final netSelisih = tambahTotal - kurangTotal;

    final tambahBobot = baseTotal > 0 ? (tambahTotal / baseTotal) * 100.0 : 0.0;
    final kurangBobot = baseTotal > 0 ? (kurangTotal / baseTotal) * 100.0 : 0.0;

    final isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final pageTitle = widget.initialAddendum != null
        ? 'Edit Addendum ${_nomorAddendumCtrl.text}'
        : 'Buat Addendum Baru (CCO)';
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    final saveButton = Padding(
      padding: const EdgeInsets.only(right: 12),
      child: ElevatedButton.icon(
        style: isDesktop
            ? WebButtonStyles.primary(context, size: WebButtonSize.toolbar)
            : ElevatedButton.styleFrom(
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
        onPressed: _saveAddendum,
        icon: const Icon(Icons.check, size: 16),
        label: Text(
          'Simpan Addendum',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: isDesktop ? 13 : 12.5,
          ),
        ),
      ),
    );

    final mainBody = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ─── 1. KARTU INFORMASI ADDENDUM ───
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colorScheme.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.description_outlined, size: 18, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Identitas Addendum & Rekayasa Lapangan',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _nomorAddendumCtrl,
                        style: TextStyle(color: colorScheme.onSurface),
                        decoration: _inputDec('No. Addendum', hint: '01 / 02'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _tanggalCtrl,
                        style: TextStyle(color: colorScheme.onSurface),
                        decoration: _inputDec('Tanggal Addendum', hint: 'Misal: 15 Agustus 2026'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nomorSpkCtrl,
                  style: TextStyle(color: colorScheme.onSurface),
                  decoration: _inputDec('No. SPK Addendum', hint: '000.3.2/1914.1/ADD-01/.../2026'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _keteranganCtrl,
                  style: TextStyle(color: colorScheme.onSurface),
                  decoration: _inputDec('Keterangan / Alasan CCO', hint: 'Misal: Perubahan volume hasil rekayasa lapangan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ─── 2. LIVE SUMMARY CARD TAMBAH KURANG ───
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colorScheme.outline),
              boxShadow: isDark
                  ? const []
                  : [
                      BoxShadow(
                        color: colorScheme.onSurface.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TOTAL PAGU KONTRAK ADDENDUM',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: semantic.textSecondary),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            KelolaRkkScreen.formatRupiah(newTotal),
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: colorScheme.onSurface),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: netSelisih.abs() < 1000
                            ? semantic.successContainer
                            : semantic.warningContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: (netSelisih.abs() < 1000 ? semantic.success : semantic.warning)
                              .withValues(alpha: 0.45),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        netSelisih.abs() < 1000 ? '✓ Pagu Seimbang' : 'Selisih Pagu',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: netSelisih.abs() < 1000 ? semantic.success : semantic.warning,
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
                    // Tambah
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pekerjaan Tambah', style: TextStyle(fontSize: 11, color: semantic.textSecondary)),
                          const SizedBox(height: 2),
                          Text(
                            KelolaRkkScreen.formatRupiah(tambahTotal),
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: semantic.success),
                          ),
                          Text('+${tambahBobot.toStringAsFixed(3)}%', style: TextStyle(fontSize: 10.5, color: semantic.textSecondary)),
                        ],
                      ),
                    ),
                    // Kurang
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pekerjaan Kurang', style: TextStyle(fontSize: 11, color: semantic.textSecondary)),
                          const SizedBox(height: 2),
                          Text(
                            KelolaRkkScreen.formatRupiah(kurangTotal),
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: semantic.danger),
                          ),
                          Text('-${kurangBobot.toStringAsFixed(3)}%', style: TextStyle(fontSize: 10.5, color: semantic.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ─── 3. DAFTAR ITEM PEKERJAAN & INPUT TARGET VOLUME BARU ───
          ..._workingDivisiList.asMap().entries.map((divEntry) {
            final divIndex = divEntry.key;
            final div = divEntry.value;
            final items = div['items'] as List;
            final romawi = div['nomorRomawi']?.toString().toUpperCase() ?? 'I';
            final namaDiv = div['namaDivisi'] ?? 'DIVISI $romawi';

            final baseItems = divIndex < _baselineDivisiList.length
                ? (_baselineDivisiList[divIndex]['items'] as List? ?? [])
                : [];

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorScheme.outline),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Divisi
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    color: semantic.tableHeader,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            romawi,
                            style: TextStyle(color: colorScheme.onPrimary, fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            namaDiv,
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: colorScheme.onSurface),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: colorScheme.outline),

                  // Items
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: colorScheme.outline),
                    itemBuilder: (ctx, itemIndex) {
                      final it = items[itemIndex];
                      final noMata = it['noMataPembayaran']?.toString() ?? '';
                      final uraian = it['uraian'] ?? '-';
                      final satuan = it['satuan'] ?? '-';
                      final hs = (it['hargaSatuan'] as num?)?.toDouble() ?? 0.0;

                      final baseIt = itemIndex < baseItems.length ? baseItems[itemIndex] : null;
                      final v0 = baseIt != null ? ((baseIt['volume'] ?? baseIt['volumeCCO'] as num?)?.toDouble() ?? 0.0) : 0.0;

                      final ctrl = _volumeControllers['$divIndex-$itemIndex'];
                      final v1 = double.tryParse(ctrl?.text ?? '0') ?? 0.0;
                      final delta = v1 - v0;

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (noMata.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: semantic.accentContainer,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: semantic.accent.withValues(alpha: 0.45), width: 0.8),
                                    ),
                                    child: Text(
                                      noMata,
                                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: semantic.accent),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: Text(
                                    uraian,
                                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: colorScheme.onSurface),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Row Input Volume Baru vs Volume Semula
                            Row(
                              children: [
                                // Baseline info
                                Expanded(
                                  flex: 3,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: semantic.surfaceVariant,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: colorScheme.outline),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Volume Semula', style: TextStyle(fontSize: 10, color: semantic.textSecondary)),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${v0 > 0 ? (v0 == v0.toInt() ? v0.toInt().toString() : v0.toString()) : '0'} $satuan',
                                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                                        ),
                                        if (hs > 0)
                                          Text(
                                            KelolaRkkScreen.formatRupiah(hs),
                                            style: TextStyle(fontSize: 10, color: semantic.textSecondary),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),

                                // Target Volume Baru input
                                Expanded(
                                  flex: 4,
                                  child: TextFormField(
                                    controller: ctrl,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    style: TextStyle(color: colorScheme.onSurface),
                                    onChanged: (val) {
                                      setState(() {});
                                    },
                                    decoration: InputDecoration(
                                      labelText: 'Volume Baru (CCO)',
                                      labelStyle: TextStyle(fontSize: 11, color: semantic.textSecondary),
                                      suffixText: satuan,
                                      suffixStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                                      filled: true,
                                      fillColor: semantic.surfaceVariant,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide(color: colorScheme.outline),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),

                            // Real-time delta badge
                            if (delta.abs() > 0.0001)
                              Row(
                                children: [
                                  Icon(
                                    delta > 0 ? Icons.trending_up : Icons.trending_down,
                                    size: 14,
                                    color: delta > 0 ? semantic.success : semantic.danger,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      delta > 0
                                          ? '+ Tambah ${delta.toStringAsFixed(2)} $satuan (+${KelolaRkkScreen.formatRupiah(delta * hs)})'
                                          : '- Kurang ${delta.abs().toStringAsFixed(2)} $satuan (-${KelolaRkkScreen.formatRupiah(delta.abs() * hs)})',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: delta > 0 ? semantic.success : semantic.danger,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                '• Volume Tetap (Tidak ada perubahan)',
                                style: TextStyle(fontSize: 10.5, color: semantic.textSecondary),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          }),
        ],
      );

    if (isDesktop) {
      return WebDashboardLayout(
        title: pageTitle,
        activeMenu: 'addendum',
        showBackButton: true,
        actions: [saveButton],
        child: mainBody,
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: colorScheme.onSurface, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          pageTitle,
          style: TextStyle(color: colorScheme.onSurface, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [saveButton],
      ),
      body: mainBody,
    );
  }

  InputDecoration _inputDec(String label, {String? hint}) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(fontSize: 12, color: semantic.textSecondary),
      hintText: hint,
      hintStyle: TextStyle(fontSize: 11, color: semantic.textSecondary),
      filled: true,
      fillColor: semantic.surfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
      ),
    );
  }
}
