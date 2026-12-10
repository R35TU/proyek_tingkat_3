/// Matriks hak akses halaman per peran pengguna.
///
/// Sumber aturan (bukan asumsi baru):
/// - Sidebar web & drawer mobile: `WebDashboardLayout.sidebarSectionsFor`
///   (Kontraktor tanpa menu Kontrak dan tanpa kelompok PELAPORAN;
///   Dinas tanpa menu "Buat Laporan").
/// - Navigasi bawah mobile: `AppShellLayout` (Kontraktor: Dashboard,
///   Kegiatan Saya, Timeline, Akun).
/// - Penjaga halaman yang sudah ada: layar buat laporan harian & mingguan
///   menampilkan "Akses Dibatasi" untuk Dinas; RKK/Addendum dibuka
///   read-only untuk bukan Konsultan.
/// - `CONTRAKTOR`: folder laporan disembunyikan di detail kegiatan
///   ("laporan harian & mingguan ditutup total").
///
/// Peran Konsultan, Admin, dan peran lain (mis. Eksternal) tidak dibatasi
/// di sini, supaya hak akses yang sudah berjalan tidak berubah.
class RoleAccess {
  RoleAccess._();

  /// Path halaman awal untuk sebuah peran bila akses ditolak.
  static String homeFor(String role) {
    return '/dashboard';
  }

  /// Mengembalikan true bila [role] boleh membuka [location] (URL atau path).
  static bool canAccess(String role, String location) {
    final path = _pathOf(location);
    if (path.isEmpty) return true;

    final normalizedRole = role.trim().toLowerCase();
    switch (normalizedRole) {
      case 'kontraktor':
        return _canAccessKontraktor(path);
      case 'dinas':
        return _canAccessDinas(path);
      default:
        // Konsultan, Admin, Eksternal: tidak diubah.
        return true;
    }
  }

  /// Alasan penolakan singkat untuk ditampilkan di halaman.
  static String denyMessage(String role, String location) {
    final path = _pathOf(location);
    final normalizedRole = role.trim().toLowerCase();

    if (normalizedRole == 'kontraktor') {
      return 'Halaman ini tidak termasuk menu untuk akun Kontraktor. '
          'Gunakan menu Kegiatan Saya untuk melihat pekerjaan yang ditugaskan.';
    }
    if (normalizedRole == 'dinas') {
      if (path.startsWith('/laporan/harian') ||
          path.startsWith('/laporan/mingguan')) {
        return 'Role Dinas bersifat pemantau. Pembuatan dan pengeditan '
            'laporan hanya dapat dilakukan oleh Konsultan.';
      }
      if (path.startsWith('/kontrak')) {
        return 'Role Dinas hanya dapat melihat data kontrak. '
            'Penambahan, pengubahan, dan pengaturan RKK/Addendum '
            'dilakukan oleh Konsultan.';
      }
      return 'Halaman ini tidak dapat diakses oleh role Dinas.';
    }
    return 'Halaman ini tidak dapat diakses oleh akun Anda.';
  }

  // ─── Kontraktor ──────────────────────────────────────────────────────
  // Boleh: dashboard, kegiatan miliknya, timeline, akun, panduan.
  // Ditolak: seluruh kontrak (kecuali daftar kegiatan sendiri) dan seluruh
  // halaman pelaporan.
  static bool _canAccessKontraktor(String path) {
    if (path == '/kontrak' || path.startsWith('/kontrak/')) return false;
    if (path == '/laporan' || path.startsWith('/laporan/')) return false;

    // Halaman tingkat lanjut di bawah kegiatan yang bukan menu Kontraktor.
    if (path.startsWith('/kegiatan/')) {
      final segments = _segments(path);
      if (segments.contains('rkk') ||
          segments.contains('addendum') ||
          segments.contains('laporan')) {
        return false;
      }
    }
    return true;
  }

  // ─── Dinas ───────────────────────────────────────────────────────────
  // Boleh: dashboard, daftar & detail kontrak/kegiatan (lihat saja),
  // laporan (lihat saja), timeline, akun, panduan.
  // Ditolak: semua halaman pembuatan/pengubahan data.
  static bool _canAccessDinas(String path) {
    if (path == '/kontrak/tambah') return false;
    if (path == '/laporan/harian') return false;

    final segments = _segments(path);
    // /kontrak/{id}/edit
    if (segments.length >= 3 &&
        segments[0] == 'kontrak' &&
        segments[2] == 'edit') {
      return false;
    }
    // /kontrak/{id}/kegiatan/{idx}/rkk  atau .../addendum
    if (segments.length >= 5 &&
        segments[0] == 'kontrak' &&
        segments[2] == 'kegiatan' &&
        (segments[4] == 'rkk' || segments[4] == 'addendum')) {
      return false;
    }
    // /kegiatan/{id}/{idx}/rkk  atau .../addendum
    if (segments.length >= 4 &&
        segments[0] == 'kegiatan' &&
        (segments[3] == 'rkk' || segments[3] == 'addendum')) {
      return false;
    }
    return true;
  }

  static String _pathOf(String location) {
    final raw = location.trim();
    if (raw.isEmpty) return '';
    final uri = Uri.tryParse(raw);
    final path = uri?.path ?? raw;
    if (path == '/') return path;
    return path.endsWith('/') && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;
  }

  static List<String> _segments(String path) =>
      path.split('/').where((s) => s.isNotEmpty).toList();
}
