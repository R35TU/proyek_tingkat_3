import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/router/app_router.dart';
import 'package:tata_saka_app/utils/role_access.dart';

/// Penjaga hak akses di tingkat halaman.
///
/// Dipakai sebagai pembungkus isi rute. Bila peran pengguna tidak berhak
/// membuka URL aktif, isi halaman tidak pernah dibuat. Ini lapisan kedua
/// setelah pengalihan di router, sehingga akses tetap ditolak walau halaman
/// dibuka lewat deep link, refresh, atau navigasi internal.
class RoleGuard extends StatelessWidget {
  final Widget child;

  const RoleGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // Tanpa provider (mis. widget test lama): jangan kunci halaman.
    final userProf = UserProfileProvider.maybeOf(context);
    if (userProf == null || !userProf.isInitialized || !userProf.isAuthenticated) {
      return child;
    }

    final location = _currentLocation(context);
    if (location == null) return child;
    if (RoleAccess.canAccess(userProf.role, location)) return child;

    return AccessDeniedBody(
      role: userProf.role,
      location: location,
    );
  }

  static String? _currentLocation(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.toString();
    } catch (_) {
      return null;
    }
  }
}

/// Tampilan penolakan akses yang seragam untuk halaman terlindungi.
class AccessDeniedBody extends StatelessWidget {
  final String role;
  final String location;

  const AccessDeniedBody({
    super.key,
    required this.role,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline,
              color: semantic.textSecondary,
              size: 56,
            ),
            const SizedBox(height: 16),
            Text(
              'Akses Dibatasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              RoleAccess.denyMessage(role, location),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: semantic.textSecondary),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  goTopLevelRoute(context, RoleAccess.homeFor(role));
                } else if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Kembali ke Dashboard'),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
