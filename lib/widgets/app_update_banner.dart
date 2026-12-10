import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:tata_saka_app/services/app_update_checker.dart';
import 'package:tata_saka_app/utils/web_navigation.dart';

/// Pemberitahuan versi baru untuk Flutter Web.
///
/// Perilaku:
/// - Memeriksa `version.json` beberapa detik setelah aplikasi dibuka, lalu
///   secara berkala.
/// - Bila ada build lebih baru, tampilkan bilah di atas layar dengan tombol
///   "Muat ulang" dan "Nanti".
/// - TIDAK pernah memuat ulang sendiri, sehingga isi form yang belum disimpan
///   tidak hilang. Pengguna memutuskan kapan memuat ulang.
/// - Tidak menyentuh Local Storage, IndexedDB, atau sesi Firebase Auth.
class AppUpdateBanner extends StatefulWidget {
  const AppUpdateBanner({
    super.key,
    required this.child,
    this.checker,
    this.initialDelay = const Duration(seconds: 5),
    this.interval = const Duration(minutes: 10),
  });

  final Widget child;
  final AppUpdateChecker? checker;
  final Duration initialDelay;
  final Duration interval;

  @override
  State<AppUpdateBanner> createState() => _AppUpdateBannerState();
}

class _AppUpdateBannerState extends State<AppUpdateBanner> {
  late final AppUpdateChecker _checker;
  Timer? _initialTimer;
  Timer? _periodicTimer;
  bool _visible = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _checker = widget.checker ?? AppUpdateChecker();
    if (!_checker.isEnabled) return;
    // Pemeriksa bawaan hanya dipakai di Web. Pemeriksa yang disuntikkan
    // (dipakai tes) tetap berjalan di platform mana pun.
    if (widget.checker == null && !kIsWeb) return;
    _initialTimer = Timer(widget.initialDelay, _check);
    _periodicTimer = Timer.periodic(widget.interval, (_) => _check());
  }

  Future<void> _check() async {
    if (!mounted || _dismissed) return;
    final result = await _checker.check();
    if (!mounted || _dismissed) return;
    if (result.updateAvailable && !_visible) {
      setState(() => _visible = true);
    }
  }

  void _dismiss() {
    setState(() {
      _visible = false;
      _dismissed = true;
    });
  }

  Future<void> _reload() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Muat ulang aplikasi?'),
        content: const Text(
          'Aplikasi akan memuat versi terbaru. Isian form yang belum '
          'disimpan akan hilang. Simpan pekerjaan Anda dulu bila perlu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Muat ulang'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      reloadWebPage();
    }
  }

  @override
  void dispose() {
    _initialTimer?.cancel();
    _periodicTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return widget.child;
    final theme = Theme.of(context);
    return Column(
      children: [
        Material(
          color: theme.colorScheme.primaryContainer,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 520;
                  final message = Row(
                    children: [
                      Icon(
                        Icons.system_update_alt,
                        size: 20,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Versi baru aplikasi tersedia.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  );
                  final actions = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: _dismiss,
                        child: const Text('Nanti'),
                      ),
                      const SizedBox(width: 4),
                      FilledButton(
                        onPressed: _reload,
                        child: const Text('Muat ulang'),
                      ),
                    ],
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        message,
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [actions],
                          ),
                        ),
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: message),
                      const SizedBox(width: 8),
                      actions,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}
