<p align="center">
  <img src="assets/images/logoRev.png" alt="Logo CV. Tata Saka Consultant" width="140" />
</p>

<h1 align="center">SAKA-REP</h1>

<p align="center">
  <strong>CV. Tata Saka Consultant-Reporting System</strong><br />
  Sistem Manajemen Proyek, Pengarsipan Dokumen, dan Pelaporan Pengawasan Konstruksi Digital
</p>

## Tentang Sistem

**SAKA-REP** adalah aplikasi manajemen proyek dan pelaporan pengawasan konstruksi berbasis cloud untuk operasional **CV. Tata Saka Consultant**. Aplikasi ini dikembangkan menggunakan satu basis kode (*single codebase*) Flutter yang berjalan di platform **Web (PWA)** melalui Firebase Hosting serta **Android** melalui paket APK (`SAKA-REP.apk`).

Seluruh data kontrak, kegiatan, Rincian Kuantitas Kontrak (RKK/RAB/BoQ), Addendum, hingga laporan harian, mingguan, dan bulanan dikelola secara terpusat dan tersinkronisasi *real-time* menggunakan Google Firebase, dengan penyimpanan berkas dokumen dan media lapangan pada layanan *Object Storage* S3-compatible (Cloudeka/Sumopod).

## Tujuan

1. Menggantikan pencatatan laporan harian manual yang tersebar dan rentan ketidaksesuaian dengan pencatatan terpusat langsung dari lapangan.
2. Menyediakan akses cepat terhadap data progres fisik dan arsip administrasi proyek kapan pun dibutuhkan melalui web maupun perangkat Android.
3. Meningkatkan keterbacaan laporan dan transparansi progres proyek bagi instansi pemilik pekerjaan (Dinas) dan pelaksana konstruksi (Kontraktor).
4. Menyediakan rekam jejak kronologis aktivitas proyek (*audit trail*) serta dokumen pelaporan PDF terstandar yang akuntabel.

## Fitur Utama

- **Manajemen Kontrak dan Kegiatan**: Pengelolaan kontrak pengawasan dan perencanaan teknis (SPK, SPMK, nilai kontrak, tautan akun Dinas, struktur organisasi personel) serta paket kegiatan dan penugasan Kontraktor.
- **RKK (RAB/BoQ) dan Addendum (CCO)**: Penyusunan daftar divisi dan item mata pembayaran (termasuk templat 10 divisi standar pekerjaan jalan PU/Bina Marga maupun item kustom) beserta perhitungan otomatis Daftar Tambah Kurang dan pembaruan RKK aktif.
- **Pelaporan Berjenjang dan Ekspor PDF**:
  - **Laporan Harian (Buku Harian Standar)**: Pencatatan volume realisasi harian berbasis RKK aktif, lokasi/STA, material, peralatan, personel, kondisi cuaca, instruksi pengawas, dokumentasi foto lapangan, kanvas tanda tangan digital (*Signature Pad*), serta lampiran aspal/beton.
  - **Laporan Mingguan**: Agregasi otomatis realisasi harian ke tabel Progress BoQ 14 kolom, perhitungan realisasi fisik dan deviasi rencana, pengesahan multi-pihak, dan ekspor PDF.
  - **Laporan Bulanan**: Rekapitulasi otomatis per blok 4 minggu beserta bobot CCO, tanda tangan digital multi-pihak, pratinjau dokumen, dan ekspor PDF format A4 Landscape.
- **Pengarsipan Dokumen Administrasi**: Pengelolaan folder dan unggah berkas hingga 25 MB per file (`pdf`, `doc`, `docx`, `xls`, `xlsx`, `jpg`, `jpeg`, `png`, `zip`, `rar`) pada tingkat kontrak maupun kegiatan.
- **Dashboard Progres Real-Time**: Ringkasan statistik kontrak/kegiatan, persentase kemajuan fisik yang dihitung dinamis dari laporan harian terhadap RKK aktif, dan daftar aktivitas terkini.
- **Timeline dan Histori (*Audit Trail*)**: Pencatatan kronologis aktivitas proyek (aktor, peran, waktu, dan detail perubahan sebelum dan sesudah) dilengkapi pencarian, filter kegiatan/kategori, serta pemuatan bertahap (100 aktivitas per halaman).
- **Akun, Preferensi, dan Panduan**: Pengaturan profil, ubah kata sandi, pemilihan tema (Terang, Gelap, Mengikuti Sistem), dukungan dwibahasa (Bahasa Indonesia dan English), serta halaman Panduan dan FAQ per peran.

## Peran dan Hak Akses

| Peran | Hak Akses | Cakupan Utama |
| :--- | :--- | :--- |
| **Admin** | Manajemen Akun | Mengelola akun pengguna (tambah, edit, aktif/nonaktif, hapus profil) melalui Dashboard Admin tanpa akses modul operasional proyek. |
| **Konsultan** | *Full Access* | Mengelola penuh kontrak, kegiatan, RKK/BoQ, Addendum (CCO), dokumen administrasi, laporan harian/mingguan/bulanan, tanda tangan digital, ekspor PDF, dan seluruh Timeline. |
| **Kontraktor** | *View-Only* (Kegiatan Ditugaskan) | Memantau Dashboard progres kegiatan miliknya, detail kegiatan, RKK/BoQ, Daftar Tambah Kurang Addendum (termasuk ekspor PDF), folder administrasi non-laporan, dan Timeline terkait. |
| **Dinas** | *View-Only* (Kontrak Instansi) | Memantau Dashboard kontrak instansinya, detail kontrak dan kegiatan, RKK/BoQ, Addendum, dokumen administrasi, pratinjau dan unduh PDF laporan harian/mingguan/bulanan, serta Timeline terkait. |

## Teknologi dan Arsitektur

- **Frontend**: Flutter (Dart SDK `^3.13.3`), Material Design 3 responsif (breakpoint desktop `>= 900 px`), `provider`, `go_router`, `shared_preferences` (*local mirror* per akun dan mekanisme *retry*), `pdf`, dan `printing`.
- **Backend (BaaS)**: Firebase Authentication, Cloud Firestore (*real-time sync*), dan Firebase Hosting (deployment via GitHub Actions).
- **Object Storage**: Layanan S3-compatible Cloudeka/Sumopod dengan autentikasi permintaan AWS Signature Version 4 untuk foto, tanda tangan digital, dokumen administrasi, dan berkas `SAKA-REP.apk`.

## Struktur Direktori

```text
assets/
  images/
    logoRev.png        # Logo resmi CV. Tata Saka Consultant
    landing/           # Aset visual Landing Page dan Login
lib/
  core/                # Konstanta dan utilitas inti aplikasi
  models/              # Model data Kontrak, Kegiatan, RKK, Addendum, Laporan, Timeline
  providers/           # State management (UserProfileProvider, ContractProvider, TimelineProvider)
  router/              # Konfigurasi rute dan proteksi akses RBAC (go_router)
  screens/             # Antarmuka halaman Web dan Mobile
  services/            # Integrasi Firebase, Object Storage S3, PDF generator, dan downloader
  theme/               # Definisi tema Light Mode dan Dark Mode
  utils/               # Helper terjemahan, navigasi, dan validasi akses kontrak
  widgets/             # Komponen UI adaptif dan background arsitektural
test/                  # Unit test dan widget test
```


## Tim Pengembang

Disusun oleh **Kelompok Tumbas Maem** (Telkom University):

| NIM | Nama |
| :--- | :--- |
| `103122400007` | Putra Anugrah Pamungkas |
| `103122400013` | Ulung Putra Sadewo |
| `103122400014` | Aradea Satria Permana |
| `103122400022` | Muhammad Restu Aditya |
| `103122400032` | Jati Christanov Dite |

## Informasi Repositori

- Branch utama: `main`.
- Branch pengembangan: `putra`.
- Web (PWA) disajikan melalui Firebase Hosting.
