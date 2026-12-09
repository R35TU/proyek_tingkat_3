import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/router/app_router.dart';

/// Langkah panduan: langkah bernomor, sub-bullet, atau sub-heading (A./B./C.).
class _GuideStep {
  final String text;
  final bool isHeading;
  final bool isSub;
  const _GuideStep(this.text, {this.isHeading = false, this.isSub = false});
}

/// Satu bab panduan: judul + daftar langkah.
class _GuideSection {
  final String title;
  final List<_GuideStep> steps;
  const _GuideSection(this.title, this.steps);
}

/// Item FAQ (pertanyaan + jawaban) untuk ExpansionTile.
class _FaqItem {
  final String question;
  final String answer;
  const _FaqItem(this.question, this.answer);
}

/// Konfigurasi konten panduan untuk satu peran (intro + langkah + FAQ).
class _RoleContent {
  final String key;
  final String tabLabel;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<_GuideSection> sections;
  final List<_FaqItem> faqs;
  const _RoleContent(
    this.key,
    this.tabLabel,
    this.icon,
    this.title,
    this.subtitle,
    this.sections,
    this.faqs,
  );
}

/// Halaman Panduan & FAQ — konten disusun dari Manual Book SAKA-REP terbaru
/// untuk seluruh peran pengguna: Konsultan, Kontraktor, Dinas, dan Admin.
///
/// Jika [role] diisi dengan `'konsultan'`, `'kontraktor'`, `'dinas'`, atau
/// `'admin'` (dibuka dari sidebar/header sesuai peran yang login), halaman
/// hanya menampilkan panduan peran tersebut tanpa tab. Jika `null` atau peran
/// tak dikenal (mis. dari Landing Page `/panduan-umum`), halaman menampilkan
/// 4 tab peran.
class PanduanFaqScreen extends StatelessWidget {
  const PanduanFaqScreen({super.key, this.role});

  /// 'konsultan' | 'kontraktor' | 'dinas' | 'admin'; null/lainnya → 4 tab.
  final String? role;

  bool get _isSingleRole {
    final r = role?.toLowerCase();
    return r == 'konsultan' ||
        r == 'kontraktor' ||
        r == 'dinas' ||
        r == 'admin';
  }

  _RoleContent? get _singleRoleContent {
    if (!_isSingleRole) return null;
    final r = role!.toLowerCase();
    return _roleContents.firstWhere((c) => c.key == r);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DATA PANDUAN — KONSULTAN (BAB I & BAB III)
  // ─────────────────────────────────────────────────────────────────────────
  static const List<_GuideSection> _konsultanGuide = [
    _GuideSection('Akses Awal & Unduh Aplikasi', [
      _GuideStep(
        'Buka aplikasi web SAKA-REP melalui browser (lapakdir.com) atau buka '
        'aplikasi Android SAKA-REP.',
      ),
      _GuideStep(
        'Setelah tampilan awal (Splash Screen) selesai dimuat, Anda akan '
        'diarahkan ke halaman utama (Landing Page) yang menyediakan tiga '
        'tombol aksi: Mulai → / Login Portal →, Panduan & FAQ, dan '
        'Download Aplikasi.',
      ),
      _GuideStep(
        '(Opsional) Mengunduh Aplikasi Android: klik Download Aplikasi untuk '
        'mengunduh berkas instalasi SAKA-REP.apk. Jika perangkat Android '
        'meminta izin pemasangan dari sumber luar, izinkan instalasi pada '
        'pengaturan perangkat lalu selesaikan pemasangan.',
      ),
      _GuideStep(
        'Klik tombol Mulai → atau Login Portal → di pojok kanan atas untuk '
        'menuju halaman login terpadu.',
      ),
    ]),
    _GuideSection('Login ke Sistem', [
      _GuideStep(
        'Pada halaman Selamat Datang (Login), masukkan Username atau Email '
        'akun Konsultan Anda yang telah didaftarkan oleh Admin.',
      ),
      _GuideStep(
        'Masukkan Password akun Anda (gunakan ikon mata di sisi kanan kolom '
        'untuk menampilkan atau menyembunyikan kata sandi).',
      ),
      _GuideStep(
        '(Opsional) Centang kotak Ingat saya agar sesi tetap tersimpan.',
      ),
      _GuideStep(
        'Klik tombol Masuk ke Sistem. Sistem memverifikasi kredensial dan '
        'mengenali peran Konsultan secara otomatis lalu mengarahkan Anda ke '
        'halaman Dashboard.',
      ),
    ]),
    _GuideSection('Mengenal Halaman Dashboard', [
      _GuideStep(
        'Kartu Sambutan: menampilkan nama lengkap akun dan keterangan peran '
        'Konsultan Pengawas & Perencana.',
      ),
      _GuideStep(
        'Ringkasan Kontrak: menampilkan kartu statistik Total Kontrak, '
        'Kontrak Aktif, dan Kontrak Selesai.',
      ),
      _GuideStep(
        'Carousel Progres Kontrak: menampilkan kartu proyek/kontrak beserta '
        'jenis kegiatan, persentase progres fisik, dan jumlah kegiatan.',
      ),
      _GuideStep(
        'Aktivitas Terkini: menampilkan riwayat pembaruan terbaru secara '
        'kronologis (urutan terbaru di bagian atas).',
      ),
      _GuideStep('Menu Navigasi (Sidebar Kiri / Drawer Mobile):'),
      _GuideStep('UTAMA: Dashboard, Kontrak.', isSub: true),
      _GuideStep(
        'PELAPORAN: Laporan, Buat Laporan, Laporan Harian, Laporan Mingguan, '
        'Laporan Bulanan.',
        isSub: true,
      ),
      _GuideStep('DOKUMEN & HISTORI: Timeline & Histori.', isSub: true),
      _GuideStep(
        'AKUN & PENGATURAN: Akun, Pengaturan Akun, Keamanan & Sandi, '
        'Edit Profil.',
        isSub: true,
      ),
      _GuideStep(
        'BANTUAN: Panduan & FAQ, serta tombol Keluar / Logout di bagian bawah.',
        isSub: true,
      ),
    ]),
    _GuideSection('Manajemen Kontrak & Kegiatan', [
      _GuideStep('A. Menambah, Mengedit, dan Menghapus Kontrak',
          isHeading: true),
      _GuideStep(
        'Buka menu Kontrak pada sidebar kiri untuk masuk ke Daftar Kontrak, '
        'lalu klik tombol + Tambah Kontrak Baru.',
      ),
      _GuideStep('Lengkapi formulir data kontrak yang meliputi:'),
      _GuideStep(
        'Jenis Kegiatan (misal: Pengawasan Teknis) dan Nama Kegiatan / Kontrak.',
        isSub: true,
      ),
      _GuideStep(
        'Detail Surat Perintah Kerja (SPK): Nomor SPK dan Tanggal Mulai SPK.',
        isSub: true,
      ),
      _GuideStep(
        'Detail Surat Perintah Mulai Kerja (SPMK): Nomor SPMK, Tanggal Mulai '
        'SPMK, Jangka Waktu (hari kalender), dan Tanggal Akhir SPMK (terhitung '
        'otomatis).',
        isSub: true,
      ),
      _GuideStep(
        'Nilai Kontrak & Instansi / Dinas Terkait: pilih akun Dinas terdaftar '
        'melalui dropdown tautan akun Dinas agar kontrak otomatis muncul di '
        'dashboard Dinas tersebut, atau isi manual Nama Dinas 1 (gunakan '
        'Tambah Dinas Lain bila lebih dari satu).',
        isSub: true,
      ),
      _GuideStep(
        'Sumber Dana, Deskripsi Kegiatan, dan Struktur Personel Konsultan: '
        'Site Engineer, Inspektor (1–4 orang, klik Tambah Inspektor jika '
        'diperlukan), dan Administrasi.',
        isSub: true,
      ),
      _GuideStep('Klik Simpan untuk menyimpan kontrak.'),
      _GuideStep(
        'Mengedit atau Menghapus Kontrak: klik ikon titik tiga (⋮) atau tekan '
        'lama kartu kontrak pada Daftar Kontrak (atau ikon ⋮ di pojok kanan '
        'atas halaman Detail Kontrak), lalu pilih Edit Kontrak atau '
        'Hapus Kontrak.',
      ),
      _GuideStep('B. Mengelola Detail Kontrak & Folder Administrasi',
          isHeading: true),
      _GuideStep(
        'Pilih salah satu kontrak pada Daftar Kontrak untuk membuka halaman '
        'Detail Kontrak.',
      ),
      _GuideStep(
        'Tab Umum: menampilkan spesifikasi lengkap kontrak, struktur personel '
        'konsultan, dan daftar Kegiatan / ruas jalan.',
      ),
      _GuideStep(
        'Tab Administrasi: digunakan untuk mengarsipkan berkas tingkat '
        'kontrak. Klik Buat Folder Baru (atau tombol +), masukkan nama folder, '
        'lalu simpan. Buka folder untuk mengunggah dokumen (Upload Dokumen), '
        'melihat pratinjau, atau menghapus dokumen.',
      ),
      _GuideStep(
        'C. Menambah Kegiatan, RKK (RAB/BoQ) & Addendum (CCO)',
        isHeading: true,
      ),
      _GuideStep(
        'Pada bagian bawah Tab Umum di halaman Detail Kontrak, klik tombol '
        '+ Tambah di samping judul Kegiatan.',
      ),
      _GuideStep('Lengkapi formulir Tambah Kegiatan Baru:'),
      _GuideStep(
        'Data Pokok Kegiatan (Nama Kegiatan, Lokasi Kegiatan, Sumber Dana) '
        'dan Konsultan Pengawas (Data SPK, SPMK, Awal & Akhir Pelaksanaan, '
        'Masa Pelaksanaan).',
        isSub: true,
      ),
      _GuideStep(
        'Penyedia Jasa / Kontraktor Pelaksana: tautkan Akun Kontraktor '
        'Terdaftar (Admin) melalui dropdown agar kegiatan otomatis muncul pada '
        'dashboard akun Kontraktor tersebut (atau ketik manual nama Kontraktor '
        'Pelaksana), lalu lengkapi Nomor/Tanggal Surat Pesanan, Nomor/Tanggal '
        'SPMK, Nilai Kontrak Kegiatan, dan Jangka Waktu.',
        isSub: true,
      ),
      _GuideStep(
        'Struktur Organisasi: Pengguna Anggaran / PPK, Staf Teknis 1 & 2, '
        'Direktur Konsultan, Site Engineer, Pelaksana Lapangan, dan Ahli / '
        'Petugas K3.',
        isSub: true,
      ),
      _GuideStep(
        'Klik Simpan Data Kegiatan, lalu klik salah satu item kegiatan untuk '
        'masuk ke Detail Kegiatan.',
      ),
      _GuideStep(
        'Kelola RKK (RAB / BoQ): klik Setup Rincian Kuantitas (RKK) atau '
        'Kelola Rincian Pekerjaan (RKK) untuk menambahkan divisi standar Bina '
        'Marga (+ Tambah Divisi Pekerjaan), menambahkan item pekerjaan '
        '(+ Tambah Item Pekerjaan), dan memastikan total bobot/harga sesuai '
        'dengan Nilai Kontrak Kegiatan.',
      ),
      _GuideStep(
        'Kelola Addendum (CCO) & Tambah Kurang: klik Kelola Addendum (CCO) '
        'atau Kelola Addendum & Tambah Kurang untuk membuat addendum baru bila '
        'ada penyesuaian volume, meninjau Lembar Perhitungan Tambah Kurang, '
        'dan mengekspor PDF.',
      ),
      _GuideStep(
        'Folder Administrasi Kegiatan: buat folder baru (Buat Folder Baru / '
        '+ Tambah), unggah dokumen, atau buka pratinjau. Folder yang namanya '
        'mengandung kata "harian" atau "mingguan" menyediakan tombol pintasan '
        'ke Data Buku Harian / Data Ringkasan Mingguan. Untuk mengedit atau '
        'menghapus kegiatan, klik ikon titik tiga (⋮) di pojok kanan atas '
        'Detail Kegiatan.',
      ),
    ]),
    _GuideSection('Pelaporan Proyek', [
      _GuideStep('A. Membuat Laporan Harian (Buku Harian Standar)',
          isHeading: true),
      _GuideStep('Buka menu Buat Laporan (atau Laporan → Buat Laporan Harian).'),
      _GuideStep(
        'Pastikan Tanggal Pelaksanaan sudah sesuai (klik Ubah Tanggal jika '
        'perlu), lalu pilih Kontrak dan Kegiatan yang akan dilaporkan (Lokasi '
        'Kegiatan & Sumber Dana terisi otomatis).',
      ),
      _GuideStep('Lengkapi bagian A–D. Pekerjaan & Sumber Daya:'),
      _GuideStep(
        'A. Pekerjaan: pilih item pekerjaan dari daftar RKK, masukkan Volume '
        'Realisasi Hari Ini dan Lokasi / STA.',
        isSub: true,
      ),
      _GuideStep(
        'B. Material, C. Peralatan, D. Personil / Tenaga Kerja, serta Cuaca / '
        'Kejadian, Temuan Lapangan, dan Instruksi kepada Kontraktor.',
        isSub: true,
      ),
      _GuideStep(
        'Unggah Dokumentasi Foto melalui tombol Ambil Kamera atau Pilih File '
        '/ Galeri (format JPG, PNG, WEBP).',
      ),
      _GuideStep(
        '(Opsional) Aktifkan sakelar Dokumen Pengawasan Aspal (Suhu Lapangan, '
        'Suhu AMP, Tonase, Lembar Data Perjalanan DT) atau Dokumen Pengawasan '
        'Beton (Ready Mix, Slump Test, Kubikasi) bila diperlukan, atau '
        'tambahkan + Tambah Field Kustom.',
      ),
      _GuideStep(
        'Klik Simpan Buku Harian Standar (atau tombol Simpan di kanan atas).',
      ),
      _GuideStep('B. Melihat & Mengelola Laporan Harian', isHeading: true),
      _GuideStep(
        'Buka menu Laporan Harian (atau Laporan → Laporan Harian), cari proyek '
        'atau kegiatan, lalu klik tombol Laporan >.',
      ),
      _GuideStep(
        'Pada halaman Detail Laporan Harian, gunakan kalender mingguan (geser '
        'kiri/kanan atau klik nama bulan untuk memilih tanggal) — tanggal '
        'dengan titik hijau menandakan sudah terdapat laporan harian.',
      ),
      _GuideStep(
        'Pada kartu laporan tersedia Buka & Lihat Dokumen Laporan (meninjau '
        'Lembar Buku Harian Standar beserta lampiran aspal/beton, tombol Edit, '
        'dan tombol PDF untuk mengunduh/mencetak), ikon Pensil (edit cepat), '
        'dan ikon Tempat Sampah (hapus). Bila tanggal terpilih belum ada '
        'laporan, klik + Buat Laporan untuk Hari Ini.',
      ),
      _GuideStep('C. Mengelola Laporan Mingguan', isHeading: true),
      _GuideStep(
        'Buka menu Laporan Mingguan (atau Laporan → Laporan Mingguan), lalu '
        'pilih kegiatan melalui kartu pemilih kegiatan (klik Ganti atau ikon '
        'tukar kegiatan di kanan atas).',
      ),
      _GuideStep(
        'Daftar Periode Mingguan ditampilkan lengkap dengan status periode '
        '(Selesai, Berjalan, atau Mendatang). Klik kartu periode minggu yang '
        'ingin diisi atau ditinjau:',
      ),
      _GuideStep(
        'Mode pengisian/edit (Ringkasan Laporan Mingguan): data pokok kontrak '
        'terisi otomatis; atur Status Dokumen (Kontrak / Adendum), masukkan '
        'persentase Rencana Fisik s/d Minggu Ini (sistem otomatis menghitung '
        'Realisasi Fisik dan Deviasi +/- dari akumulasi laporan harian), '
        'periksa Progress BoQ (14 Kolom) pada tab pratinjau, lengkapi Tanda '
        'Tangan Digital (Kontraktor, Konsultan, dan PPK) bila diperlukan, lalu '
        'klik Simpan Ringkasan Mingguan.',
        isSub: true,
      ),
      _GuideStep(
        'Pada laporan tersimpan, terbuka modal pratinjau 2 tab (1. Ringkasan '
        'Mingguan dan 2. Progress BoQ (14 Kolom)) beserta tombol Edit dan PDF '
        '(pilihan Ringkasan Kegiatan Mingguan Standar PU atau Lembar Progress '
        'BoQ 14 Kolom Landscape).',
        isSub: true,
      ),
      _GuideStep('D. Mengelola Laporan Bulanan', isHeading: true),
      _GuideStep(
        'Buka menu Laporan Bulanan (atau Laporan → Laporan Bulanan) dan pilih '
        'kegiatan yang ingin dilihat (klik Ganti bila ingin berpindah kegiatan).',
      ),
      _GuideStep(
        'Sistem secara otomatis mengelompokkan rekapitulasi setiap 4 minggu '
        '(BULAN I, BULAN II, dst.) beserta nilai Rencana, Realisasi, Deviasi, '
        'dan status periode.',
      ),
      _GuideStep(
        'Klik Buka > pada kartu bulan untuk meninjau Lembar Laporan Bulanan, '
        'melakukan Tanda Tangan bulanan, atau klik Export PDF.',
      ),
    ]),
    _GuideSection('Memantau Timeline & Histori (Kronologi Proyek)', [
      _GuideStep('Buka menu Timeline & Histori pada sidebar kiri.'),
      _GuideStep(
        'Halaman Kronologi Proyek (Riwayat & Audit Trail Aktivitas) '
        'menampilkan seluruh riwayat perubahan beserta nama dan peran pelaku '
        'aktivitas.',
      ),
      _GuideStep('Gunakan fitur penyaringan berikut:'),
      _GuideStep(
        'Kolom pencarian Cari riwayat aktivitas... untuk menemukan catatan '
        'tertentu secara cepat.',
        isSub: true,
      ),
      _GuideStep(
        'Dropdown filter berdasarkan kegiatan / ruas jalan.',
        isSub: true,
      ),
      _GuideStep(
        'Chip kategori: Semua, Kontrak & Kegiatan, RAB / BoQ, Addendum (CCO), '
        'Laporan, dan Dokumen.',
        isSub: true,
      ),
    ]),
    _GuideSection('Pengaturan, Keamanan Akun & Keluar (Logout)', [
      _GuideStep(
        'Akun: menampilkan profil, informasi akun, daftar Proyek Terkait, '
        'serta pintasan ke Pengaturan, Keamanan, Bantuan & FAQ, dan Keluar.',
      ),
      _GuideStep(
        'Pengaturan Akun: atur Tema Aplikasi (Terang, Gelap, Mengikuti '
        'Sistem), Bahasa (Indonesia, English), preferensi Notifikasi (Push, '
        'Email, Proyek, Laporan), Reminder Laporan Harian, Backup Data, dan '
        'Bersihkan Cache.',
      ),
      _GuideStep(
        'Keamanan & Sandi: ubah password (minimal 8 karakter, memuat huruf '
        'besar & kecil, angka, dan simbol) serta pantau riwayat Aktivitas Login.',
      ),
      _GuideStep(
        'Edit Profil: perbarui Nama Lengkap dan foto profil (kamera/galeri, '
        'format JPG/PNG, maks. 2MB).',
      ),
      _GuideStep(
        'Keluar / Logout: klik Keluar / Logout di bagian bawah sidebar kiri '
        '(atau menu Keluar di halaman Akun), lalu konfirmasi Keluar.',
      ),
    ]),
  ];

  // ─────────────────────────────────────────────────────────────────────────
  // DATA PANDUAN — KONTRAKTOR (BAB I & BAB IV)
  // ─────────────────────────────────────────────────────────────────────────
  static const List<_GuideSection> _kontraktorGuide = [
    _GuideSection('Akses Awal & Login ke Sistem', [
      _GuideStep(
        'Buka aplikasi web SAKA-REP melalui browser (lapakdir.com) atau buka '
        'aplikasi Android SAKA-REP (dapat diunduh melalui tombol Download '
        'Aplikasi pada Landing Page).',
      ),
      _GuideStep(
        'Klik tombol Mulai → atau Login Portal → untuk menuju halaman Selamat '
        'Datang (Login).',
      ),
      _GuideStep(
        'Masukkan Username atau Email akun Kontraktor Anda yang telah '
        'didaftarkan oleh Admin dan Password Anda (gunakan ikon mata untuk '
        'menampilkan/menyembunyikan kata sandi).',
      ),
      _GuideStep(
        '(Opsional) Centang kotak Ingat saya agar sesi tetap tersimpan, lalu '
        'klik Masuk ke Sistem. Sistem mengenali peran Kontraktor secara '
        'otomatis dan mengarahkan Anda ke Dashboard Kontraktor.',
      ),
    ]),
    _GuideSection('Mengenal Halaman Dashboard Kontraktor', [
      _GuideStep(
        'Kartu Sambutan: menampilkan nama perusahaan/akun dan keterangan '
        'peran Penyedia Jasa / Kontraktor Pelaksana.',
      ),
      _GuideStep('Ringkasan Kinerja menampilkan 3 kartu statistik:'),
      _GuideStep(
        'Kegiatan Saya: jumlah kegiatan pelaksanaan yang ditugaskan kepada '
        'akun Anda.',
        isSub: true,
      ),
      _GuideStep(
        'Rata-rata Progres: rata-rata persentase progres fisik seluruh '
        'kegiatan Anda.',
        isSub: true,
      ),
      _GuideStep('Status: status proyek (Aktif).', isSub: true),
      _GuideStep(
        'Kegiatan Pelaksanaan Saya: daftar paket kegiatan atau ruas jalan yang '
        'ditugaskan kepada Anda beserta lokasi, sumber dana, nilai kontrak '
        'kegiatan, bar progres fisik, dan tombol Lihat Detail Kegiatan >.',
      ),
      _GuideStep(
        'Aktivitas Terkini: riwayat aktivitas terbaru yang berasal dari '
        'kegiatan Anda saja.',
      ),
      _GuideStep('Menu Navigasi (Sidebar Kiri / Drawer Mobile):'),
      _GuideStep('UTAMA: Dashboard, Kegiatan Saya.', isSub: true),
      _GuideStep('DOKUMEN & HISTORI: Timeline & Histori.', isSub: true),
      _GuideStep(
        'AKUN & PENGATURAN: Akun, Pengaturan Akun, Keamanan & Sandi, '
        'Edit Profil.',
        isSub: true,
      ),
      _GuideStep(
        'BANTUAN: Panduan & FAQ, serta tombol Keluar / Logout di bagian bawah.',
        isSub: true,
      ),
    ]),
    _GuideSection('Melihat Daftar & Detail Kegiatan (View Only)', [
      _GuideStep('A. Mengakses Menu Kegiatan', isHeading: true),
      _GuideStep(
        'Klik Lihat Detail Kegiatan > langsung dari kartu di Dashboard, atau '
        'buka menu Kegiatan Saya pada sidebar / bottom navigation.',
      ),
      _GuideStep(
        'Gunakan kolom pencarian Cari Kegiatan... jika Anda menangani lebih '
        'dari satu kegiatan, lalu klik kartu kegiatan untuk membuka halaman '
        'Detail Kegiatan.',
      ),
      _GuideStep('B. Meninjau Detail Kegiatan, RKK & Addendum (View Only)',
          isHeading: true),
      _GuideStep(
        'Informasi Umum & Struktur Organisasi: tinjau data lokasi, sumber '
        'dana, konsultan pengawas, penyedia jasa/kontraktor, personel lapangan '
        '(Direktur, Pelaksana Lapangan, Ahli/Petugas K3), dan Progres Fisik.',
      ),
      _GuideStep(
        'Tabel Rincian Kuantitas Kontrak (RAB / Addendum aktif): ringkasan '
        'divisi, item pekerjaan, satuan, harga satuan, volume, total harga, '
        'dan bobot.',
      ),
      _GuideStep(
        'Lihat Rincian Pekerjaan (RKK): klik tombol ini untuk meninjau daftar '
        'divisi, item pekerjaan, volume, harga satuan, total harga, serta '
        'bobot kontrak dalam mode read-only.',
      ),
      _GuideStep(
        'Lihat Addendum & Tambah Kurang: klik tombol ini (tersedia apabila '
        'kegiatan telah memiliki RKK/Addendum) untuk meninjau kontrak awal '
        '(baseline) dan daftar Addendum (CCO). Klik Buka Lembar Tambah Kurang '
        'untuk melihat tabel perbandingan dan klik Export PDF untuk '
        'mengunduhnya.',
      ),
      _GuideStep(
        'Folder Administrasi: menampilkan folder dokumen administrasi kegiatan '
        'untuk kebutuhan referensi/unduhan (read-only). Catatan: folder yang '
        'berkaitan dengan arsip laporan harian/mingguan tidak ditampilkan pada '
        'tampilan Kontraktor.',
      ),
    ]),
    _GuideSection('Memantau Timeline & Histori (Kronologi Proyek)', [
      _GuideStep('Buka menu Timeline & Histori pada sidebar kiri.'),
      _GuideStep(
        'Anda hanya akan melihat riwayat aktivitas dari kegiatan yang '
        'ditugaskan kepada akun Anda.',
      ),
      _GuideStep(
        'Gunakan kolom Cari riwayat aktivitas..., dropdown filter kegiatan, '
        'serta chip kategori (Semua, Kontrak & Kegiatan, RAB / BoQ, Addendum '
        '(CCO), Laporan, Dokumen) untuk menyaring catatan.',
      ),
    ]),
    _GuideSection('Pengaturan, Keamanan Akun & Keluar (Logout)', [
      _GuideStep(
        'Akun: menampilkan profil, informasi akun, daftar Proyek Terkait '
        '(kontrak yang memuat kegiatan Anda beserta jumlah kegiatan milik '
        'Anda), serta pintasan ke Pengaturan, Keamanan, Bantuan & FAQ, dan '
        'Keluar.',
      ),
      _GuideStep(
        'Pengaturan Akun: mengatur Tema Aplikasi (Terang, Gelap, Mengikuti '
        'Sistem), Bahasa (Indonesia, English), preferensi Notifikasi, dan '
        'Bersihkan Cache.',
      ),
      _GuideStep(
        'Keamanan & Sandi: mengubah password akun (minimal 8 karakter, memuat '
        'huruf besar & kecil, angka, dan simbol) serta memeriksa riwayat '
        'Aktivitas Login.',
      ),
      _GuideStep('Edit Profil: memperbarui Nama Lengkap dan foto profil.'),
      _GuideStep(
        'Keluar / Logout: klik Keluar / Logout di bagian bawah sidebar kiri '
        '(atau menu Keluar di halaman Akun), lalu klik Keluar pada jendela '
        'Konfirmasi Keluar.',
      ),
    ]),
  ];

  // ─────────────────────────────────────────────────────────────────────────
  // DATA PANDUAN — DINAS (BAB I & BAB V)
  // ─────────────────────────────────────────────────────────────────────────
  static const List<_GuideSection> _dinasGuide = [
    _GuideSection('Akses Awal & Login ke Sistem', [
      _GuideStep(
        'Buka aplikasi web SAKA-REP melalui browser (lapakdir.com) atau buka '
        'aplikasi Android SAKA-REP (dapat diunduh melalui tombol Download '
        'Aplikasi pada Landing Page).',
      ),
      _GuideStep(
        'Klik tombol Mulai → atau Login Portal → untuk menuju halaman Selamat '
        'Datang (Login).',
      ),
      _GuideStep(
        'Masukkan Username atau Email akun Dinas Anda yang telah didaftarkan '
        'oleh Admin dan Password Anda (gunakan ikon mata untuk menampilkan/'
        'menyembunyikan kata sandi).',
      ),
      _GuideStep(
        '(Opsional) Centang kotak Ingat saya agar sesi tetap tersimpan, lalu '
        'klik Masuk ke Sistem. Sistem mengenali peran Dinas secara otomatis '
        'dan mengarahkan Anda ke halaman Dashboard Dinas.',
      ),
    ]),
    _GuideSection('Mengenal Halaman Dashboard & Navigasi Dinas', [
      _GuideStep(
        'Kartu Sambutan: menampilkan nama lengkap akun dan keterangan peran '
        'Pengawas Pemilik Pekerjaan (Owner Dinas).',
      ),
      _GuideStep(
        'Ringkasan Kontrak: menampilkan kartu statistik Total Kontrak, '
        'Kontrak Aktif, dan Kontrak Selesai khusus kontrak yang terkait dengan '
        'instansi dinas Anda.',
      ),
      _GuideStep(
        'Carousel Progres Kontrak: menampilkan daftar kartu kontrak instansi '
        'Anda beserta persentase progres fisik dan jumlah kegiatan.',
      ),
      _GuideStep(
        'Aktivitas Terkini: menampilkan riwayat pembaruan terbaru pada proyek '
        'instansi Anda secara kronologis.',
      ),
      _GuideStep('Menu Navigasi (Sidebar Kiri / Drawer Mobile):'),
      _GuideStep('UTAMA: Dashboard, Kontrak.', isSub: true),
      _GuideStep(
        'PELAPORAN: Laporan, Laporan Harian, Laporan Mingguan, Laporan Bulanan '
        '(menu Buat Laporan tidak ditampilkan karena peran Dinas bersifat '
        'pemantau).',
        isSub: true,
      ),
      _GuideStep('DOKUMEN & HISTORI: Timeline & Histori.', isSub: true),
      _GuideStep(
        'AKUN & PENGATURAN: Akun, Pengaturan Akun, Keamanan & Sandi, '
        'Edit Profil.',
        isSub: true,
      ),
      _GuideStep(
        'BANTUAN: Panduan & FAQ, serta Keluar / Logout di bagian bawah '
        '(di mobile tersedia Bottom Navigation Bar: Dashboard, Kontrak, '
        'Laporan, Timeline, Akun).',
        isSub: true,
      ),
    ]),
    _GuideSection('Memantau Kontrak, Kegiatan & Dokumen (Hanya Lihat)', [
      _GuideStep('A. Melihat Daftar & Detail Kontrak', isHeading: true),
      _GuideStep(
        'Buka menu Kontrak pada sidebar kiri untuk melihat daftar kontrak yang '
        'terkait dengan instansi Anda.',
      ),
      _GuideStep(
        'Gunakan kolom Cari Kontrak... untuk mencari berdasarkan nama kontrak '
        'atau nomor SPK, lalu klik salah satu kartu kontrak untuk membuka '
        'Detail Kontrak:',
      ),
      _GuideStep(
        'Tab Umum: menampilkan spesifikasi kontrak (SPK, SPMK, nilai kontrak, '
        'masa pelaksanaan, sumber dana), struktur personel konsultan, dan '
        'daftar kegiatan/ruas jalan.',
        isSub: true,
      ),
      _GuideStep(
        'Tab Administrasi: menampilkan folder dan arsip dokumen kontrak dalam '
        'mode lihat/buka (read-only, tanpa tombol buat folder, unggah, atau '
        'hapus).',
        isSub: true,
      ),
      _GuideStep('B. Melihat Detail Kegiatan, RKK & Addendum', isHeading: true),
      _GuideStep(
        'Pada Tab Umum halaman Detail Kontrak, klik salah satu item kegiatan '
        'untuk masuk ke Detail Kegiatan.',
      ),
      _GuideStep('Anda dapat meninjau:'),
      _GuideStep(
        'Informasi umum, struktur organisasi kegiatan & penyedia jasa, progres '
        'fisik, serta tabel Rincian Kuantitas Kontrak (RAB).',
        isSub: true,
      ),
      _GuideStep(
        'Lihat Rincian Pekerjaan (RKK): melihat seluruh divisi dan item '
        'pekerjaan dalam mode read-only.',
        isSub: true,
      ),
      _GuideStep(
        'Lihat Addendum & Tambah Kurang: meninjau riwayat addendum, membuka '
        'Lembar Perhitungan Tambah Kurang, dan klik Export PDF.',
        isSub: true,
      ),
      _GuideStep(
        'Folder Administrasi: membuka dan meninjau dokumen administrasi '
        'kegiatan secara read-only (tanpa tombol buat folder, unggah, atau '
        'hapus).',
        isSub: true,
      ),
    ]),
    _GuideSection('Memantau Laporan Proyek (Hanya Lihat & Ekspor PDF)', [
      _GuideStep(
        'Menu Laporan menampilkan tiga kartu akses untuk peran Dinas: Laporan '
        'Harian, Laporan Mingguan, dan Laporan Bulanan (kartu Buat Laporan '
        'Harian disembunyikan karena pembuatan/pengeditan laporan hanya '
        'dilakukan oleh Konsultan).',
      ),
      _GuideStep('A. Melihat Laporan Harian', isHeading: true),
      _GuideStep(
        'Buka menu Laporan Harian (atau Laporan → Laporan Harian), cari '
        'proyek/kegiatan yang ingin diperiksa, lalu klik Laporan >.',
      ),
      _GuideStep(
        'Pada kalender mingguan, tanggal yang memiliki laporan ditandai dengan '
        'titik hijau. Klik Buka & Lihat Dokumen Laporan pada kartu laporan '
        'untuk meninjau Lembar Buku Harian Standar (beserta lampiran jika ada) '
        'dan mengunduhnya melalui tombol PDF.',
      ),
      _GuideStep('B. Melihat Laporan Mingguan', isHeading: true),
      _GuideStep(
        'Buka menu Laporan Mingguan (atau Laporan → Laporan Mingguan), pilih '
        'kegiatan melalui kartu pemilih kegiatan (klik Ganti bila perlu), lalu '
        'tinjau daftar Periode Mingguan beserta statusnya (Selesai, Berjalan, '
        'Mendatang).',
      ),
      _GuideStep(
        'Klik salah satu kartu minggu untuk membuka modal pratinjau 2 tab '
        '(Ringkasan Mingguan dan Progress BoQ 14 Kolom), lalu klik tombol PDF '
        'untuk mengunduh (pilihan Ringkasan Kegiatan Mingguan Standar PU atau '
        'Lembar Progress BoQ 14 Kolom Landscape; tombol Edit dan Tanda Tangan '
        'tidak ditampilkan).',
      ),
      _GuideStep('C. Melihat Laporan Bulanan', isHeading: true),
      _GuideStep(
        'Buka menu Laporan Bulanan (atau Laporan → Laporan Bulanan) dan pilih '
        'kegiatan yang ingin ditinjau (klik Ganti jika perlu).',
      ),
      _GuideStep(
        'Sistem menampilkan daftar Rekapitulasi Periode 4 Mingguan (BULAN I, '
        'BULAN II, dst.) beserta nilai Rencana, Realisasi, dan Deviasi. Klik '
        'Buka > pada kartu bulan untuk meninjau Lembar Laporan Bulanan, lalu '
        'klik Export PDF untuk mengunduh berkasnya (tanpa tombol Tanda Tangan).',
      ),
    ]),
    _GuideSection('Memantau Timeline & Histori (Kronologi Proyek)', [
      _GuideStep(
        'Buka menu Timeline & Histori pada sidebar kiri (atau tab Timeline di '
        'mobile).',
      ),
      _GuideStep(
        'Anda akan melihat riwayat aktivitas khusus kontrak dan kegiatan yang '
        'terkait dengan instansi dinas Anda.',
      ),
      _GuideStep(
        'Gunakan kolom pencarian Cari riwayat aktivitas..., dropdown filter '
        'kegiatan, dan chip kategori (Semua, Kontrak & Kegiatan, RAB / BoQ, '
        'Addendum (CCO), Laporan, Dokumen).',
      ),
    ]),
    _GuideSection('Pengaturan, Keamanan Akun & Keluar (Logout)', [
      _GuideStep(
        'Akun: menampilkan profil, informasi akun, daftar Proyek Terkait '
        '(khusus kontrak instansi Anda), serta pintasan ke Pengaturan, '
        'Keamanan, Bantuan & FAQ, dan Keluar.',
      ),
      _GuideStep(
        'Pengaturan Akun: atur Tema Aplikasi, Bahasa, preferensi Notifikasi, '
        'dan Bersihkan Cache.',
      ),
      _GuideStep(
        'Keamanan & Sandi: ubah password akun (minimal 8 karakter, huruf besar '
        '& kecil, angka, dan simbol) serta lihat riwayat Aktivitas Login.',
      ),
      _GuideStep('Edit Profil: perbarui Nama Lengkap dan foto profil.'),
      _GuideStep(
        'Keluar / Logout: klik Keluar / Logout di bagian bawah sidebar kiri '
        '(atau menu Keluar di halaman Akun), lalu klik Keluar pada konfirmasi '
        'keluar.',
      ),
    ]),
  ];

  // ─────────────────────────────────────────────────────────────────────────
  // DATA PANDUAN — ADMIN (BAB I & BAB II)
  // ─────────────────────────────────────────────────────────────────────────
  static const List<_GuideSection> _adminGuide = [
    _GuideSection('Login Sebagai Admin', [
      _GuideStep('Buka halaman login SAKA-REP (Selamat Datang).'),
      _GuideStep('Masukkan Username dan Password Admin.'),
      _GuideStep('(Opsional) Centang kotak Ingat saya agar sesi tetap tersimpan.'),
      _GuideStep(
        'Klik tombol Masuk ke Sistem. Sistem akan mengenali peran Admin secara '
        'otomatis dan mengarahkan Anda ke halaman Dashboard Admin.',
      ),
    ]),
    _GuideSection('Mengenal Halaman Dashboard Admin', [
      _GuideStep(
        'Bilah Atas (Header): menampilkan judul Dashboard Admin (Manajemen '
        'akun), ikon tanda tanya (?) di kanan atas untuk membuka halaman '
        'Panduan & FAQ Admin, dan tombol merah Logout di pojok kanan atas.',
      ),
      _GuideStep(
        'Kartu Statistik Akun: menampilkan 4 ringkasan jumlah akun — Total '
        'Akun, Konsultan, Kontraktor, dan Dinas.',
      ),
      _GuideStep('Pencarian & Filter Akun:'),
      _GuideStep(
        'Kolom pencarian Cari nama, email, atau instansi... untuk mencari '
        'pengguna berdasarkan nama lengkap, username, email, maupun nama '
        'instansi/perusahaan.',
        isSub: true,
      ),
      _GuideStep(
        'Chip filter peran: Semua, Konsultan, Kontraktor, dan Dinas.',
        isSub: true,
      ),
      _GuideStep(
        'Daftar Akun Terdaftar: setiap kartu akun menampilkan inisial dan Nama '
        'Lengkap, label badge peran (Konsultan, Kontraktor, atau Dinas) serta '
        'badge Nonaktif jika sedang ditangguhkan, Username login, nama '
        'Instansi / Perusahaan, Email, serta tombol aksi ikon Pensil biru '
        '(Edit Akun) dan ikon Tempat Sampah merah (Hapus Akun).',
      ),
    ]),
    _GuideSection('Menambah, Mengedit, & Menghapus Akun Pengguna', [
      _GuideStep('A. Menambah Akun Baru', isHeading: true),
      _GuideStep('Pada halaman Dashboard Admin, klik tombol + Tambah Akun.'),
      _GuideStep('Pada jendela pop-up Tambah Akun Baru, lengkapi data berikut:'),
      _GuideStep(
        'Role / Peran Akun: pilih peran pengguna (Konsultan, Kontraktor, '
        'atau Dinas).',
        isSub: true,
      ),
      _GuideStep(
        'Username (Identitas Login): tentukan username unik (minimal 3 '
        'karakter, tanpa spasi, tanpa karakter @, hanya huruf, angka, titik, '
        'atau underscore). Username tidak dapat diubah setelah akun dibuat.',
        isSub: true,
      ),
      _GuideStep(
        'Nama Lengkap & Gelar: masukkan nama lengkap beserta gelar pengguna '
        '(digunakan pada identitas profil dan dokumen laporan).',
        isSub: true,
      ),
      _GuideStep(
        'Nama Instansi / Perusahaan: untuk Kontraktor isi Nama Perusahaan '
        '(CV/PT); untuk Dinas isi Nama Dinas / Instansi Terkait; untuk '
        'Konsultan tidak perlu diisi karena otomatis ditetapkan sebagai '
        'CV. Tata Saka Consultant.',
        isSub: true,
      ),
      _GuideStep(
        'Email Login (Opsional): masukkan alamat email pengguna; jika '
        'dikosongkan, sistem otomatis membuatkan email internal berbasis '
        'username (<username>@tatasakaconsultant.id).',
        isSub: true,
      ),
      _GuideStep(
        'Password: masukkan kata sandi awal akun (minimal 6 karakter sesuai '
        'ketentuan Firebase).',
        isSub: true,
      ),
      _GuideStep(
        'Status Akun Aktif: pastikan sakelar dalam posisi aktif (kanan) agar '
        'pengguna dapat langsung login ke aplikasi.',
        isSub: true,
      ),
      _GuideStep('Klik tombol Buat Akun untuk menyimpan.'),
      _GuideStep('B. Mengedit Akun', isHeading: true),
      _GuideStep(
        'Klik ikon Pensil biru (Edit Akun) di sisi kanan kartu akun untuk '
        'memperbarui Role / Peran Akun, Nama Lengkap & Gelar, Instansi / '
        'Perusahaan (untuk Kontraktor & Dinas), atau Status Akun Aktif '
        '(aktifkan/nonaktifkan akses login).',
      ),
      _GuideStep(
        'Catatan Penting: Username dan Email tidak dapat diubah setelah akun '
        'dibuat. Password tidak diubah dari halaman Admin — pengguna mengubah '
        'kata sandinya sendiri melalui menu Keamanan & Sandi di akun '
        'masing-masing.',
      ),
      _GuideStep('Klik Simpan Perubahan.'),
      _GuideStep('C. Menghapus Akun', isHeading: true),
      _GuideStep(
        'Klik ikon Tempat Sampah merah (Hapus Akun) pada kartu akun yang ingin '
        'dihapus, baca konfirmasi pada dialog Hapus Akun?, lalu klik Hapus.',
      ),
      _GuideStep(
        'Profil akun di Firestore akan dihapus sehingga akun langsung tidak '
        'dapat login lagi. Akun Admin yang sedang digunakan tidak dapat '
        'dihapus sendiri. Akun di Firebase Authentication (paket gratis) dapat '
        'dihapus secara manual di Firebase Console → Authentication bila '
        'diperlukan.',
      ),
    ]),
    _GuideSection('Panduan & Keluar dari Sistem (Logout)', [
      _GuideStep(
        'Panduan & FAQ Admin: klik ikon tanda tanya (?) di pojok kanan atas '
        'header Dashboard Admin untuk membaca panduan khusus Admin.',
      ),
      _GuideStep(
        'Keluar (Logout): klik tombol merah Logout di pojok kanan atas '
        'Dashboard Admin, lalu klik Keluar pada dialog Konfirmasi Keluar.',
      ),
    ]),
  ];

  // ─────────────────────────────────────────────────────────────────────────
  // DATA FAQ
  // ─────────────────────────────────────────────────────────────────────────

  /// FAQ umum — tampil di semua peran.
  static const List<_FaqItem> _faqUmum = [
    _FaqItem(
      'Akun saya tidak bisa login, apa yang harus dilakukan?',
      'Periksa kembali penulisan Username atau Email dan Password Anda '
      '(gunakan ikon mata untuk mengecek kata sandi). Sistem mengenali peran '
      'akun secara otomatis tanpa perlu memilih tab peran. Jika akun berstatus '
      'Nonaktif atau profilnya telah dihapus oleh Admin, akses login akan '
      'ditolak — hubungi Admin untuk memeriksa status akun Anda.',
    ),
    _FaqItem(
      'Bagaimana cara mengubah kata sandi (password) akun?',
      'Masuk ke menu Akun & Pengaturan > Keamanan & Sandi, masukkan password '
      'saat ini dan password baru (minimal 8 karakter, memuat huruf besar & '
      'kecil, angka, dan simbol). Password tidak diubah melalui halaman Admin; '
      'jika lupa kata sandi dan tidak dapat login, hubungi Admin atau layanan '
      'teknis untuk bantuan pemulihan akun.',
    ),
    _FaqItem(
      'Apakah SAKA-REP tersedia untuk perangkat Android?',
      'Ya. Klik tombol Download Aplikasi pada halaman utama (Landing Page) '
      'untuk mengunduh berkas SAKA-REP.apk. Jika perangkat Android meminta '
      'izin pemasangan dari sumber luar, izinkan instalasi pada pengaturan '
      'perangkat lalu selesaikan pemasangan.',
    ),
    _FaqItem(
      'Kontak Bantuan & Layanan Teknis',
      'Email: support@tatasaka.com\n'
      'Telepon/WA: +62 812-3456-7890 (Hari Kerja 08:00 - 17:00 WIB)',
    ),
  ];

  /// FAQ khusus peran Konsultan.
  static const List<_FaqItem> _faqKonsultan = [
    _FaqItem(
      'Bagaimana cara membuat Laporan Harian (Buku Harian Standar)?',
      'Masuk ke menu Buat Laporan (atau Laporan > Buat Laporan Harian) > '
      'pastikan Tanggal Pelaksanaan sesuai > pilih Kontrak & Kegiatan > isi '
      'bagian A–D (item pekerjaan dari RKK, volume realisasi, lokasi/STA, '
      'material, alat, personel, cuaca, temuan lapangan, dan instruksi) > '
      'unggah dokumentasi foto (opsional: aktifkan Dokumen Pengawasan '
      'Aspal/Beton atau Field Kustom) > klik Simpan Buku Harian Standar.',
    ),
    _FaqItem(
      'Format foto apa yang didukung untuk dokumentasi lapangan?',
      'Format JPG, PNG, dan WEBP. Unggah melalui tombol Ambil Kamera atau '
      'Pilih File / Galeri pada form Laporan Harian.',
    ),
    _FaqItem(
      'Bagaimana agar kontrak atau kegiatan otomatis muncul di dashboard Dinas dan Kontraktor?',
      'Saat menambah atau mengedit Kontrak, pilih akun Dinas terdaftar melalui '
      'dropdown tautan akun Dinas. Saat menambah atau mengedit Kegiatan, '
      'tautkan Akun Kontraktor Terdaftar (Admin) pada bagian Penyedia Jasa / '
      'Kontraktor Pelaksana.',
    ),
    _FaqItem(
      'Kapan Laporan Mingguan & Bulanan dihitung, dan mengapa Realisasi/Deviasi tidak sesuai?',
      'Laporan Mingguan otomatis menjumlahkan volume dari seluruh Laporan '
      'Harian pada periode minggu bersangkutan ke ringkasan BoQ (14 kolom), '
      'sedangkan Laporan Bulanan otomatis mengelompokkan rekapitulasi setiap '
      '4 minggu (BULAN I, BULAN II, dst.). Jika Realisasi Fisik atau Deviasi '
      '(+/-) belum sesuai, periksa kembali data Laporan Harian pada periode '
      'terkait melalui menu Laporan Harian.',
    ),
    _FaqItem(
      'Bagaimana cara membuat Addendum (CCO) & Tambah Kurang?',
      'Buka Detail Kegiatan > klik Kelola Addendum (CCO) atau Kelola Addendum '
      '& Tambah Kurang > buat addendum baru untuk penyesuaian volume, tinjau '
      'Lembar Perhitungan Tambah Kurang, dan ekspor ke PDF bila diperlukan.',
    ),
    _FaqItem(
      'Apakah laporan yang sudah tersimpan masih bisa diedit atau diekspor ke PDF?',
      'Bisa. Buka menu Laporan Harian (pilih tanggal bertitik hijau) atau '
      'Laporan Mingguan (pilih kartu periode minggu), lalu gunakan ikon Pensil '
      'atau tombol Buka & Lihat Dokumen > Edit. Tersedia juga tombol PDF / '
      'Export PDF untuk mengunduh dan mencetak dokumen.',
    ),
  ];

  /// FAQ khusus peran Kontraktor.
  static const List<_FaqItem> _faqKontraktor = [
    _FaqItem(
      'Mengapa kegiatan saya belum muncul di Dashboard atau menu Kegiatan Saya?',
      'Kegiatan hanya tampil apabila Konsultan Pengawas telah menautkan akun '
      'Kontraktor Anda pada formulir kegiatan terkait. Hubungi Konsultan '
      'Pengawas untuk memastikan akun Anda sudah ditautkan pada kegiatan '
      'tersebut.',
    ),
    _FaqItem(
      'Mengapa saya tidak dapat membuat laporan atau mengedit RKK/Addendum?',
      'Peran Kontraktor dirancang untuk memantau kegiatan pelaksanaan yang '
      'ditugaskan dalam mode lihat (read-only), meliputi Detail Kegiatan, '
      'RKK (RAB/BoQ), Addendum & Tambah Kurang (dapat diekspor PDF), Folder '
      'Administrasi, serta Timeline & Histori. Pembuatan dan pengeditan '
      'laporan proyek dilakukan oleh Konsultan Pengawas.',
    ),
    _FaqItem(
      'Bagaimana cara mengunduh Lembar Perhitungan Tambah Kurang (Addendum CCO)?',
      'Buka menu Kegiatan Saya (atau klik Lihat Detail Kegiatan > dari '
      'Dashboard) > pilih kegiatan > klik Lihat Addendum & Tambah Kurang > '
      'Buka Lembar Tambah Kurang > klik Export PDF.',
    ),
    _FaqItem(
      'Mengapa folder arsip laporan harian/mingguan tidak tampil di Folder Administrasi?',
      'Sesuai hak akses peran Kontraktor, folder yang berkaitan dengan arsip '
      'laporan harian maupun mingguan tidak ditampilkan pada tampilan '
      'Kontraktor.',
    ),
  ];

  /// FAQ khusus peran Dinas.
  static const List<_FaqItem> _faqDinas = [
    _FaqItem(
      'Mengapa kontrak instansi saya belum muncul di Dashboard Dinas?',
      'Kontrak muncul otomatis apabila Konsultan Pengawas telah menautkan akun '
      'Dinas Anda melalui dropdown tautan akun Dinas pada formulir kontrak. '
      'Hubungi Konsultan Pengawas jika kontrak instansi Anda belum tertaut.',
    ),
    _FaqItem(
      'Mengapa tidak ada tombol Buat Laporan, Edit, atau Tanda Tangan di akun Dinas?',
      'Peran Dinas (Owner Dinas) bersifat pemantau (view-only). Anda dapat '
      'meninjau kontrak, kegiatan, RKK (RAB/BoQ), Addendum, folder '
      'administrasi, Timeline & Histori, serta melihat dan mengekspor PDF '
      'Laporan Harian, Mingguan, dan Bulanan, sedangkan pembuatan, pengeditan, '
      'dan tanda tangan laporan dilakukan oleh Konsultan.',
    ),
    _FaqItem(
      'Bagaimana cara mengunduh Laporan Harian, Mingguan, atau Bulanan dalam format PDF?',
      'Buka menu Laporan Harian, Laporan Mingguan, atau Laporan Bulanan > '
      'pilih proyek/kegiatan dan periode terkait > buka dokumen pratinjau > '
      'klik tombol PDF atau Export PDF. Pada Laporan Mingguan tersedia pilihan '
      'Ringkasan Kegiatan Mingguan (Standar PU) atau Lembar Progress BoQ 14 '
      'Kolom (Landscape).',
    ),
  ];

  /// FAQ khusus peran Admin.
  static const List<_FaqItem> _faqAdmin = [
    _FaqItem(
      'Bagaimana menonaktifkan akun tanpa menghapusnya?',
      'Klik ikon Pensil biru (Edit Akun) pada kartu akun, lalu matikan sakelar '
      'Status Akun Aktif dan klik Simpan Perubahan. Akun akan menampilkan '
      'badge Nonaktif dan tidak dapat login, tetapi datanya tetap tersimpan di '
      'sistem.',
    ),
    _FaqItem(
      'Apakah Admin dapat mengubah Username, Email, atau Password akun pengguna?',
      'Username dan Email tidak dapat diubah setelah akun dibuat. Password '
      'juga tidak diubah dari halaman Admin — pengguna mengubah kata sandinya '
      'sendiri melalui menu Keamanan & Sandi di akun masing-masing.',
    ),
    _FaqItem(
      'Apa yang terjadi jika kolom Email Login dikosongkan saat menambah akun?',
      'Sistem secara otomatis membuatkan email internal berbasis username '
      'dengan format <username>@tatasakaconsultant.id.',
    ),
    _FaqItem(
      'Apa dampak menghapus akun melalui Dashboard Admin?',
      'Profil akun di Firestore akan dihapus sehingga akun langsung tidak '
      'dapat login lagi. Akun Admin yang sedang digunakan tidak dapat dihapus '
      'sendiri. Pada paket Firebase gratis, akun di Firebase Authentication '
      'dapat dihapus manual melalui Firebase Console > Authentication bila '
      'diperlukan.',
    ),
  ];

  // ─────────────────────────────────────────────────────────────────────────
  // KONFIGURASI KONTEN PER PERAN (dipakai mode 4 tab & mode single-role)
  // ─────────────────────────────────────────────────────────────────────────
  static const List<_RoleContent> _roleContents = [
    _RoleContent(
      'konsultan',
      'Konsultan',
      Icons.engineering_rounded,
      'Panduan Konsultan',
      'CV. Tata Saka Consultant — Konsultan Pengawas & Perencana. Kelola '
          'kontrak, kegiatan, RKK (RAB/BoQ) & addendum, susun laporan '
          'harian/mingguan/bulanan, serta pantau kronologi proyek.',
      _konsultanGuide,
      [..._faqKonsultan, ..._faqUmum],
    ),
    _RoleContent(
      'kontraktor',
      'Kontraktor',
      Icons.construction_rounded,
      'Panduan Kontraktor',
      'Penyedia Jasa / Kontraktor Pelaksana. Pantau kegiatan yang ditugaskan, '
          'tinjau RKK (RAB/BoQ), Addendum (CCO) & dokumen administrasi '
          '(mode lihat), serta kronologi proyek.',
      _kontraktorGuide,
      [..._faqKontraktor, ..._faqUmum],
    ),
    _RoleContent(
      'dinas',
      'Dinas',
      Icons.account_balance_rounded,
      'Panduan Dinas',
      'Pengawas Pemilik Pekerjaan (Owner Dinas). Pantau kontrak, kegiatan, '
          'RKK & addendum, serta tinjau dan ekspor PDF laporan harian, '
          'mingguan, dan bulanan instansi Anda (mode lihat).',
      _dinasGuide,
      [..._faqDinas, ..._faqUmum],
    ),
    _RoleContent(
      'admin',
      'Admin',
      Icons.admin_panel_settings_rounded,
      'Panduan Admin',
      'Manajemen Akun. Kelola seluruh akun pengguna Konsultan, Kontraktor, '
          'dan Dinas di Firebase Authentication & Firestore: tambah, edit, '
          'nonaktifkan, atau hapus akun.',
      _adminGuide,
      [..._faqAdmin, ..._faqUmum],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    // Mode single-role (dari sidebar/header sesuai peran login): tanpa tab.
    final single = _singleRoleContent;
    if (single != null) {
      return Scaffold(
        backgroundColor: colorScheme.surfaceContainerLowest,
        appBar: _buildAppBar(context),
        body: _buildRoleTab(
          context,
          icon: single.icon,
          title: single.title,
          subtitle: single.subtitle,
          sections: single.sections,
          faqs: single.faqs,
        ),
      );
    }

    // Mode default (halaman umum dari Landing Page): 4 tab peran.
    return DefaultTabController(
      length: _roleContents.length,
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainerLowest,
        appBar: _buildAppBar(
          context,
          bottom: TabBar(
            labelColor: colorScheme.primary,
            unselectedLabelColor: semantic.textSecondary,
            indicatorColor: colorScheme.primary,
            dividerColor: colorScheme.outline,
            indicatorWeight: 2.5,
            labelPadding: const EdgeInsets.symmetric(horizontal: 6),
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
            unselectedLabelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            tabs: [
              for (final c in _roleContents) Tab(text: c.tabLabel),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final c in _roleContents)
              _buildRoleTab(
                context,
                icon: c.icon,
                title: c.title,
                subtitle: c.subtitle,
                sections: c.sections,
                faqs: c.faqs,
              ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context,
      {PreferredSizeWidget? bottom}) {
    final colorScheme = context.colorScheme;

    return AppBar(
      backgroundColor: colorScheme.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: colorScheme.onSurface),
        onPressed: () {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            final router = GoRouter.maybeOf(context);
            if (router != null) {
              final path = GoRouterState.of(context).uri.path;
              if (path == '/panduan-umum') {
                router.go('/landing');
              } else if (path.startsWith('/admin')) {
                router.go('/admin');
              } else {
                goBackWithShellHistory(context, fallback: '/dashboard');
              }
            }
          }
        },
      ),
      title: Text(
        'Panduan & FAQ',
        style: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
      centerTitle: true,
      bottom: bottom ??
          PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(height: 1, color: colorScheme.outline),
          ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BUILDERS
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildRoleTab(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required List<_GuideSection> sections,
    required List<_FaqItem> faqs,
  }) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      children: [
        // ─── Kartu intro peran ───
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colorScheme.outline),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: semantic.accentContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: semantic.accent, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: semantic.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        _buildSectionLabel(context, 'LANGKAH PENGGUNAAN'),
        for (int i = 0; i < sections.length; i++) ...[
          _buildGuideCard(context, i + 1, sections[i]),
          const SizedBox(height: 12),
        ],

        const SizedBox(height: 8),
        _buildSectionLabel(context, 'PERTANYAAN YANG SERING DIAJUKAN (FAQ)'),
        _buildFaqCard(context, faqs),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSectionLabel(BuildContext context, String text) {
    final semantic = context.semantic;

    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10, top: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
          color: semantic.textSecondary,
        ),
      ),
    );
  }

  Widget _buildGuideCard(
    BuildContext context,
    int number,
    _GuideSection section,
  ) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outline),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: semantic.accentContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: semantic.accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  section.title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ..._buildSteps(context, section.steps),
        ],
      ),
    );
  }

  List<Widget> _buildSteps(BuildContext context, List<_GuideStep> steps) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;
    final widgets = <Widget>[];
    int no = 0;
    for (final step in steps) {
      if (step.isHeading) {
        no = 0;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              step.text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        );
      } else if (step.isSub) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 30, top: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    '•',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: semantic.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    step.text,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: semantic.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        no++;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 1),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: semantic.surfaceVariant,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$no',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    step.text,
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurface,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
    return widgets;
  }

  Widget _buildFaqCard(BuildContext context, List<_FaqItem> faqs) {
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    return Material(
      color: colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: colorScheme.outline.withValues(alpha: 0.5),
        ),
        child: Column(
          children: [
            for (final faq in faqs)
              ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                iconColor: colorScheme.primary,
                collapsedIconColor: semantic.textSecondary,
                title: Text(
                  faq.question,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      faq.answer,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: semantic.textSecondary,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
