import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/models/timeline_event_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/utils/contract_access.dart';
import 'package:tata_saka_app/widgets/floating_glass_bottom_nav.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_action_button.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class TimelineScreen extends StatefulWidget {
  final bool isEmbedded;
  const TimelineScreen({super.key, this.isEmbedded = false});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  String? _selectedContractId;
  String? _selectedKegiatanName;

  /// UID & nama profil terakhir yang sudah disinkronkan ke cache nama pelaku.
  String _syncedActorUid = '';
  String _syncedActorName = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final contracts = context.read<ContractProvider>().contracts;
        context.read<TimelineProvider>().syncWithContracts(contracts);
        // Lengkapi nama pelaku dari profil terbaru (sekali per layar).
        context.read<TimelineProvider>().resolveActorNames(force: true);
      }
    });
  }

  /// Nama profil sendiri yang berubah harus langsung terlihat pada histori
  /// lama. Cukup perbarui cache lokal; tidak perlu membaca ulang Firestore.
  void _syncOwnActorName(
    UserProfileProvider userProf,
    TimelineProvider timelineProv,
  ) {
    final uid = userProf.uid.trim();
    final name = userProf.namaLengkap.trim();
    if (uid.isEmpty || name.isEmpty) return;
    if (uid == _syncedActorUid && name == _syncedActorName) return;
    _syncedActorUid = uid;
    _syncedActorName = name;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      timelineProv.applyLocalActorName(uid, name);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  final List<Map<String, dynamic>> _categoryTabs = [
    {'key': 'Semua', 'labelKey': 'timeline_cat_all', 'icon': Icons.all_inclusive},
    {'key': 'Kontrak & Kegiatan', 'labelKey': 'timeline_cat_contract', 'icon': Icons.business_center_outlined},
    {'key': 'RAB / BoQ', 'labelKey': 'timeline_cat_rab', 'icon': Icons.table_chart_outlined},
    {'key': 'Addendum (CCO)', 'labelKey': 'timeline_cat_cco', 'icon': Icons.difference_outlined},
    {'key': 'Laporan', 'labelKey': 'timeline_cat_report', 'icon': Icons.assignment_outlined},
    {'key': 'Dokumen', 'labelKey': 'timeline_cat_doc', 'icon': Icons.folder_shared_outlined},
  ];

  ({Color fg, Color bg}) _actionColors(BuildContext context, String actionType) {
    final semantic = context.semantic;
    final colorScheme = context.colorScheme;
    switch (actionType.toUpperCase()) {
      case 'CREATE':
        return (fg: semantic.success, bg: semantic.successContainer);
      case 'UPDATE':
        return (fg: semantic.warning, bg: semantic.warningContainer);
      case 'DELETE':
        return (fg: semantic.danger, bg: semantic.dangerContainer);
      case 'APPROVE':
        return (fg: semantic.accent, bg: semantic.accentContainer);
      case 'UPLOAD':
        return (fg: semantic.info, bg: semantic.infoContainer);
      default:
        return (fg: colorScheme.primary, bg: colorScheme.primaryContainer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProf = Provider.of<UserProfileProvider>(context);
    final timelineProv = Provider.of<TimelineProvider>(context);
    final contractProv = Provider.of<ContractProvider>(context);

    _syncOwnActorName(userProf, timelineProv);

    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final isDark = context.isDarkMode;
    final bgColor = colorScheme.surfaceContainerLowest;
    final cardColor = colorScheme.surface;
    final textDark = colorScheme.onSurface;
    final textLight = semantic.textSecondary;
    final borderColor = colorScheme.outline;

    // Dapatkan event terfilter
    final filteredEvents = timelineProv.getFilteredEvents(
      userProfile: userProf,
      contractId: _selectedContractId,
      kegiatanName: _selectedKegiatanName,
      category: _selectedCategory,
      searchQuery: _searchQuery,
    );

    // Kumpulkan opsi kegiatan yang relevan untuk role pengguna
    final availableKegiatans = <String>{};
    // Opsi kegiatan mengikuti kontrak yang boleh dilihat peran ini (aturan
    // sama dengan halaman Akun/Kontrak), bukan pencocokan nama mentah.
    for (final c in ContractAccess.visibleContracts(
      contractProv.contracts,
      userProf,
    )) {
      for (final k in c.kegiatans) {
        final kName = k['namaKegiatan']?.toString() ?? '';
        if (kName.isNotEmpty) availableKegiatans.add(kName);
      }
    }

    final inWebShell = WebShellScope.isInside(context);
    final hideAppBar = widget.isEmbedded || inWebShell;
    final isDesktopWebShell =
        inWebShell && ResponsiveBreakpoints.isDesktop(context);

    return Scaffold(
      backgroundColor: hideAppBar ? Colors.transparent : bgColor,
      appBar: hideAppBar
          ? null
          : AppBar(
              backgroundColor: cardColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textDark),
          onPressed: () => goBackWithShellHistory(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: borderColor),
        ),
        title: Column(
          children: [
            Text(
              userProf.tr('timeline_title'),
              style: TextStyle(
                color: textDark,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              userProf.tr('timeline_subtitle'),
              style: TextStyle(
                color: textLight,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: semantic.surfaceVariant,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.history, size: 14, color: textDark),
                const SizedBox(width: 4),
                Text(
                  '${filteredEvents.length}',
                  style: TextStyle(
                    color: textDark,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isDesktopWebShell)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: SakaCenteredContent(
                maxWidth: 1120,
                child: SakaSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 40,
                              child: TextField(
                                controller: _searchController,
                                style: TextStyle(color: textDark, fontSize: 13),
                                onChanged: (val) {
                                  setState(() {
                                    _searchQuery = val;
                                  });
                                },
                                decoration: InputDecoration(
                                  hintText: userProf.tr('timeline_search_hint'),
                                  hintStyle:
                                      TextStyle(color: textLight, fontSize: 13),
                                  prefixIcon: Icon(Icons.search,
                                      color: textLight, size: 18),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: Icon(Icons.clear,
                                              color: textLight, size: 18),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {
                                              _searchQuery = '';
                                            });
                                          },
                                        )
                                      : null,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                      vertical: 10, horizontal: 12),
                                  filled: true,
                                  fillColor: semantic.surfaceVariant,
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: borderColor),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                        color: colorScheme.primary, width: 1.5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (availableKegiatans.isNotEmpty) ...[
                            const SizedBox(width: 12),
                            Container(
                              width: 260,
                              height: 40,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: semantic.surfaceVariant,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: borderColor),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value:
                                      _selectedKegiatanName ?? 'Semua Kegiatan',
                                  isExpanded: true,
                                  dropdownColor: cardColor,
                                  icon: Icon(Icons.arrow_drop_down,
                                      color: textLight, size: 20),
                                  style: TextStyle(
                                      color: textDark,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                  items: [
                                    DropdownMenuItem<String>(
                                      value: 'Semua Kegiatan',
                                      child: Text(
                                        userProf.tr('timeline_filter_activity'),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    ...availableKegiatans.map(
                                      (keg) => DropdownMenuItem<String>(
                                        value: keg,
                                        child: Text(keg,
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == 'Semua Kegiatan' ||
                                          val == null) {
                                        _selectedKegiatanName = null;
                                      } else {
                                        _selectedKegiatanName = val;
                                      }
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 12),
                          Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: semantic.surfaceVariant,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: borderColor),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.history, size: 15, color: textDark),
                                const SizedBox(width: 6),
                                Text(
                                  '${filteredEvents.length} Aktivitas',
                                  style: TextStyle(
                                    color: textDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _categoryTabs.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final tab = _categoryTabs[idx];
                            final isSelected = _selectedCategory == tab['key'];
                            final label = userProf.tr(tab['labelKey']);
                            final icon = tab['icon'] as IconData;

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedCategory = tab['key'];
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? colorScheme.primary
                                      : semantic.surfaceVariant,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected
                                        ? colorScheme.primary
                                        : colorScheme.outline,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      icon,
                                      size: 14,
                                      color: isSelected
                                          ? colorScheme.onPrimary
                                          : semantic.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        color: isSelected
                                            ? colorScheme.onPrimary
                                            : colorScheme.onSurface,
                                        fontSize: 12,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            // ─── 1. SEARCH & FAST FILTERS ───
            Container(
              color: cardColor,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SakaCenteredContent(
                maxWidth: 1120,
                child: Column(
                children: [
                  // Search Input Field
                  TextField(
                    controller: _searchController,
                    style: TextStyle(color: textDark, fontSize: 13),
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: userProf.tr('timeline_search_hint'),
                      hintStyle: TextStyle(color: textLight, fontSize: 13),
                      prefixIcon: Icon(Icons.search, color: textLight, size: 18),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.clear, color: textLight, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                      filled: true,
                      fillColor: semantic.surfaceVariant,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
                      ),
                    ),
                  ),

                  // Selector Dropdown Kegiatan (jika tersedia > 1)
                  if (availableKegiatans.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: semantic.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: borderColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedKegiatanName ?? 'Semua Kegiatan',
                          isExpanded: true,
                          dropdownColor: cardColor,
                          icon: Icon(Icons.arrow_drop_down, color: textLight, size: 20),
                          style: TextStyle(color: textDark, fontSize: 12, fontWeight: FontWeight.w600),
                          items: [
                            DropdownMenuItem<String>(
                              value: 'Semua Kegiatan',
                              child: Text(
                                userProf.tr('timeline_filter_activity'),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...availableKegiatans.map(
                              (keg) => DropdownMenuItem<String>(
                                value: keg,
                                child: Text(keg, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (val) {
                            setState(() {
                              if (val == 'Semua Kegiatan' || val == null) {
                                _selectedKegiatanName = null;
                              } else {
                                _selectedKegiatanName = val;
                              }
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ),

            // ─── 2. HORIZONTAL CATEGORY FILTER CHIPS ───
            Container(
              color: cardColor,
              height: 48,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _categoryTabs.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final tab = _categoryTabs[idx];
                  final isSelected = _selectedCategory == tab['key'];
                  final label = userProf.tr(tab['labelKey']);
                  final icon = tab['icon'] as IconData;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedCategory = tab['key'];
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colorScheme.primary
                            : semantic.surfaceVariant,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.outline,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 14,
                            color: isSelected
                                ? colorScheme.onPrimary
                                : semantic.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyle(
                              color: isSelected
                                  ? colorScheme.onPrimary
                                  : colorScheme.onSurface,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Divider(height: 1, color: borderColor),
          ],

          // ─── 3. TIMELINE EVENT LIST ───
          Expanded(
            child: timelineProv.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredEvents.isEmpty
                    ? _buildEmptyState(context, userProf, isDark)
                    : _buildGroupedTimelineList(
                        context, filteredEvents, userProf, isDark, timelineProv),
          ),
        ],
      ),
    );
  }

  /// Tampilan jika tidak ada aktivitas yang sesuai
  Widget _buildEmptyState(
    BuildContext context,
    UserProfileProvider userProf,
    bool isDark,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: semantic.surfaceVariant,
                shape: BoxShape.circle,
                border: Border.all(color: colorScheme.outline),
              ),
              child: Icon(
                Icons.history_toggle_off,
                size: 52,
                color: semantic.textSecondary.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              userProf.tr('timeline_empty_title'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              userProf.tr('timeline_empty_desc'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: semantic.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (_searchQuery.isNotEmpty ||
                _selectedCategory != 'Semua' ||
                _selectedKegiatanName != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _searchQuery = '';
                    _searchController.clear();
                    _selectedCategory = 'Semua';
                    _selectedKegiatanName = null;
                  });
                },
                icon: Icon(
                  Icons.refresh,
                  size: ResponsiveBreakpoints.isDesktop(context) ? 17 : 16,
                  color: colorScheme.onPrimary,
                ),
                label: Text(
                  'Reset Filter',
                  style: TextStyle(
                    color: colorScheme.onPrimary,
                    fontSize: ResponsiveBreakpoints.isDesktop(context) ? 13.5 : 13,
                  ),
                ),
                style: ResponsiveBreakpoints.isDesktop(context)
                    ? WebButtonStyles.primary(
                        context,
                        size: WebButtonSize.card,
                      )
                    : ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Tampilan Timeline terkelompok berdasarkan Periode / Bulan
  Widget _buildGroupedTimelineList(
    BuildContext context,
    List<TimelineEventModel> events,
    UserProfileProvider userProf,
    bool isDark,
    TimelineProvider timelineProv,
  ) {
    // Kelompokkan berdasarkan Bulan & Tahun atau Hari Ini / Kemarin
    final Map<String, List<TimelineEventModel>> grouped = {};
    for (final event in events) {
      final key = _getGroupHeader(event.timestamp);
      grouped.putIfAbsent(key, () => []).add(event);
    }

    // Urutkan grup: HARI INI & KEMARIN selalu di atas, sisanya dari periode
    // terbaru ke terlama. Tanpa ini, grup HARI INI bisa tersisip di urutan
    // kemunculan pertama dan jatuh di bawah seluruh event bulan berjalan.
    const groupPriority = {'HARI INI': 0, 'KEMARIN': 1};
    final groupKeys = grouped.keys.toList()
      ..sort((a, b) {
        final pa = groupPriority[a];
        final pb = groupPriority[b];
        if (pa != null || pb != null) {
          return (pa ?? 2).compareTo(pb ?? 2);
        }
        return grouped[b]!.first.timestamp
            .compareTo(grouped[a]!.first.timestamp);
      });

    // Hanya halaman terbaru yang dibaca dari Firestore; sisanya dimuat saat
    // tombol ini ditekan (read hanya keluar bila benar-benar diminta).
    final bool showLoadMore = timelineProv.hasMoreEvents;

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + SakaFloatingNavScope.bottomInsetOf(context),
      ),
      itemCount: groupKeys.length + (showLoadMore ? 1 : 0),
      itemBuilder: (context, gIdx) {
        if (gIdx >= groupKeys.length) {
          final loading = timelineProv.isLoadingMoreEvents;
          return SakaCenteredContent(
            maxWidth: 1120,
            child: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            child: Center(
              child: OutlinedButton.icon(
                onPressed: loading ? null : () => timelineProv.loadMoreEvents(),
                style: ResponsiveBreakpoints.isDesktop(context)
                    ? WebButtonStyles.secondary(
                        context,
                        size: WebButtonSize.card,
                      )
                    : null,
                icon: loading
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.expand_more, size: 18),
                label: Text(loading ? 'Memuat...' : 'Muat lebih banyak'),
              ),
            ),
            ),
          );
        }
        final groupTitle = groupKeys[gIdx];
        final groupEvents = grouped[groupTitle]!;

        return SakaCenteredContent(
          maxWidth: 1120,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sticky-style Period Header Badge
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 12, top: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.semantic.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.colorScheme.outline),
                    ),
                    child: Text(
                      groupTitle,
                      style: TextStyle(
                        color: context.colorScheme.onSurface,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Divider(
                      color: context.colorScheme.outline.withValues(alpha: 0.7),
                      thickness: 1,
                    ),
                  ),
                ],
              ),
            ),

            // Timeline Items
            ...groupEvents.asMap().entries.map((entry) {
              final idx = entry.key;
              final ev = entry.value;
              final isLastInGroup = idx == groupEvents.length - 1;
              final isLastOverall = gIdx == groupKeys.length - 1 && isLastInGroup;

              return _buildTimelineNode(
                context: context,
                event: ev,
                isLast: isLastOverall,
                userProf: userProf,
                isDark: isDark,
              );
            }),
          ],
        ),
        );
      },
    );
  }

  String _getGroupHeader(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return 'HARI INI';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (dt.year == yesterday.year && dt.month == yesterday.month && dt.day == yesterday.day) {
      return 'KEMARIN';
    }
    try {
      return DateFormat('MMMM yyyy', 'id_ID').format(dt).toUpperCase();
    } catch (_) {
      return '${dt.month}/${dt.year}';
    }
  }

  /// Komponen Node Timeline Tunggal
  Widget _buildTimelineNode({
    required BuildContext context,
    required TimelineEventModel event,
    required bool isLast,
    required UserProfileProvider userProf,
    required bool isDark,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final borderColor = colorScheme.outline;
    final textDark = colorScheme.onSurface;
    final textLight = semantic.textSecondary;
    final actionColors = _actionColors(context, event.actionType);
    // Nama pelaku dari profil terbaru (berdasarkan UID), bukan nama yang
    // dibekukan saat event dibuat.
    final actorName = Provider.of<TimelineProvider>(context, listen: false)
        .actorDisplayName(event);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ─── Left Track (Line & Icon Circle) ───
          SizedBox(
            width: 40,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                // Connecting Vertical Line
                if (!isLast)
                  Positioned(
                    top: 24,
                    bottom: 0,
                    child: Container(
                      width: 2,
                      color: borderColor,
                    ),
                  ),

                // Icon Indicator Badge
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: actionColors.bg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: actionColors.fg,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      event.icon,
                      size: 16,
                      color: actionColors.fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // ─── Right Content Card ───
          Expanded(
            child: SakaSurfaceCard(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(16),
              enableHover: true,
              accentTopColor: actionColors.fg,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card Header: Action Badge & Time (Responsive Wrap to prevent overflow)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        // Action Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: actionColors.bg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            event.actionLabel.toUpperCase(),
                            style: TextStyle(
                              color: actionColors.fg,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),

                        // Entity Tag
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: semantic.surfaceVariant,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              event.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textLight,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),

                        // Timestamp (Formatted Date & Time)
                        Text(
                          '${event.formattedDate} • ${event.formattedTime}',
                          style: TextStyle(
                            color: textLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Title
                    Text(
                      event.title,
                      style: TextStyle(
                        color: textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Description
                    Text(
                      event.description,
                      style: TextStyle(
                        color: textDark.withValues(alpha: 0.85),
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),

                    // OPSI A: Detail Perubahan Button (jika ada changes)
                    if (event.changes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => _showChangesDetailModal(
                          context,
                          event,
                          userProf,
                          isDark,
                        ),
                        icon: Icon(
                          Icons.difference_outlined,
                          size: ResponsiveBreakpoints.isDesktop(context)
                              ? 16
                              : 15,
                        ),
                        label: Text(
                          userProf.tr('timeline_view_changes'),
                          style: TextStyle(
                            fontSize: ResponsiveBreakpoints.isDesktop(context)
                                ? 13
                                : 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ResponsiveBreakpoints.isDesktop(context)
                            ? WebButtonStyles.accentOutlined(
                                context,
                                size: WebButtonSize.toolbar,
                              )
                            : OutlinedButton.styleFrom(
                                foregroundColor: colorScheme.primary,
                                side: BorderSide(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                visualDensity: VisualDensity.compact,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    Divider(height: 1, color: borderColor.withValues(alpha: 0.6)),
                    const SizedBox(height: 8),

                    // Context Footer (Actor & Activity)
                    Row(
                      children: [
                        Icon(Icons.person_outline, size: 13, color: textLight),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.actorRole.isNotEmpty
                                ? '$actorName (${event.actorRole})'
                                : actorName,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: TextStyle(
                              color: textLight,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (event.kegiatanName != null && event.kegiatanName!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.alt_route, size: 13, color: textLight),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              event.kegiatanName!,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              style: TextStyle(
                                color: textLight,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dialog Rincian Perubahan Sebelum vs Sesudah (Opsi A)
  void _showChangesDetailModal(
    BuildContext context,
    TimelineEventModel event,
    UserProfileProvider userProf,
    bool isDark,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final modalScheme = ctx.colorScheme;
        final modalSemantic = ctx.semantic;
        final modalBg = modalScheme.surface;
        final modalTextDark = modalScheme.onSurface;
        final modalTextLight = modalSemantic.textSecondary;
        final modalBorder = modalScheme.outline;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          decoration: BoxDecoration(
            color: modalBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: modalBorder, width: 1),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: modalBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Title Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: modalSemantic.warningContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.difference_outlined,
                      color: modalSemantic.warning,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userProf.tr('timeline_dialog_changes_title'),
                          style: TextStyle(
                            color: modalTextDark,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          event.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: modalTextLight,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: modalTextLight),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(height: 1, color: modalBorder),
              const SizedBox(height: 12),

              // List of Changes (Sebelum vs Sesudah)
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: event.changes.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, cIdx) {
                    final item = event.changes[cIdx];
                    final param = item['parameter'] ?? '-';
                    final oldVal = item['oldValue'] ?? '-';
                    final newVal = item['newValue'] ?? '-';

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: modalSemantic.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: modalBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Parameter Name
                          Text(
                            param,
                            style: TextStyle(
                              color: modalTextDark,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Before & After Side-by-Side
                          Row(
                            children: [
                              // Nilai Lama (Sebelum)
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: modalSemantic.dangerContainer,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: modalSemantic.danger.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        userProf.tr('timeline_old_val'),
                                        style: TextStyle(
                                          color: modalSemantic.danger,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        oldVal,
                                        style: TextStyle(
                                          color: modalSemantic.danger,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                child: Icon(
                                  Icons.arrow_forward,
                                  size: 16,
                                  color: modalTextLight,
                                ),
                              ),

                              // Nilai Baru (Sesudah)
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: modalSemantic.successContainer,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: modalSemantic.success.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        userProf.tr('timeline_new_val'),
                                        style: TextStyle(
                                          color: modalSemantic.success,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        newVal,
                                        style: TextStyle(
                                          color: modalSemantic.success,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ResponsiveBreakpoints.isDesktop(ctx)
                      ? WebButtonStyles.primary(
                          ctx,
                          size: WebButtonSize.card,
                        )
                      : ElevatedButton.styleFrom(
                          backgroundColor: modalScheme.primary,
                          foregroundColor: modalScheme.onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                  child: Text(
                    userProf.tr('btn_close'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
