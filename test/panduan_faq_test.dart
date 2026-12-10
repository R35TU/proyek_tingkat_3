import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/screens/panduan_faq_screen.dart';

void main() {
  testWidgets('panduan faq umum menampilkan 4 tab peran dan FAQ bisa dibuka', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: PanduanFaqScreen()));
    await tester.pumpAndSettle();

    // Judul halaman & 4 tab peran tersedia (termasuk Dinas).
    expect(find.text('Panduan & FAQ'), findsOneWidget);
    expect(find.text('Konsultan'), findsOneWidget);
    expect(find.text('Kontraktor'), findsOneWidget);
    expect(find.text('Dinas'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Tab Konsultan (default): kartu intro + section pertama muncul.
    expect(find.text('Panduan Konsultan'), findsOneWidget);
    expect(find.text('Akses Awal & Unduh Aplikasi'), findsOneWidget);
    expect(find.text('LANGKAH PENGGUNAAN'), findsOneWidget);

    // Scroll ke bawah sampai bagian FAQ terlihat (target Scrollable vertikal).
    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('PERTANYAAN YANG SERING DIAJUKAN (FAQ)'),
      400,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();
    expect(
      find.text('PERTANYAAN YANG SERING DIAJUKAN (FAQ)'),
      findsWidgets,
    );

    // FAQ: jawaban muncul setelah tile pertama di-tap.
    await tester.scrollUntilVisible(
      find.byType(ExpansionTile).first,
      200,
      scrollable: verticalScrollable,
    );
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Buat Laporan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan faq tab Kontraktor, Dinas & Admin bisa dibuka', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: PanduanFaqScreen()));
    await tester.pumpAndSettle();

    // Pindah ke tab Kontraktor.
    await tester.tap(find.text('Kontraktor'));
    await tester.pumpAndSettle();
    expect(find.text('Panduan Kontraktor'), findsOneWidget);
    expect(find.text('Akses Awal & Login ke Sistem'), findsOneWidget);
    expect(find.text('Mengenal Halaman Dashboard Kontraktor'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Melihat Daftar & Detail Kegiatan (View Only)'),
      300,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    expect(
      find.text('Melihat Daftar & Detail Kegiatan (View Only)'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    // Pindah ke tab Dinas.
    await tester.tap(find.text('Dinas'));
    await tester.pumpAndSettle();
    expect(find.text('Panduan Dinas'), findsOneWidget);
    expect(find.text('Mengenal Halaman Dashboard & Navigasi Dinas'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Pindah ke tab Admin.
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Panduan Admin'), findsOneWidget);
    expect(find.text('Login Sebagai Admin'), findsOneWidget);
    expect(find.text('Mengenal Halaman Dashboard Admin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan faq 4 tab rapi di layar mobile sempit tanpa overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: PanduanFaqScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Konsultan'), findsOneWidget);
    expect(find.text('Kontraktor'), findsOneWidget);
    expect(find.text('Dinas'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan faq role konsultan: tanpa tab, konten konsultan saja', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: PanduanFaqScreen(role: 'konsultan')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Panduan Konsultan'), findsOneWidget);
    expect(find.text('Akses Awal & Unduh Aplikasi'), findsOneWidget);
    expect(find.text('Panduan Kontraktor'), findsNothing);
    expect(find.text('Panduan Dinas'), findsNothing);
    expect(find.text('Panduan Admin'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan faq role kontraktor: konten kontraktor (view only) saja', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: PanduanFaqScreen(role: 'kontraktor')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Panduan Kontraktor'), findsOneWidget);
    expect(
      find.text('Mengenal Halaman Dashboard Kontraktor'),
      findsOneWidget,
    );
    expect(
      find.text('Membuat Laporan Harian (Buku Harian Standar)'),
      findsNothing,
    );
    expect(find.text('Panduan Konsultan'), findsNothing);

    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('PERTANYAAN YANG SERING DIAJUKAN (FAQ)'),
      400,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();

    // FAQ Kontraktor sesuai RoleAccess: tanpa instruksi buka halaman Addendum/RKK.
    expect(
      find.text(
        'Mengapa saya tidak dapat mengakses menu Kontrak, Pelaporan, RKK, atau Addendum?',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Lihat Addendum & Tambah Kurang'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan faq role dinas: tanpa tab, konten dinas saja', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: PanduanFaqScreen(role: 'dinas')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Panduan Dinas'), findsOneWidget);
    expect(
      find.text('Mengenal Halaman Dashboard & Navigasi Dinas'),
      findsOneWidget,
    );
    expect(find.text('Panduan Konsultan'), findsNothing);
    expect(find.text('Panduan Admin'), findsNothing);

    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('PERTANYAAN YANG SERING DIAJUKAN (FAQ)'),
      400,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Mengapa tidak ada tombol Buat Laporan, Edit, Tanda Tangan, atau akses halaman RKK & Addendum?',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Lihat Addendum & Tambah Kurang'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan faq role admin: konten & FAQ khusus admin saja', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: PanduanFaqScreen(role: 'admin')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    expect(find.text('Panduan Admin'), findsOneWidget);
    expect(find.text('Login Sebagai Admin'), findsOneWidget);
    expect(
      find.text('Menambah, Mengedit, & Menghapus Akun Pengguna'),
      findsOneWidget,
    );
    expect(find.text('Panduan Konsultan'), findsNothing);

    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('PERTANYAAN YANG SERING DIAJUKAN (FAQ)'),
      400,
      scrollable: verticalScrollable,
    );
    await tester.pumpAndSettle();

    // Admin tidak mewarisi FAQ Akun & Pengaturan milik role proyek.
    expect(
      find.text('Bagaimana cara mengubah kata sandi (password) akun?'),
      findsNothing,
    );
    expect(
      find.text(
        'Mengapa Admin tidak memiliki menu Dashboard proyek, Kontrak, atau Pengaturan Akun?',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('panduan faq tampil bersih di Dark Mode dan Light Mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: PanduanFaqScreen(key: ValueKey(theme.brightness)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Akses Penuh'), findsOneWidget);

      await tester.tap(find.text('Kontraktor'));
      await tester.pumpAndSettle();
      expect(find.text('Mode Lihat'), findsOneWidget);

      await tester.tap(find.text('Dinas'));
      await tester.pumpAndSettle();
      expect(find.text('Pemantau & PDF'), findsOneWidget);

      await tester.tap(find.text('Admin'));
      await tester.pumpAndSettle();
      expect(find.text('Manajemen Akun'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
