import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/screens/detail_kegiatan_screen.dart';
import 'package:tata_saka_app/screens/detail_kontrak_screen.dart';
import 'package:tata_saka_app/screens/tambah_kontrak_screen.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/utils/contract_access.dart';
import 'package:tata_saka_app/utils/progress_calculator.dart';
import 'package:tata_saka_app/utils/web_navigation.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';

class KontrakScreen extends StatefulWidget {
  final bool isEmbedded;
  const KontrakScreen({super.key, this.isEmbedded = false});

  @override
  State<KontrakScreen> createState() => _KontrakScreenState();
}

class _KontrakScreenState extends State<KontrakScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double _calcKegiatanProgress(
    Map<String, dynamic> keg, {
    ContractModel? contract,
  }) =>
      ProgressCalculator.calculateKegiatanProgress(keg, contract: contract);

  @override
  Widget build(BuildContext context) {
    UserProfileProvider? userProf;
    try {
      userProf = Provider.of<UserProfileProvider>(context);
    } catch (_) {
      userProf = null;
    }
    final safeUserProf = userProf ?? UserProfileProvider();
    final contractProv = Provider.of<ContractProvider>(context);
    final allContracts = contractProv.contracts;

    final isKontraktor = safeUserProf.isKontraktor;
    final isDinas = safeUserProf.isDinas;
    final isKonsultan = safeUserProf.isKonsultan;

    final String titleText = isKontraktor ? 'Kegiatan Saya' : 'Daftar Kontrak';
    final String hintSearch = isKontraktor ? 'Cari Kegiatan...' : 'Cari Kontrak...';
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: widget.isEmbedded
          ? null
          : AppBar(
              backgroundColor: colorScheme.surface,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
                onPressed: () => goBackWithShellHistory(context),
              ),
              title: Text(
                titleText,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
            ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Search Box + Tombol Tambah Kontrak Baru (Konsultan)
            if (ResponsiveBreakpoints.isDesktop(context))
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: semantic.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorScheme.outline),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 13.5,
                        ),
                        decoration: InputDecoration(
                          filled: false,
                          hintText: hintSearch,
                          hintStyle: TextStyle(
                            color: semantic.textSecondary,
                            fontSize: 13.5,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: semantic.textSecondary,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isKonsultan) ...[
                    const SizedBox(width: 14),
                    WebActionButton(
                      label: 'Tambah Kontrak Baru',
                      icon: Icons.add,
                      variant: WebButtonVariant.primary,
                      size: WebButtonSize.formSubmit,
                      onPressed: () {
                        final router = GoRouter.maybeOf(context);
                        if (router != null) {
                          router.go('/kontrak/tambah');
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const TambahKontrakScreen(),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ],
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: semantic.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorScheme.outline),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(
                          color: colorScheme.onSurface,
                          fontSize: 13.5,
                        ),
                        decoration: InputDecoration(
                          filled: false,
                          hintText: hintSearch,
                          hintStyle: TextStyle(
                            color: semantic.textSecondary,
                            fontSize: 13.5,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: semantic.textSecondary,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // Tombol Tambah Kontrak Baru: HANYA DITAMPILKAN UNTUK KONSULTAN
              if (isKonsultan) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final router = GoRouter.maybeOf(context);
                      if (router != null) {
                        router.go('/kontrak/tambah');
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TambahKontrakScreen(),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Kontrak Baru'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 18),

            // Content List
            Expanded(
              child: isKontraktor
                  ? _buildContractorKegiatanList(context, safeUserProf, allContracts)
                  : _buildContractList(context, isKonsultan, isDinas, safeUserProf, allContracts),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TAMPILAN KHUSUS KONTRAKTOR: HANYA KEGIATAN MEREKA ───
  Widget _buildContractorKegiatanList(
    BuildContext context,
    UserProfileProvider userProf,
    List<ContractModel> allContracts,
  ) {
    String currentUserUid = '';
    try {
      currentUserUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    } catch (_) {}
    final searchQuery = _searchController.text.trim().toLowerCase();

    final List<Map<String, dynamic>> myKegiatans = [];
    final List<int> kegIndices = [];
    final List<ContractModel> parentContracts = [];

    for (final c in allContracts) {
      for (int i = 0; i < c.kegiatans.length; i++) {
        final k = c.kegiatans[i];
        final kNama = (k['namaKegiatan'] ?? '').toString().toLowerCase();

        if (!ContractAccess.kegiatanOwnedByKontraktor(
          k,
          contractorUid: currentUserUid,
          fullName: userProf.namaLengkap,
          companyOrAgency: userProf.companyOrAgency,
          username: userProf.username,
        )) {
          continue;
        }

        if (searchQuery.isEmpty || kNama.contains(searchQuery)) {
          myKegiatans.add(k);
          kegIndices.add(i);
          parentContracts.add(c);
        }
      }
    }

    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    if (myKegiatans.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_late_outlined, size: 52, color: semantic.textSecondary),
            const SizedBox(height: 12),
            Text(
              'Belum Ada Kegiatan Ditugaskan',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: colorScheme.onSurface),
            ),
            const SizedBox(height: 6),
            Text(
              'Kegiatan yang ditugaskan kepada ${userProf.namaLengkap} akan tampil di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: semantic.textSecondary, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: myKegiatans.length,
      itemBuilder: (context, idx) {
        final k = myKegiatans[idx];
        final parentContract = parentContracts[idx];
        final kIndex = kegIndices[idx];
        final prog = _calcKegiatanProgress(k, contract: parentContract);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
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
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openKegiatanDetail(context, parentContract, kIndex),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: semantic.accentContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.assignment, color: semantic.accent, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                k['namaKegiatan'] ?? 'Nama Kegiatan',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${k['lokasi'] ?? '-'} • ${k['sumberDana'] ?? 'APBD'}',
                                style: TextStyle(color: semantic.textSecondary, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: semantic.textSecondary),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Nilai Kontrak Kegiatan:', style: TextStyle(fontSize: 12, color: semantic.textSecondary)),
                        Text(
                          (k['nilaiKontrak'] ?? '-').toString(),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: prog / 100.0,
                              minHeight: 8,
                              backgroundColor: semantic.surfaceVariant,
                              valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${prog.toStringAsFixed(1)}%',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: colorScheme.onSurface),
                        ),
                      ],
                    ),
                    if (ResponsiveBreakpoints.isDesktop(context)) ...[
                      const SizedBox(height: 14),
                      Divider(height: 1, color: colorScheme.outline),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: WebActionButton(
                          label: 'Buka Kegiatan',
                          icon: Icons.open_in_new_rounded,
                          variant: WebButtonVariant.primary,
                          size: WebButtonSize.card,
                          onPressed: () => _openKegiatanDetail(
                            context,
                            parentContract,
                            kIndex,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ─── TAMPILAN DAFTAR KONTRAK UNTUK KONSULTAN DAN DINAS ───
  Widget _buildContractList(
    BuildContext context,
    bool isKonsultan,
    bool isDinas,
    UserProfileProvider userProf,
    List<ContractModel> allContracts,
  ) {
    final searchQuery = _searchController.text.trim().toLowerCase();

    List<ContractModel> filteredContracts = allContracts;
    if (isDinas) {
      filteredContracts = filteredContracts.where((c) {
        return c.isOwnedByDinas(
          dinasUserUid: userProf.uid,
          companyOrAgency: userProf.companyOrAgency,
          userFullName: userProf.namaLengkap,
        );
      }).toList();
    }

    if (searchQuery.isNotEmpty) {
      filteredContracts = filteredContracts.where((c) {
        return c.namaKontrak.toLowerCase().contains(searchQuery) ||
            c.nomorSpk.toLowerCase().contains(searchQuery);
      }).toList();
    }

    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;

    if (filteredContracts.isEmpty) {
      return Center(
        child: Text(
          'Belum ada kontrak yang sesuai.',
          style: TextStyle(color: semantic.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: filteredContracts.length,
      itemBuilder: (context, index) {
        final contract = filteredContracts[index];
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
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                context.go('/kontrak/${contract.id}?tab=0', extra: contract);
              },
              onLongPress: isKonsultan ? () => _showContractOptions(context, contract) : null,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            contract.namaKontrak,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        // Opsi Menu Edit/Hapus Kontrak HANYA untuk Konsultan (Mobile)
                        if (isKonsultan &&
                            !ResponsiveBreakpoints.isDesktop(context))
                          IconButton(
                            icon: Icon(
                              Icons.more_vert,
                              size: 20,
                              color: semantic.textSecondary,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () =>
                                _showContractOptions(context, contract),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      contract.nomorSpk.isNotEmpty ? contract.nomorSpk : '-',
                      style: TextStyle(
                        color: semantic.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: semantic.successContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle, size: 8, color: semantic.success),
                              const SizedBox(width: 6),
                              Text(
                                contract.status == 'Selesai' ? 'Selesai' : 'Progres',
                                style: TextStyle(
                                  color: semantic.success,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${(contract.progressFisik * 100).toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: contract.progressFisik,
                        backgroundColor: semantic.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
                        minHeight: 6,
                      ),
                    ),
                    if (ResponsiveBreakpoints.isDesktop(context)) ...[
                      const SizedBox(height: 14),
                      Divider(height: 1, color: colorScheme.outline),
                      const SizedBox(height: 12),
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
                                tooltip: 'Edit Kontrak',
                                icon: Icons.edit_outlined,
                                variant: WebButtonVariant.secondary,
                                size: WebButtonSize.card,
                                onPressed: () =>
                                    _openEditContract(context, contract),
                              ),
                              WebIconActionButton(
                                icon: Icons.delete_outline,
                                tooltip: 'Hapus Kontrak',
                                isDanger: true,
                                size: WebButtonSize.card,
                                onPressed: () =>
                                    _confirmDeleteContract(context, contract),
                              ),
                            ],
                            WebActionButton(
                              label: 'Buka Kontrak',
                              icon: Icons.open_in_new_rounded,
                              variant: WebButtonVariant.primary,
                              size: WebButtonSize.card,
                              onPressed: () {
                                context.go(
                                  '/kontrak/${contract.id}?tab=0',
                                  extra: contract,
                                );
                              },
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
      },
    );
  }

  void _openKegiatanDetail(
    BuildContext context,
    ContractModel parentContract,
    int kIndex,
  ) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(
        '/kegiatan/${parentContract.id}/$kIndex',
        extra: parentContract,
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetailKegiatanScreen(
            contract: parentContract,
            kegiatanIndex: kIndex,
          ),
        ),
      );
    }
  }

  void _openEditContract(BuildContext context, ContractModel contract) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/kontrak/${contract.id}/edit', extra: contract);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TambahKontrakScreen(contractToEdit: contract),
        ),
      );
    }
  }

  void _showContractOptions(BuildContext context, ContractModel contract) {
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
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.edit_outlined, color: colorScheme.primary),
                title: Text(
                  'Edit Kontrak',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _openEditContract(context, contract);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: semantic.danger),
                title: Text(
                  'Hapus Kontrak',
                  style: TextStyle(color: semantic.danger, fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDeleteContract(context, contract);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteContract(BuildContext context, ContractModel contract) {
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
        title: const Text('Hapus Kontrak', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'Apakah Anda yakin ingin menghapus kontrak "${contract.namaKontrak}"?\nSeluruh data kegiatan di dalamnya akan ikut terhapus.',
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
            onPressed: () async {
              Navigator.pop(ctx);
              final contractProv = Provider.of<ContractProvider>(context, listen: false);
              final userProf = Provider.of<UserProfileProvider>(context, listen: false);
              final timeline = Provider.of<TimelineProvider>(context, listen: false);
              final messenger = ScaffoldMessenger.of(context);

              final actorName = userProf.namaLengkap.trim().isNotEmpty
                  ? userProf.namaLengkap.trim()
                  : 'CV. Tata Saka Consultant';
              final actorRole = userProf.role.trim().isNotEmpty ? userProf.role.trim() : 'Konsultan';

              try {
                await timeline.logEvent(
                  actorName: actorName,
                  actorRole: actorRole,
                  actionType: 'DELETE',
                  entityType: 'KONTRAK',
                  contractId: contract.id,
                  contractName: contract.namaKontrak,
                  dinasName: contract.instansiDinas.isNotEmpty
                      ? contract.instansiDinas.first
                      : null,
                  title: 'Penghapusan Kontrak: ${contract.namaKontrak}',
                  description: 'Kontrak "${contract.namaKontrak}" beserta seluruh kegiatan dan laporannya telah dihapus dari sistem.',
                );
              } catch (e) {
                debugPrint('Gagal mencatat timeline penghapusan kontrak: $e');
              }
              await contractProv.deleteContract(contract.id);
              messenger.showSnackBar(
                const SnackBar(content: Text('Kontrak berhasil dihapus')),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
