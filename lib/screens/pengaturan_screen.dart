import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';

class PengaturanScreen extends StatefulWidget {
  final bool isEmbedded;
  const PengaturanScreen({super.key, this.isEmbedded = false});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  void _showThemePickerSheet(BuildContext context) {
    final outerColorScheme = context.colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: outerColorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: outerColorScheme.outline),
      ),
      builder: (ctx) {
        return Consumer<UserProfileProvider>(
          builder: (context, userProf, _) {
            final colorScheme = context.colorScheme;
            final semantic = context.semantic;
            final currentTheme = userProf.themeMode;
            final themes = ['Terang', 'Gelap', 'Mengikuti Sistem'];

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text(
                        userProf.tr('settings_theme_dialog'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...themes.map((t) {
                      final isSelected = t == currentTheme;
                      IconData tIcon;
                      String displayTheme;
                      if (t == 'Terang') {
                        tIcon = Icons.wb_sunny_outlined;
                        displayTheme = userProf.tr('settings_theme_light');
                      } else if (t == 'Gelap') {
                        tIcon = Icons.nightlight_round_outlined;
                        displayTheme = userProf.tr('settings_theme_dark');
                      } else {
                        tIcon = Icons.settings_suggest_outlined;
                        displayTheme = userProf.tr('settings_theme_system');
                      }

                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? semantic.accentContainer
                                : semantic.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            tIcon,
                            color: isSelected
                                ? semantic.accent
                                : semantic.textSecondary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          displayTheme,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected
                                ? semantic.accent
                                : colorScheme.onSurface,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle,
                                color: semantic.accent,
                                size: 22,
                              )
                            : null,
                        onTap: () {
                          userProf.updateTheme(t);
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showLanguagePickerSheet(BuildContext context) {
    final outerColorScheme = context.colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: outerColorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: outerColorScheme.outline),
      ),
      builder: (ctx) {
        return Consumer<UserProfileProvider>(
          builder: (context, userProf, _) {
            final colorScheme = context.colorScheme;
            final semantic = context.semantic;
            final currentLang = userProf.language;
            final languages = ['Indonesia', 'English'];

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Text(
                        userProf.tr('settings_language_dialog'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...languages.map((l) {
                      final isSelected = l == currentLang;
                      return ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? semantic.accentContainer
                                : semantic.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.language,
                            color: isSelected
                                ? semantic.accent
                                : semantic.textSecondary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          l == 'Indonesia' ? 'Bahasa Indonesia' : 'English (US)',
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected
                                ? semantic.accent
                                : colorScheme.onSurface,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle,
                                color: semantic.accent,
                                size: 22,
                              )
                            : null,
                        onTap: () {
                          userProf.updateLanguage(l);
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showUnavailableSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Fitur ini belum tersedia.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Widget _buildQuickThemeToggleBar(
    BuildContext context,
    UserProfileProvider userProf,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final options = [
      (
        mode: 'Mengikuti Sistem',
        icon: Icons.settings_suggest_outlined,
        tooltip: userProf.tr('settings_theme_system'),
      ),
      (
        mode: 'Terang',
        icon: Icons.wb_sunny_outlined,
        tooltip: userProf.tr('settings_theme_light'),
      ),
      (
        mode: 'Gelap',
        icon: Icons.nightlight_round_outlined,
        tooltip: userProf.tr('settings_theme_dark'),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: semantic.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorScheme.outline),
        ),
        child: Row(
          children: options.map((opt) {
            final isSelected = userProf.themeMode == opt.mode;
            return Expanded(
              child: Tooltip(
                message: opt.tooltip,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => userProf.updateTheme(opt.mode),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colorScheme.surface
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: isSelected
                            ? Border.all(color: semantic.accent)
                            : null,
                      ),
                      child: Center(
                        child: Icon(
                          opt.icon,
                          size: 18,
                          color: isSelected
                              ? semantic.accent
                              : semantic.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final cardBg = colorScheme.surface;
    final borderColor = colorScheme.outline;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: widget.isEmbedded
          ? null
          : AppBar(
              backgroundColor: cardBg,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
                onPressed: () => goBackOrParent(context, '/akun'),
              ),
              title: Consumer<UserProfileProvider>(
                builder: (context, userProf, child) => Text(
                  userProf.tr('settings_title'),
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              centerTitle: true,
            ),
      body: Consumer<UserProfileProvider>(
        builder: (context, userProf, child) {
          String displayTheme = userProf.themeMode;
          IconData themeIcon = Icons.wb_sunny_outlined;
          if (userProf.themeMode == 'Terang') {
            displayTheme = userProf.tr('settings_theme_light');
            themeIcon = Icons.wb_sunny_outlined;
          } else if (userProf.themeMode == 'Gelap') {
            displayTheme = userProf.tr('settings_theme_dark');
            themeIcon = Icons.nightlight_round_outlined;
          } else {
            displayTheme = userProf.tr('settings_theme_system');
            themeIcon = Icons.settings_suggest_outlined;
          }

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            children: [
              // ─── 1. PREFERENSI APLIKASI ───
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  userProf.tr('settings_preferences'),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  children: [
                    _buildNavRow(
                      context: context,
                      icon: themeIcon,
                      iconBg: semantic.accentContainer,
                      iconColor: semantic.accent,
                      hasIconBox: true,
                      title: userProf.tr('settings_theme'),
                      subtitle: userProf.tr('settings_theme_sub'),
                      trailingText: displayTheme,
                      onTap: () => _showThemePickerSheet(context),
                    ),
                    _buildQuickThemeToggleBar(context, userProf),
                    Divider(height: 1, color: borderColor),
                    _buildNavRow(
                      context: context,
                      icon: Icons.language,
                      iconBg: semantic.accentContainer,
                      iconColor: semantic.accent,
                      hasIconBox: true,
                      title: userProf.tr('settings_language'),
                      subtitle: userProf.tr('settings_language_sub'),
                      trailingText: userProf.language,
                      onTap: () => _showLanguagePickerSheet(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ─── 2. NOTIFIKASI ───
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  userProf.tr('settings_notifications'),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  children: [
                    _buildSwitchRow(
                      context: context,
                      icon: Icons.notifications_none_outlined,
                      title: userProf.tr('settings_notif_push'),
                      subtitle: 'Belum tersedia',
                      value: false,
                      isDisabled: true,
                      onTapDisabled: () => _showUnavailableSnackBar(context),
                    ),
                    Divider(
                      height: 1,
                      color: borderColor.withValues(alpha: 0.6),
                    ),
                    _buildSwitchRow(
                      context: context,
                      icon: Icons.mail_outline,
                      title: userProf.tr('settings_notif_email'),
                      subtitle: 'Belum tersedia',
                      value: false,
                      isDisabled: true,
                      onTapDisabled: () => _showUnavailableSnackBar(context),
                    ),
                    Divider(
                      height: 1,
                      color: borderColor.withValues(alpha: 0.6),
                    ),
                    _buildSwitchRow(
                      context: context,
                      icon: Icons.folder_open_outlined,
                      title: userProf.tr('settings_notif_project'),
                      subtitle: 'Belum tersedia',
                      value: false,
                      isDisabled: true,
                      onTapDisabled: () => _showUnavailableSnackBar(context),
                    ),
                    Divider(
                      height: 1,
                      color: borderColor.withValues(alpha: 0.6),
                    ),
                    _buildSwitchRow(
                      context: context,
                      icon: Icons.description_outlined,
                      title: userProf.tr('settings_notif_report'),
                      subtitle: 'Belum tersedia',
                      value: false,
                      isDisabled: true,
                      onTapDisabled: () => _showUnavailableSnackBar(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ─── 3. LAINNYA ───
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  userProf.tr('settings_others'),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  children: [
                    _buildNavRow(
                      context: context,
                      icon: Icons.calendar_today_outlined,
                      title: userProf.tr('settings_reminder'),
                      subtitle: 'Belum tersedia',
                      isDisabled: true,
                      onTap: () => _showUnavailableSnackBar(context),
                    ),
                    Divider(
                      height: 1,
                      color: borderColor.withValues(alpha: 0.6),
                    ),
                    _buildNavRow(
                      context: context,
                      icon: Icons.cloud_upload_outlined,
                      title: userProf.tr('settings_backup'),
                      subtitle: 'Belum tersedia',
                      isDisabled: true,
                      onTap: () => _showUnavailableSnackBar(context),
                    ),
                    Divider(
                      height: 1,
                      color: borderColor.withValues(alpha: 0.6),
                    ),
                    _buildNavRow(
                      context: context,
                      icon: Icons.delete_outline,
                      title: userProf.tr('settings_clear_cache'),
                      subtitle: 'Belum tersedia',
                      isDisabled: true,
                      onTap: () => _showUnavailableSnackBar(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 56),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNavRow({
    required BuildContext context,
    required IconData icon,
    Color? iconBg,
    Color? iconColor,
    bool hasIconBox = false,
    required String title,
    required String subtitle,
    String? trailingText,
    bool isDisabled = false,
    required VoidCallback onTap,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final effectiveIconColor = isDisabled
        ? semantic.textSecondary.withValues(alpha: 0.45)
        : (iconColor ?? semantic.textSecondary);
    final effectiveTitleColor = isDisabled
        ? colorScheme.onSurface.withValues(alpha: 0.45)
        : colorScheme.onSurface;
    final effectiveSubtitleColor = isDisabled
        ? semantic.textSecondary.withValues(alpha: 0.75)
        : semantic.textSecondary;
    final effectiveChevronColor = isDisabled
        ? semantic.textSecondary.withValues(alpha: 0.35)
        : semantic.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      splashColor: isDisabled ? Colors.transparent : null,
      highlightColor:
          isDisabled ? semantic.surfaceVariant.withValues(alpha: 0.45) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            if (hasIconBox)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBg ?? semantic.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  color: effectiveIconColor,
                  size: 20,
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  icon,
                  color: effectiveIconColor,
                  size: 22,
                ),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: effectiveTitleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: effectiveSubtitleColor,
                    ),
                  ),
                ],
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: semantic.textSecondary,
                ),
              ),
              const SizedBox(width: 4),
            ],
            Icon(Icons.chevron_right, color: effectiveChevronColor, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchRow({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    bool isDisabled = false,
    ValueChanged<bool>? onChanged,
    VoidCallback? onTapDisabled,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(
              icon,
              color: isDisabled
                  ? semantic.textSecondary.withValues(alpha: 0.45)
                  : semantic.textSecondary,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDisabled
                        ? colorScheme.onSurface.withValues(alpha: 0.45)
                        : colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDisabled
                        ? semantic.textSecondary.withValues(alpha: 0.75)
                        : semantic.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IgnorePointer(
            ignoring: isDisabled,
            child: Switch(
              value: isDisabled ? false : value,
              activeThumbColor: colorScheme.onPrimary,
              activeTrackColor: colorScheme.primary,
              inactiveThumbColor: isDisabled
                  ? semantic.textSecondary.withValues(alpha: 0.50)
                  : (context.isDarkMode
                        ? colorScheme.onSurface
                        : colorScheme.surface),
              inactiveTrackColor: isDisabled
                  ? semantic.surfaceVariant.withValues(alpha: 0.75)
                  : semantic.surfaceVariant,
              trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                if (isDisabled) {
                  return colorScheme.outline.withValues(alpha: 0.65);
                }
                if (states.contains(WidgetState.selected)) {
                  return colorScheme.primary;
                }
                return colorScheme.outline;
              }),
              onChanged: isDisabled ? null : onChanged,
            ),
          ),
        ],
      ),
    );

    if (!isDisabled) {
      return rowContent;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTapDisabled,
        borderRadius: BorderRadius.circular(16),
        splashColor: Colors.transparent,
        highlightColor: semantic.surfaceVariant.withValues(alpha: 0.45),
        child: rowContent,
      ),
    );
  }
}
