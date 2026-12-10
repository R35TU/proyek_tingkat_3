import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/screens/detail_data_laporan_screen.dart';
import 'package:tata_saka_app/utils/contract_access.dart';
import 'package:tata_saka_app/utils/progress_calculator.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class DataLaporanScreen extends StatefulWidget {
  final bool isEmbedded;
  const DataLaporanScreen({super.key, this.isEmbedded = false});

  @override
  State<DataLaporanScreen> createState() => _DataLaporanScreenState();
}

class _DataLaporanScreenState extends State<DataLaporanScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isKegiatanOwnedByContractor(
    Map<String, dynamic> k,
    UserProfileProvider userProf,
  ) {
    final currentUserUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return ContractAccess.kegiatanOwnedByKontraktor(
      k,
      contractorUid: currentUserUid,
      fullName: userProf.namaLengkap,
      companyOrAgency: userProf.companyOrAgency,
      username: userProf.username,
    );
  }

  void _showPilihKegiatanSheet(
    BuildContext context,
    ContractModel contract,
    UserProfileProvider userProf,
  ) {
    final visibleIndices = <int>[];
    for (int i = 0; i < contract.kegiatans.length; i++) {
      if (!userProf.isKontraktor ||
          _isKegiatanOwnedByContractor(contract.kegiatans[i], userProf)) {
        visibleIndices.add(i);
      }
    }

    if (visibleIndices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Belum ada kegiatan pada kontrak ini. Silakan tambahkan kegiatan di menu Kontrak.',
          ),
        ),
      );
      return;
    }

    if (visibleIndices.length == 1) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.go(
          '/laporan/data/${contract.id}/${visibleIndices.first}',
          extra: contract,
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetailDataLaporanScreen(
              contract: contract,
              kegiatanIndex: visibleIndices.first,
            ),
          ),
        );
      }
      return;
    }

    final colorScheme = context.colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: colorScheme.outline),
      ),
      builder: (ctx) {
        final sheetColorScheme = ctx.colorScheme;
        final sheetSemantic = ctx.semantic;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: sheetColorScheme.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Kegiatan',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: sheetColorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        contract.namaKontrak,
                        style: TextStyle(
                          color: sheetSemantic.textSecondary,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Divider(height: 24, color: sheetColorScheme.outline),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: visibleIndices.length,
                    separatorBuilder: (context, idx) =>
                        Divider(height: 1, color: sheetColorScheme.outline),
                    itemBuilder: (context, idx) {
                      final originalIndex = visibleIndices[idx];
                      final k = contract.kegiatans[originalIndex];
                      final nama =
                          k['namaKegiatan'] ?? 'Kegiatan ${originalIndex + 1}';
                      final lokasi = k['lokasi'] ?? '-';
                      final kontraktor = k['kontraktor'] ?? '-';

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: sheetSemantic.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.work_outline,
                            color: sheetColorScheme.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          nama,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: sheetColorScheme.onSurface,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Lokasi: $lokasi • Kontraktor: $kontraktor',
                            style: TextStyle(
                              color: sheetSemantic.textSecondary,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: sheetSemantic.textSecondary,
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          final router = GoRouter.maybeOf(context);
                          if (router != null) {
                            router.go(
                              '/laporan/data/${contract.id}/$originalIndex',
                              extra: contract,
                            );
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DetailDataLaporanScreen(
                                  contract: contract,
                                  kegiatanIndex: originalIndex,
                                ),
                              ),
                            );
                          }
                        },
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

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    final mainBody = Column(
        children: [
          // Search Bar Only
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(bottom: BorderSide(color: colorScheme.outline)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: semantic.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outline),
              ),
              child: TextField(
                controller: _searchController,
                style: TextStyle(color: colorScheme.onSurface),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val.trim().toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  filled: false,
                  icon: Icon(Icons.search, color: semantic.textSecondary),
                  hintText: 'Cari Proyek atau Kegiatan..',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintStyle: TextStyle(color: semantic.textSecondary),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear,
                            color: semantic.textSecondary,
                            size: 20,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),

          // List Data Laporan
          Expanded(
            child: Consumer2<ContractProvider, UserProfileProvider>(
              builder: (context, provider, userProf, child) {
                var baseContracts = provider.contracts;
                if (userProf.isDinas) {
                  baseContracts = baseContracts.where((c) {
                    return c.isOwnedByDinas(
                      dinasUserUid: userProf.uid,
                      companyOrAgency: userProf.companyOrAgency,
                      userFullName: userProf.namaLengkap,
                    );
                  }).toList();
                } else if (userProf.isKontraktor) {
                  baseContracts = baseContracts.where((c) {
                    return c.kegiatans.any(
                      (k) => _isKegiatanOwnedByContractor(k, userProf),
                    );
                  }).toList();
                }

                if (baseContracts.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Text(
                        userProf.isDinas
                            ? 'Tidak ada kontrak yang terdaftar untuk instansi dinas Anda.'
                            : (userProf.isKontraktor
                                  ? 'Belum ada kegiatan pelaporan yang ditugaskan kepada Anda.'
                                  : 'Belum ada kontrak untuk dilapor.\nTambahkan kontrak baru pada menu Kontrak.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: semantic.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                }

                // Filter contracts and activities based on search query
                final filteredContracts = baseContracts.where((c) {
                  if (_searchQuery.isEmpty) return true;
                  final matchContract =
                      c.namaKontrak.toLowerCase().contains(_searchQuery) ||
                      c.nomorSpk.toLowerCase().contains(_searchQuery);
                  final matchKegiatan = c.kegiatans.any((k) {
                    if (userProf.isKontraktor &&
                        !_isKegiatanOwnedByContractor(k, userProf)) {
                      return false;
                    }
                    final nama = (k['namaKegiatan'] ?? '')
                        .toString()
                        .toLowerCase();
                    final lokasi = (k['lokasi'] ?? '').toString().toLowerCase();
                    return nama.contains(_searchQuery) ||
                        lokasi.contains(_searchQuery);
                  });
                  return matchContract || matchKegiatan;
                }).toList();

                if (filteredContracts.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Text(
                        'Tidak ditemukan proyek atau kegiatan yang cocok.',
                        style: TextStyle(color: semantic.textSecondary),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: filteredContracts.length,
                  itemBuilder: (context, index) {
                    final contract = filteredContracts[index];
                    return _buildContractCard(contract, userProf);
                  },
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
        title: 'Laporan Harian',
        activeMenu: 'laporan_harian',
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
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
          onPressed: () => goBackOrParent(context, '/laporan'),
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
      ),
      body: mainBody,
    );
  }

  Widget _buildContractCard(
    ContractModel contract,
    UserProfileProvider userProf,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final double progressPercentage = contract.progressPercent;
    final visibleEntries = contract.kegiatans.asMap().entries.where((entry) {
      if (!userProf.isKontraktor) return true;
      return _isKegiatanOwnedByContractor(entry.value, userProf);
    }).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
          // Contract Header
          InkWell(
            onTap: () => _showPilihKegiatanSheet(context, contract, userProf),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              contract.namaKontrak,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'SPK: ${contract.nomorSpk.isNotEmpty ? contract.nomorSpk : '-'}',
                              style: TextStyle(
                                color: semantic.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${visibleEntries.length} Kegiatan',
                          style: TextStyle(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.successContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 8,
                              color: semantic.success,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              contract.status == 'Selesai'
                                  ? 'Selesai'
                                  : 'Progres',
                              style: TextStyle(
                                color: semantic.success,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: contract.progressFisik,
                            backgroundColor: semantic.surfaceVariant,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              colorScheme.primary,
                            ),
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${progressPercentage.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          Divider(height: 1, color: colorScheme.outline),

          // Daftar Kegiatan List
          if (visibleEntries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: semantic.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Belum ada kegiatan pada kontrak ini.',
                      style: TextStyle(
                        color: semantic.textSecondary,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...visibleEntries.asMap().entries.map((listEntry) {
              final listIdx = listEntry.key;
              final originalIndex = listEntry.value.key;
              final k = listEntry.value.value;
              final namaKegiatan =
                  k['namaKegiatan'] ?? 'Kegiatan ${originalIndex + 1}';
              final lokasi = k['lokasi'] ?? '-';
              final kontraktor = k['kontraktor'] ?? '-';
              final double kegProgress = ProgressCalculator.calculateKegiatanProgress(
                k,
                contract: contract,
              );

              void openDetail() {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DetailDataLaporanScreen(
                      contract: contract,
                      kegiatanIndex: originalIndex,
                    ),
                  ),
                );
              }

              return InkWell(
                onTap: openDetail,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: listIdx < visibleEntries.length - 1
                          ? BorderSide(color: colorScheme.outline)
                          : BorderSide.none,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: semantic.surfaceVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.work_outline,
                          color: colorScheme.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              namaKegiatan,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                                fontSize: 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Lokasi: $lokasi ${kontraktor != '-' ? '• $kontraktor' : ''}',
                              style: TextStyle(
                                color: semantic.textSecondary,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: (kegProgress / 100.0).clamp(0.0, 1.0),
                                      backgroundColor: semantic.surfaceVariant,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        kegProgress > 0
                                            ? semantic.success
                                            : colorScheme.primary,
                                      ),
                                      minHeight: 4,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${kegProgress.toStringAsFixed(2)}%',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (ResponsiveBreakpoints.isDesktop(context))
                        WebActionButton(
                          label: 'Laporan',
                          icon: Icons.description_outlined,
                          trailingIcon: Icons.chevron_right_rounded,
                          variant: WebButtonVariant.accentOutlined,
                          size: WebButtonSize.toolbar,
                          onPressed: openDetail,
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: colorScheme.outline),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Laporan',
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right,
                                size: 14,
                                color: colorScheme.primary,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
