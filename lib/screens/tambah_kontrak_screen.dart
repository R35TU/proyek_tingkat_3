import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:tata_saka_app/models/weekly_report_model.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/utils/execution_period_helper.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter/services.dart';
import '../utils/rupiah_input_formatter.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class TambahKontrakScreen extends StatefulWidget {
  final ContractModel? contractToEdit;
  final String? contractId;

  const TambahKontrakScreen({
    super.key,
    this.contractToEdit,
    this.contractId,
  });

  @override
  State<TambahKontrakScreen> createState() => _TambahKontrakScreenState();
}

class _TambahKontrakScreenState extends State<TambahKontrakScreen> {
  String? _jenisKegiatan = 'Pengawasan Teknis';
  final TextEditingController _namaController = TextEditingController();
  
  final TextEditingController _noSpkController = TextEditingController();
  final TextEditingController _tglMulaiSpkController = TextEditingController();
  
  final TextEditingController _noSpmkController = TextEditingController();
  final TextEditingController _tglMulaiSpmkController = TextEditingController();
  final TextEditingController _jangkaWaktuController = TextEditingController();
  final TextEditingController _tglSelesaiSpmkController = TextEditingController();
  
  final TextEditingController _nilaiKontrakController = TextEditingController();
  
  // Dynamic list for dinas
  final List<TextEditingController> _dinasControllers = [TextEditingController()];

  // Dinas user selection from Firestore
  String? _selectedDinasUid;
  List<Map<String, dynamic>> _dinasUsers = [];
  bool _loadingDinasUsers = true;
  
  final TextEditingController _sumberDanaController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();

  // Struktur Organisasi Personel Konsultan (Site Engineer, Inspektor 1-4, Administrasi)
  final TextEditingController _siteEngineerController = TextEditingController();
  final List<TextEditingController> _inspektorControllers = [];
  final TextEditingController _administrasiController = TextEditingController();

  DateTime? _tglMulaiSpmk;
  DateTime? _tglSelesaiSpmk;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);

    if (widget.contractToEdit != null) {
      final c = widget.contractToEdit!;
      _jenisKegiatan = c.jenisKegiatan;
      _namaController.text = c.namaKontrak;
      _noSpkController.text = c.nomorSpk;
      _tglMulaiSpkController.text = c.tglMulaiSpk;
      _noSpmkController.text = c.nomorSpmk;
      _tglMulaiSpmkController.text = c.tglMulaiSpmk;
      if (c.hariKalender > 0) {
        _jangkaWaktuController.text = c.hariKalender.toString();
      }
      _tglSelesaiSpmkController.text = c.tglSelesaiSpmk;
      _tglMulaiSpmk = WeeklyReportModel.parseIndonesianDate(c.tglMulaiSpmk);
      _tglSelesaiSpmk = WeeklyReportModel.parseIndonesianDate(c.tglSelesaiSpmk);
      if (_tglMulaiSpmk != null && _jangkaWaktuController.text.trim().isNotEmpty) {
        _updateEndDate();
      }
      _nilaiKontrakController.text = RupiahUtil.formatString(c.nilaiKontrak, allowDecimals: true);
      _sumberDanaController.text = c.sumberDana;
      _deskripsiController.text = c.deskripsi;

      if (c.instansiDinas.isNotEmpty) {
        _dinasControllers.clear();
        for (var dinas in c.instansiDinas) {
          _dinasControllers.add(TextEditingController(text: dinas));
        }
      }

      // Pre-fill Struktur Organisasi jika sudah ada
      if (c.strukturOrganisasi != null) {
        _siteEngineerController.text = c.siteEngineer;
        _administrasiController.text = c.administrasi;
        if (c.inspektors.isNotEmpty) {
          _inspektorControllers.clear();
          for (var ins in c.inspektors) {
            _inspektorControllers.add(TextEditingController(text: ins));
          }
        }
      }
      // Pre-fill dinasUid if editing
      _selectedDinasUid = c.dinasUid.isNotEmpty ? c.dinasUid : null;
    }

    if (_inspektorControllers.isEmpty) {
      _inspektorControllers.add(TextEditingController());
    }

    _loadDinasUsers();
  }

  Future<void> _loadDinasUsers() async {
    try {
      // Filter di server agar hanya akun dinas yang dibaca (role tersimpan
      // berkapital: 'Dinas' / 'dinas').
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', whereIn: const ['Dinas', 'dinas'])
          .get();
      if (mounted) {
        setState(() {
          _dinasUsers = snapshot.docs
              .where((doc) {
                final data = doc.data();
                final isActive = data['isActive'] ?? true;
                return isActive != false;
              })
              .map((doc) {
                final data = doc.data();
                return {
                  'uid': doc.id,
                  'namaLengkap': (data['namaLengkap'] ?? '').toString().trim(),
                  'companyOrAgency': (data['companyOrAgency'] ?? '').toString().trim(),
                };
              })
              .toList();

          // Auto-match if editing and UID was not saved but name matches
          if (_selectedDinasUid == null && _dinasControllers.isNotEmpty) {
            final firstDinas = _dinasControllers.first.text.trim().toLowerCase();
            if (firstDinas.isNotEmpty) {
              final matched = _dinasUsers.cast<Map<String, dynamic>?>().firstWhere(
                (u) {
                  final comp = (u?['companyOrAgency'] ?? '').toString().toLowerCase();
                  final name = (u?['namaLengkap'] ?? '').toString().toLowerCase();
                  return (comp.isNotEmpty && (firstDinas.contains(comp) || comp.contains(firstDinas))) ||
                      (name.isNotEmpty && (firstDinas.contains(name) || name.contains(firstDinas)));
                },
                orElse: () => null,
              );
              if (matched != null) {
                _selectedDinasUid = matched['uid'] as String?;
              }
            }
          }
          _loadingDinasUsers = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading dinas users: $e');
      if (mounted) {
        setState(() => _loadingDinasUsers = false);
      }
    }
  }

  void _addInspektorField() {
    if (_inspektorControllers.length < 4) {
      setState(() {
        _inspektorControllers.add(TextEditingController());
      });
    }
  }

  void _removeInspektorField(int index) {
    if (_inspektorControllers.length > 1) {
      setState(() {
        final c = _inspektorControllers.removeAt(index);
        c.dispose();
      });
    } else {
      _inspektorControllers[0].clear();
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _noSpkController.dispose();
    _tglMulaiSpkController.dispose();
    _noSpmkController.dispose();
    _tglMulaiSpmkController.dispose();
    _jangkaWaktuController.dispose();
    _tglSelesaiSpmkController.dispose();
    _nilaiKontrakController.dispose();
    for (var c in _dinasControllers) {
      c.dispose();
    }
    _sumberDanaController.dispose();
    _deskripsiController.dispose();
    _siteEngineerController.dispose();
    for (var c in _inspektorControllers) {
      c.dispose();
    }
    _administrasiController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, TextEditingController controller, {bool isMulaiSpmk = false}) async {
    final firstDate = DateTime(2000);
    final lastDate = DateTime(2101);
    DateTime initial = WeeklyReportModel.parseIndonesianDate(controller.text) ??
        ((isMulaiSpmk && _tglMulaiSpmk != null) ? _tglMulaiSpmk! : DateTime.now());
    if (initial.isBefore(firstDate)) initial = firstDate;
    if (initial.isAfter(lastDate)) initial = lastDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('id', 'ID'),
    );
    if (picked != null && mounted) {
      setState(() {
        // Format as dd MMMM yyyy in Indonesian
        controller.text = DateFormat('dd MMMM yyyy', 'id_ID').format(picked);
        
        if (isMulaiSpmk) {
          _tglMulaiSpmk = picked;
          _updateEndDate();
        }
      });
    }
  }

  void _updateEndDate() {
    final days = int.tryParse(_jangkaWaktuController.text.trim());
    if (_tglMulaiSpmk != null && days != null && days > 0) {
      // Jangka waktu N hari kalender dihitung mulai dari tanggal mulai SPMK (inklusif)
      // Misal mulai 1 September 2026 dan jangka waktu 90 hari kalender, maka selesai 29 November 2026
      final endDate = DateTime(
        _tglMulaiSpmk!.year,
        _tglMulaiSpmk!.month,
        _tglMulaiSpmk!.day + days - 1,
      );
      _tglSelesaiSpmk = endDate;
      _tglSelesaiSpmkController.text = DateFormat('dd MMMM yyyy', 'id_ID').format(endDate);
    } else {
      _tglSelesaiSpmk = null;
      _tglSelesaiSpmkController.text = '';
    }
  }

  int get _hariKalender {
    final days = int.tryParse(_jangkaWaktuController.text.trim());
    if (days != null && days > 0) {
      return days;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final pageTitle = widget.contractToEdit != null ? 'Edit Kontrak' : 'Tambah Kontrak Baru';
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    final mainBody = SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: SakaCenteredContent(
          maxWidth: 960,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SakaSectionHeader(
                title: widget.contractToEdit != null
                    ? 'Pembaruan Data Kontrak'
                    : 'Registrasi Kontrak Baru',
                subtitle: 'Lengkapi informasi pokok SPK, SPMK, instansi terkait, dan struktur personel konsultan.',
                icon: Icons.edit_document,
              ),
              const SizedBox(height: 18),
              SakaSurfaceCard(
                padding: const EdgeInsets.all(22),
                accentTopColor: colorScheme.primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Jenis Kegiatan
                    DropdownButtonFormField<String>(
                      value: _jenisKegiatan,
                      dropdownColor: colorScheme.surface,
                      decoration: InputDecoration(
                        labelText: 'Jenis Kegiatan',
                        labelStyle: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                        filled: true,
                        fillColor: semantic.surfaceVariant,
                        prefixIcon: Icon(Icons.engineering, color: semantic.textSecondary),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: colorScheme.primary, width: 2),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      items: ['Pengawasan Teknis', 'Perencanaan Teknis'].map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(
                            value,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _jenisKegiatan = newValue;
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    // Nama Kegiatan
                    _buildTextField(
                      controller: _namaController,
                      label: 'Nama Kegiatan / Kontrak',
                      icon: Icons.business,
                      floatingLabel: true,
                    ),
                    const SizedBox(height: 22),

                    // SPK
                    Text(
                      'Detail Surat Perintah Kerja (SPK)',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildTextField(
                      controller: _noSpkController,
                      label: 'Nomor SPK',
                      icon: Icons.description_outlined,
                      floatingLabel: true,
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => _selectDate(context, _tglMulaiSpkController),
                      child: IgnorePointer(
                        child: _buildTextField(
                          controller: _tglMulaiSpkController,
                          label: 'Tanggal Mulai SPK',
                          icon: Icons.calendar_today,
                          floatingLabel: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SakaSurfaceCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SPMK
                    Text(
                      'Surat Perintah Mulai Kerja (SPMK)',
                      style: TextStyle(
                        fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _noSpmkController,
              label: 'Nomor SPMK',
              icon: Icons.assignment_outlined,
              floatingLabel: true,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => _selectDate(context, _tglMulaiSpmkController, isMulaiSpmk: true),
              child: IgnorePointer(
                child: _buildTextField(
                  controller: _tglMulaiSpmkController,
                  label: 'Tanggal Mulai SPMK',
                  icon: Icons.calendar_today,
                  floatingLabel: true,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _jangkaWaktuController,
                    label: 'Jangka Waktu',
                    suffixText: 'Hari',
                    icon: Icons.timelapse_outlined,
                    floatingLabel: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (val) {
                      setState(() {
                        _updateEndDate();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTextField(
                    controller: _tglSelesaiSpmkController,
                    label: 'Tgl Akhir SPMK',
                    icon: Icons.event_available,
                    floatingLabel: true,
                    readOnly: true,
                    fillColor: semantic.surfaceVariant,
                  ),
                ),
              ],
            ),
            if (_tglMulaiSpmk != null && _hariKalender > 0 && _tglSelesaiSpmk != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: semantic.successContainer,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: semantic.success.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline, size: 18, color: semantic.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Masa Pelaksanaan: $_hariKalender Hari Kalender\nBerakhir pada: ${_tglSelesaiSpmkController.text}',
                        style: TextStyle(
                          color: semantic.success,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Nilai Kontrak
            _buildTextField(
              controller: _nilaiKontrakController,
              label: 'Nilai Kontrak',
              hint: '0',
              icon: Icons.monetization_on_outlined,
              floatingLabel: true,
              prefixText: 'Rp ',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [RupiahInputFormatter(allowDecimals: true)],
            ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            SakaSurfaceCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
            // Instansi / Dinas Terkait
            Text(
              'Instansi / Dinas Terkait',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            // Dropdown to link Dinas account from Firestore
            Text(
              'Tautkan Akun Dinas Terdaftar (Admin)',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: semantic.textSecondary, letterSpacing: 0.3),
            ),
            const SizedBox(height: 8),
            if (_loadingDinasUsers)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: semantic.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colorScheme.outline),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.primary)),
                    const SizedBox(width: 10),
                    Text('Memuat daftar akun dinas...', style: TextStyle(fontSize: 12, color: semantic.textSecondary)),
                  ],
                ),
              )
            else if (_dinasUsers.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: semantic.successContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: semantic.success.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: semantic.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Belum ada akun Dinas aktif di menu Admin. Silakan ketik nama dinas manual.',
                        style: TextStyle(fontSize: 11.5, color: semantic.success),
                      ),
                    ),
                  ],
                ),
              )
            else
              DropdownButtonFormField<String>(
                value: _dinasUsers.any((u) => u['uid'] == _selectedDinasUid)
                    ? _selectedDinasUid
                    : null,
                dropdownColor: colorScheme.surface,
                isExpanded: true,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: colorScheme.outline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
                  ),
                  fillColor: semantic.surfaceVariant,
                  filled: true,
                  hintText: 'Pilih akun dinas agar terhubung ke dashboard-nya',
                  hintStyle: TextStyle(fontSize: 12, color: semantic.textSecondary),
                ),
                items: [
                  DropdownMenuItem<String>(
                    value: null,
                    child: Text(
                      '— Tanpa Tautan Akun (Input Manual) —',
                      style: TextStyle(fontSize: 12.5, color: semantic.textSecondary, fontStyle: FontStyle.italic),
                    ),
                  ),
                  ..._dinasUsers.map((user) {
                    final label = '${user['namaLengkap']} (${user['companyOrAgency']})';
                    return DropdownMenuItem<String>(
                      value: user['uid'] as String,
                      child: Text(
                        label,
                        style: TextStyle(fontSize: 12.5, color: colorScheme.onSurface),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                ],
                onChanged: (uid) {
                  setState(() {
                    _selectedDinasUid = uid;
                    if (uid != null) {
                      final user = _dinasUsers.firstWhere(
                        (u) => u['uid'] == uid,
                        orElse: () => <String, dynamic>{},
                      );
                      if (user.isNotEmpty) {
                        final chosenName = (user['companyOrAgency']?.toString().trim().isNotEmpty == true)
                            ? user['companyOrAgency'].toString().trim()
                            : user['namaLengkap']?.toString().trim() ?? '';
                        if (chosenName.isNotEmpty) {
                          if (_dinasControllers.isNotEmpty) {
                            _dinasControllers.first.text = chosenName;
                          } else {
                            _dinasControllers.add(TextEditingController(text: chosenName));
                          }
                        }
                      }
                    }
                  });
                },
              ),
            const SizedBox(height: 16),
            ..._dinasControllers.asMap().entries.map((entry) {
              int index = entry.key;
              TextEditingController controller = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: controller,
                        label: 'Nama Dinas ${index + 1}',
                        icon: Icons.account_balance,
                        floatingLabel: true,
                      ),
                    ),
                    if (_dinasControllers.length > 1)
                      IconButton(
                        icon: Icon(Icons.remove_circle_outline, color: semantic.danger),
                        onPressed: () {
                          setState(() {
                            _dinasControllers.removeAt(index);
                          });
                        },
                      ),
                  ],
                ),
              );
            }),
            InkWell(
              onTap: () {
                setState(() {
                  _dinasControllers.add(TextEditingController());
                });
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_circle_outline, color: colorScheme.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Tambah Dinas Lain',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Sumber Dana
            _buildTextField(
              controller: _sumberDanaController,
              label: 'Sumber Dana',
              icon: Icons.monetization_on,
              floatingLabel: true,
            ),
            const SizedBox(height: 20),

            // Deskripsi
            TextFormField(
              controller: _deskripsiController,
              maxLines: 4,
              style: TextStyle(color: colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Deskripsi Kegiatan',
                labelStyle: TextStyle(color: semantic.textSecondary),
                hintStyle: TextStyle(color: semantic.textSecondary, fontWeight: FontWeight.normal),
                filled: true,
                fillColor: semantic.surfaceVariant,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: colorScheme.primary),
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
            const SizedBox(height: 24),

            // Struktur Organisasi Personel Konsultan
            Text(
              'Struktur Personel Konsultan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),

            // 1. Site Engineer (1 Orang)
            _buildTextField(
              controller: _siteEngineerController,
              label: 'Site Engineer',
              icon: Icons.engineering_outlined,
              floatingLabel: true,
            ),
            const SizedBox(height: 16),

            // 2. Inspektor (1 - 4 Orang Fleksibel)
            ..._inspektorControllers.asMap().entries.map((entry) {
              final idx = entry.key;
              final ctrl = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: _buildTextField(
                        controller: ctrl,
                        label: _inspektorControllers.length > 1
                            ? 'Inspektor ${idx + 1}'
                            : 'Inspektor',
                        icon: Icons.verified_user_outlined,
                        floatingLabel: true,
                      ),
                    ),
                    if (_inspektorControllers.length > 1) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(Icons.remove_circle_outline, color: semantic.danger),
                        tooltip: 'Hapus Inspektor ${idx + 1}',
                        onPressed: () => _removeInspektorField(idx),
                      ),
                    ],
                  ],
                ),
              );
            }),

            // Tombol Tambah Inspektor (maksimal 4)
            if (_inspektorControllers.length < 4) ...[
              InkWell(
                onTap: _addInspektorField,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_circle_outline, color: colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Tambah Inspektor',
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 3. Administrasi (1 Orang)
            _buildTextField(
              controller: _administrasiController,
              label: 'Administrasi',
              icon: Icons.assignment_ind_outlined,
              floatingLabel: true,
            ),
            const SizedBox(height: 40),

            // Simpan Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final provider = Provider.of<ContractProvider>(context, listen: false);
                  
                  List<String> dinasList = _dinasControllers
                      .map((c) => c.text.trim())
                      .where((text) => text.isNotEmpty)
                      .toList();

                  // SINKRONISASI RELASI DINAS: Tentukan dinasUid efektif
                  String effectiveDinasUid = (_selectedDinasUid ?? '').trim();

                  // Jika dropdown dipilih tapi textfield dinas kosong, isi dari profil akun dinas
                  if (effectiveDinasUid.isNotEmpty && dinasList.isEmpty && _dinasUsers.isNotEmpty) {
                    final u = _dinasUsers.firstWhere(
                      (user) => user['uid'] == effectiveDinasUid,
                      orElse: () => <String, dynamic>{},
                    );
                    final chosen = (u['companyOrAgency']?.toString().trim().isNotEmpty == true)
                        ? u['companyOrAgency'].toString().trim()
                        : u['namaLengkap']?.toString().trim() ?? '';
                    if (chosen.isNotEmpty) {
                      dinasList.add(chosen);
                    }
                  }

                  // Jika dropdown tidak dipilih (manual) tetapi nama cocok dengan akun dinas terdaftar di Admin, otomatis kaitkan UID-nya
                  if (effectiveDinasUid.isEmpty && dinasList.isNotEmpty && _dinasUsers.isNotEmpty) {
                    for (final user in _dinasUsers) {
                      final uid = user['uid']?.toString() ?? '';
                      final comp = (user['companyOrAgency'] ?? '').toString().trim().toLowerCase();
                      final name = (user['namaLengkap'] ?? '').toString().trim().toLowerCase();
                      for (final d in dinasList) {
                        final clean = d.trim().toLowerCase();
                        if (clean.isEmpty) continue;
                        if ((comp.isNotEmpty && (clean.contains(comp) || comp.contains(clean))) ||
                            (name.isNotEmpty && (clean.contains(name) || name.contains(clean)))) {
                          effectiveDinasUid = uid;
                          break;
                        }
                      }
                      if (effectiveDinasUid.isNotEmpty) break;
                    }
                  }

                  final siteEng = _siteEngineerController.text.trim();
                  final adminis = _administrasiController.text.trim();
                  final inspekList = _inspektorControllers
                      .map((c) => c.text.trim())
                      .where((t) => t.isNotEmpty)
                      .toList();

                  Map<String, dynamic>? strukturMap;
                  if (siteEng.isNotEmpty || inspekList.isNotEmpty || adminis.isNotEmpty) {
                    strukturMap = {
                      'siteEngineer': siteEng,
                      'inspektors': inspekList,
                      'administrasi': adminis,
                    };
                  }

                  if (widget.contractToEdit != null) {
                    final latestOld = provider.contracts.firstWhere(
                      (c) => c.id == widget.contractToEdit!.id,
                      orElse: () => widget.contractToEdit!,
                    );
                    final baseUpdatedContract = ContractModel(
                      id: latestOld.id,
                      jenisKegiatan: _jenisKegiatan ?? 'Pengawasan Teknis',
                      namaKontrak: _namaController.text.isEmpty ? 'Proyek' : _namaController.text,
                      nomorSpk: _noSpkController.text,
                      tglMulaiSpk: _tglMulaiSpkController.text,
                      nomorSpmk: _noSpmkController.text,
                      tglMulaiSpmk: _tglMulaiSpmkController.text,
                      tglSelesaiSpmk: _tglSelesaiSpmkController.text,
                      hariKalender: _hariKalender,
                      nilaiKontrak: _formatSavedNilaiKontrak(_nilaiKontrakController.text),
                      instansiDinas: dinasList,
                      dinasUid: effectiveDinasUid,
                      sumberDana: _sumberDanaController.text,
                      deskripsi: _deskripsiController.text,
                      progressFisik: latestOld.progressFisik,
                      folders: latestOld.folders,
                      kegiatans: latestOld.kegiatans,
                      strukturOrganisasi: strukturMap,
                    );

                    ContractModel finalContractToSave = baseUpdatedContract;
                    bool syncedToKegiatan = false;

                    final analysis = ExecutionPeriodHelper.analyzeContractDateChange(
                      latestOld,
                      baseUpdatedContract,
                    );

                    if (analysis.datesChanged && baseUpdatedContract.kegiatans.isNotEmpty) {
                      final decision = await showDialog<String>(
                        context: context,
                        barrierDismissible: false,
                        builder: (dlgCtx) {
                          final dlgColorScheme = dlgCtx.colorScheme;
                          final dlgSemantic = dlgCtx.semantic;
                          return AlertDialog(
                            backgroundColor: dlgColorScheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: dlgColorScheme.outline),
                            ),
                            title: Row(
                              children: [
                                Icon(Icons.sync_alt_rounded, color: dlgColorScheme.primary, size: 24),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Sinkronkan Tanggal ke Kegiatan?',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: dlgColorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Periode pelaksanaan kontrak diubah:\n'
                                  '• Lama: ${analysis.oldPeriodLabel}\n'
                                  '• Baru: ${analysis.newPeriodLabel}',
                                  style: TextStyle(fontSize: 13, height: 1.5, color: dlgColorScheme.onSurface),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Apakah Anda ingin menyinkronkan tanggal pelaksanaan ini ke ${analysis.totalKegiatans} kegiatan di dalam kontrak?',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: dlgColorScheme.onSurface),
                                ),
                                if (analysis.hasHistoricalReportsOutside) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: dlgSemantic.warningContainer,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: dlgSemantic.warning),
                                    ),
                                    child: Text(
                                      'Catatan: Ditemukan ${analysis.dailyReportsOutsideCount} Laporan Harian dan '
                                      '${analysis.weeklyReportsOutsideCount} Laporan Mingguan historis di luar rentang baru. '
                                      'Data laporan historis TIDAK akan dihapus dan tetap tersimpan aman.',
                                      style: TextStyle(fontSize: 11.5, color: dlgSemantic.warning, height: 1.4),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dlgCtx, 'cancel'),
                                child: Text('Batal', style: TextStyle(color: dlgSemantic.textSecondary)),
                              ),
                              OutlinedButton(
                                onPressed: () => Navigator.pop(dlgCtx, 'contract_only'),
                                child: const Text('Kontrak Saja'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(dlgCtx, 'sync'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: dlgColorScheme.primary,
                                  foregroundColor: dlgColorScheme.onPrimary,
                                ),
                                child: const Text('Sinkronkan Kegiatan'),
                              ),
                            ],
                          );
                        },
                      );

                      if (!context.mounted) return;
                      if (decision == null || decision == 'cancel') {
                        return;
                      }
                      if (decision == 'sync') {
                        finalContractToSave = ExecutionPeriodHelper.syncContractDatesToKegiatans(
                          oldContract: latestOld,
                          newContract: baseUpdatedContract,
                          forceSyncAll: true,
                        );
                        syncedToKegiatan = true;
                      }
                    }

                    await provider.updateContract(finalContractToSave);
                    if (!context.mounted) return;
                    try {
                      final timeline = Provider.of<TimelineProvider>(context, listen: false);
                      timeline.logEvent(
                        actorName: UserProfileProvider.actorNameOf(context),
                        actorRole: UserProfileProvider.actorRoleOf(context),
                        actionType: 'UPDATE',
                        entityType: 'KONTRAK',
                        contractId: finalContractToSave.id,
                        contractName: finalContractToSave.namaKontrak,
                        dinasName: finalContractToSave.instansiDinas.isNotEmpty
                            ? finalContractToSave.instansiDinas.first
                            : 'DPU-PR Kab. Purbalingga',
                        title: 'Pembaruan Kontrak: ${finalContractToSave.namaKontrak}',
                        description: syncedToKegiatan
                            ? 'Data administrasi kontrak & tanggal ${finalContractToSave.kegiatans.length} kegiatan disinkronkan (${finalContractToSave.tglMulaiSpmk} - ${finalContractToSave.tglSelesaiSpmk}).'
                            : 'Data administrasi kontrak diperbarui (SPK: ${finalContractToSave.nomorSpk}).',
                      );
                    } catch (_) {}
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          syncedToKegiatan
                              ? 'Kontrak dan tanggal kegiatan berhasil disinkronkan'
                              : 'Kontrak berhasil diperbarui',
                        ),
                      ),
                    );
                  } else {
                    final newContract = ContractModel(
                      id: provider.generateId(),
                      jenisKegiatan: _jenisKegiatan ?? 'Pengawasan Teknis',
                      namaKontrak: _namaController.text.isEmpty ? 'Proyek Baru' : _namaController.text,
                      nomorSpk: _noSpkController.text,
                      tglMulaiSpk: _tglMulaiSpkController.text,
                      nomorSpmk: _noSpmkController.text,
                      tglMulaiSpmk: _tglMulaiSpmkController.text,
                      tglSelesaiSpmk: _tglSelesaiSpmkController.text,
                      hariKalender: _hariKalender,
                      nilaiKontrak: _formatSavedNilaiKontrak(_nilaiKontrakController.text),
                      instansiDinas: dinasList,
                      dinasUid: effectiveDinasUid,
                      sumberDana: _sumberDanaController.text,
                      deskripsi: _deskripsiController.text,
                      progressFisik: 0.0,
                      strukturOrganisasi: strukturMap,
                    );
                    await provider.addContract(newContract);
                    if (!context.mounted) return;
                    try {
                      final timeline = Provider.of<TimelineProvider>(context, listen: false);
                      timeline.logEvent(
                        actorName: UserProfileProvider.actorNameOf(context),
                        actorRole: UserProfileProvider.actorRoleOf(context),
                        actionType: 'CREATE',
                        entityType: 'KONTRAK',
                        contractId: newContract.id,
                        contractName: newContract.namaKontrak,
                        dinasName: newContract.instansiDinas.isNotEmpty
                            ? newContract.instansiDinas.first
                            : 'DPU-PR Kab. Purbalingga',
                        title: 'Pembuatan Kontrak Baru: ${newContract.namaKontrak}',
                        description: 'Kontrak pengawasan teknis baru ditambahkan ke sistem.',
                      );
                    } catch (_) {}
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kontrak berhasil ditambahkan')),
                    );
                  }
                  if (!context.mounted) return;
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context, true);
                  } else {
                    goBackOrParent(context, '/kontrak');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  widget.contractToEdit != null ? 'Simpan Perubahan' : 'Simpan Kontrak',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
        ),
      );

    if (isDesktop) {
      return WebDashboardLayout(
        title: pageTitle,
        activeMenu: 'kontrak',
        showBackButton: true,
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
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => goBackOrParent(context, '/kontrak'),
        ),
        title: Text(
          pageTitle,
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: mainBody,
    );
  }

  String _formatSavedNilaiKontrak(String input) {
    final clean = input.trim();
    if (clean.isEmpty) return '';
    final withoutRp = clean.replaceAll('Rp', '').replaceAll('rp', '').trim();
    final formatted = RupiahUtil.formatString(withoutRp, allowDecimals: true);
    return formatted.isNotEmpty ? 'Rp $formatted' : '';
  }

  Widget _buildTextField({
    TextEditingController? controller,
    required String label,
    String? hint,
    required IconData icon,
    bool floatingLabel = false,
    TextStyle? hintStyle,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    bool readOnly = false,
    String? prefixText,
    String? suffixText,
    ValueChanged<String>? onChanged,
    Color? fillColor,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      style: TextStyle(color: colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: floatingLabel ? label : null,
        hintText: hint,
        hintStyle: hintStyle ?? TextStyle(
          color: semantic.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: TextStyle(
          color: semantic.textSecondary,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: semantic.textSecondary),
        prefixText: prefixText,
        prefixStyle: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        suffixText: suffixText,
        suffixStyle: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        filled: true,
        fillColor: fillColor ?? semantic.surfaceVariant,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}
