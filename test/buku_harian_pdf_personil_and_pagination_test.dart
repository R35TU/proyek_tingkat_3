import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/providers/contract_provider.dart';
import 'package:tata_saka_app/screens/detail_data_laporan_screen.dart';
import 'package:tata_saka_app/services/pdf_report_service.dart';
import 'package:tata_saka_app/utils/daily_report_personil_helper.dart';

/// Mengekstrak teks yang dirender pada setiap halaman PDF (urutan halaman 1..N)
/// langsung dari byte PDF yang dihasilkan oleh `package:pdf`.
List<String> extractPdfTextPerPage(Uint8List pdfBytes) {
  final raw = latin1.decode(pdfBytes);

  // 1. Indeks semua objek PDF: "<id> 0 obj ... endobj"
  final objRegex = RegExp(r'(\d+)\s+0\s+obj\b([\s\S]*?)endobj');
  final Map<int, String> objects = {};
  final Map<int, List<int>> objectRawOffsets = {};

  for (final m in objRegex.allMatches(raw)) {
    final id = int.parse(m.group(1)!);
    objects[id] = m.group(2)!;
    objectRawOffsets[id] = [m.start, m.end];
  }

  // 2. Temukan urutan halaman dari /Type /Pages (/Kids [...])
  final List<int> pageObjIds = [];
  void collectPagesFromTree(int pagesId) {
    final body = objects[pagesId];
    if (body == null) return;
    final kidsMatch = RegExp(r'/Kids\s*\[([^\]]*)\]').firstMatch(body);
    if (kidsMatch == null) return;
    for (final ref in RegExp(r'(\d+)\s+0\s+R').allMatches(kidsMatch.group(1)!)) {
      final childId = int.parse(ref.group(1)!);
      final childBody = objects[childId] ?? '';
      if (RegExp(r'/Type\s*/Pages\b').hasMatch(childBody)) {
        collectPagesFromTree(childId);
      } else if (RegExp(r'/Type\s*/Page\b').hasMatch(childBody)) {
        pageObjIds.add(childId);
      }
    }
  }

  // Cari root /Catalog -> /Pages
  int? rootPagesId;
  for (final entry in objects.entries) {
    if (RegExp(r'/Type\s*/Catalog\b').hasMatch(entry.value)) {
      final m = RegExp(r'/Pages\s+(\d+)\s+0\s+R').firstMatch(entry.value);
      if (m != null) {
        rootPagesId = int.parse(m.group(1)!);
        break;
      }
    }
  }
  if (rootPagesId != null) {
    collectPagesFromTree(rootPagesId);
  }
  if (pageObjIds.isEmpty) {
    for (final entry in objects.entries) {
      if (RegExp(r'/Type\s*/Page\b(?!s)').hasMatch(entry.value)) {
        pageObjIds.add(entry.key);
      }
    }
  }

  // 3. Dekode content stream tiap halaman dan ekstrak literal teks PDF
  String decodeStreamOfObject(int objId) {
    final bounds = objectRawOffsets[objId];
    if (bounds == null) return '';
    final sliceStr = raw.substring(bounds[0], bounds[1]);
    final streamIdx = sliceStr.indexOf('stream');
    final endStreamIdx = sliceStr.lastIndexOf('endstream');
    if (streamIdx == -1 || endStreamIdx == -1 || endStreamIdx <= streamIdx) {
      return '';
    }

    int dataStart = bounds[0] + streamIdx + 'stream'.length;
    if (dataStart < pdfBytes.length && pdfBytes[dataStart] == 0x0D) {
      dataStart++;
    }
    if (dataStart < pdfBytes.length && pdfBytes[dataStart] == 0x0A) {
      dataStart++;
    }
    int dataEnd = bounds[0] + endStreamIdx;
    while (dataEnd > dataStart &&
        (pdfBytes[dataEnd - 1] == 0x0A || pdfBytes[dataEnd - 1] == 0x0D)) {
      dataEnd--;
    }

    final streamBytes = pdfBytes.sublist(dataStart, dataEnd);
    final isFlate = sliceStr.contains('/FlateDecode');
    if (isFlate) {
      try {
        return latin1.decode(zlib.decode(streamBytes));
      } catch (_) {
        return latin1.decode(streamBytes);
      }
    }
    return latin1.decode(streamBytes);
  }

  String extractTextFromContentStream(String content) {
    final buffer = StringBuffer();
    int i = 0;
    while (i < content.length) {
      if (content.codeUnitAt(i) == 0x28 /* '(' */) {
        i++;
        int depth = 1;
        final textBuf = StringBuffer();
        while (i < content.length && depth > 0) {
          final ch = content[i];
          if (ch == r'\' && i + 1 < content.length) {
            final next = content[i + 1];
            if (next == 'n') {
              textBuf.write('\n');
            } else if (next == 'r') {
              textBuf.write('\r');
            } else if (next == 't') {
              textBuf.write('\t');
            } else {
              textBuf.write(next);
            }
            i += 2;
          } else if (ch == '(') {
            depth++;
            textBuf.write(ch);
            i++;
          } else if (ch == ')') {
            depth--;
            if (depth > 0) textBuf.write(ch);
            i++;
          } else {
            textBuf.write(ch);
            i++;
          }
        }
        // Cek apakah diikuti operator Tj atau berada di dalam array TJ
        final lookaheadEnd =
            (i + 16 < content.length) ? i + 16 : content.length;
        final lookahead = content.substring(i, lookaheadEnd);
        if (lookahead.contains('Tj') ||
            lookahead.contains('TJ') ||
            lookahead.contains('(')) {
          final extracted = textBuf.toString();
          if (extracted.isNotEmpty) {
            if (buffer.isNotEmpty) buffer.write(' ');
            buffer.write(extracted);
          }
        }
      } else {
        i++;
      }
    }
    return buffer.toString();
  }

  final List<String> pagesText = [];
  for (final pageId in pageObjIds) {
    final pageBody = objects[pageId] ?? '';
    final List<int> contentIds = [];

    final singleMatch =
        RegExp(r'/Contents\s+(\d+)\s+0\s+R').firstMatch(pageBody);
    if (singleMatch != null) {
      contentIds.add(int.parse(singleMatch.group(1)!));
    } else {
      final arrayMatch =
          RegExp(r'/Contents\s*\[([^\]]*)\]').firstMatch(pageBody);
      if (arrayMatch != null) {
        for (final ref
            in RegExp(r'(\d+)\s+0\s+R').allMatches(arrayMatch.group(1)!)) {
          contentIds.add(int.parse(ref.group(1)!));
        }
      }
    }

    final pageBuffer = StringBuffer();
    for (final cid in contentIds) {
      final decoded = decodeStreamOfObject(cid);
      final normalized = extractTextFromContentStream(decoded)
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      pageBuffer.writeln(normalized);
    }
    pagesText.add(pageBuffer.toString().trim());
  }

  return pagesText;
}

void main() {
  const kegiatanNama =
      'Pemeliharaan Berkala Jalan Kutasari-Beji (Lanjutan), Bojongsari-Kutasari (Lanjutan), Bojongsari-Walik (Lanjutan) (Konsolidasi)';
  const kegiatanLokasi =
      'Ruas Jalan Kutasari - Beji, Ruas Jalan Bojongsari-Kutasari, Ruas Jalan Bojongsari-Walik';
  const kegiatanDana = 'APBD PERUBAHAN';
  const kontraktor = 'CV. LANGGENG JAYA';
  const konsultan = 'CV. TATA SAKA CONSULTANT';

  // Data acuan Skenario 1 (Screenshot 9 Desember — tanpa personel)
  Map<String, dynamic> buildScenario1Report9Des() => {
        'id': 'lap-2026-12-09',
        'tanggal': '2026-12-09',
        'tanggalFormatted': 'Rabu, 09 Desember 2026',
        'lokasi': kegiatanLokasi,
        'sumberDana': kegiatanDana,
        'kontraktor': kontraktor,
        'pekerjaanList': [
          {
            'no': '1',
            'jenis': 'Perbaikan AC-BC',
            'volume': '',
            'lokasi': 'Ruas Jalan Bojongsari - Kutasari',
            'materials': <Map<String, dynamic>>[],
            'peralatans': <Map<String, dynamic>>[],
            'personils': <Map<String, dynamic>>[],
          },
        ],
        'materialList': <Map<String, dynamic>>[],
        'peralatanList': <Map<String, dynamic>>[],
        'personilList': <Map<String, dynamic>>[],
        'cuacaKejadianList': <Map<String, dynamic>>[],
        'instruksiKonsultan': '',
        'ttdPengawasList': [
          {'nama': 'Rizal Prastomo, S.T.', 'jabatan': 'Inspektor', 'signature': ''},
        ],
      };

  // Data acuan Skenario 2 (Screenshot 8 Desember — cacah berformat "X orang")
  Map<String, dynamic> buildScenario2Report8Des() => {
        'id': 'lap-2026-12-08',
        'tanggal': '2026-12-08',
        'tanggalFormatted': 'Selasa, 08 Desember 2026',
        'lokasi': kegiatanLokasi,
        'sumberDana': kegiatanDana,
        'kontraktor': kontraktor,
        'pekerjaanList': [
          {
            'no': '1',
            'jenis': 'Perbaikan AC-BC',
            'volume': '',
            'lokasi': 'Ruas Bojongsari-Kutasari',
            'materials': <Map<String, dynamic>>[],
            'peralatans': <Map<String, dynamic>>[],
            'personils': [
              {
                'role': 'SE dan Inspektor',
                'cacah': '4 orang',
                'lokasi': 'Ruas Bojongsari-Kutasari',
              },
              {
                'role': 'pelaksana dan mandor',
                'cacah': '2 orang',
                'lokasi': 'Ruas Bojongsari-Kutasari',
              },
              {
                'role': 'petugas K3',
                'cacah': '1 orang',
                'lokasi': 'Ruas Bojongsari-Kutasari',
              },
              {
                'role': 'Driver dan Operator',
                'cacah': '5 orang',
                'lokasi': 'Ruas Bojongsari-Kutasari',
              },
              {
                'role': 'pekerja proyek',
                'cacah': '5 orang',
                'lokasi': 'Ruas Bojongsari-Kutasari',
              },
            ],
          },
        ],
        'cuacaKejadianList': [
          {
            'cuaca': 'cerah',
            'jenisKejadian': '-',
            'jam': 'sampai jam 11.30',
            'lokasi': 'ruas jalan Bojongsari-Kutasari dan sekitar',
            'tanggungJawab': 'Tidak',
            'akibat': '',
          },
          {
            'cuaca': 'mendung',
            'jenisKejadian': '-',
            'jam': '11.30-12.22',
            'lokasi': 'area ruas Bojongsari-Kutasari dan sekitarnya',
            'tanggungJawab': 'Tidak',
            'akibat': '',
          },
          {
            'cuaca': 'Hujan lebat',
            'jenisKejadian': '-',
            'jam': '12.22 - 14.28',
            'lokasi': 'Ruas Bojongsari-Kutasari dan area sekitarnya',
            'tanggungJawab': 'Tidak',
            'akibat': '',
          },
          {
            'cuaca': 'berawan',
            'jenisKejadian': '-',
            'jam': '14.28 - 15.10',
            'lokasi': '',
            'tanggungJawab': 'Tidak',
            'akibat': '',
          },
          {
            'cuaca': 'gerimis',
            'jenisKejadian': '-',
            'jam': '15.10 -',
            'lokasi': '',
            'tanggungJawab': 'Tidak',
            'akibat': '',
          },
        ],
        'instruksiKonsultan': '',
        'ttdPengawasList': [
          {'nama': 'Rizal Prastomo, S.T.', 'jabatan': 'Inspektor', 'signature': ''},
        ],
      };

  // Data acuan Skenario 3 (Screenshot 4 Desember — 16 pekerjaan + cacah "4" + pagination F)
  Map<String, dynamic> buildScenario3Report4Des() {
    final List<Map<String, dynamic>> pekerjaan16 = [
      {
        'no': '1',
        'jenis': 'Laston Lapis Aus (AC-WC) ( tumbukan 50x2)',
        'volume': '111,94',
        'lokasi': 'Ruas Jalan Kutasari - Beji',
        'materials': [
          {
            'jenis': 'aspal beton AC-WC',
            'volume': '',
            'lokasiAwal': 'AMP SAMBAS WIJAYA',
            'lokasiTujuan': 'STA 0+705',
          },
        ],
        'peralatans': <Map<String, dynamic>>[],
        'personils': [
          {
            'role': 'Pengawas Pekerjaan',
            'cacah': '4',
            'lokasi': 'Ruas Jalan Kutasari - Beji',
          },
        ],
      },
      {
        'no': '2',
        'jenis': 'Lapis Perekat - Aspal Cair/Emulsi',
        'volume': '310.415',
        'lokasi': kegiatanLokasi,
        'materials': [
          {
            'jenis': 'aspal emulsi',
            'volume': '187,4 liter',
            'lokasiAwal': 'AMP Sambas',
            'lokasiTujuan': '',
          },
        ],
        'peralatans': [
          {
            'jenis': 'aspal sprayer',
            'cacahAktif': '1',
            'jumlah': '1',
          },
        ],
        'personils': <Map<String, dynamic>>[],
      },
      {
        'no': '3',
        'jenis': 'Aspal Pen. 60/70',
        'volume': '6380.58',
        'lokasi': kegiatanLokasi,
        'materials': <Map<String, dynamic>>[],
        'peralatans': <Map<String, dynamic>>[],
        'personils': <Map<String, dynamic>>[],
      },
      for (int i = 4; i <= 13; i++)
        {
          'no': '$i',
          'jenis': 'Item Pekerjaan Pemeliharaan Jalan #$i',
          'volume': '${i * 10}',
          'lokasi': kegiatanLokasi,
          'materials': <Map<String, dynamic>>[],
          'peralatans': <Map<String, dynamic>>[],
          'personils': <Map<String, dynamic>>[],
        },
      {
        'no': '14',
        'jenis': 'Rambu Peringatan',
        'volume': '5',
        'lokasi': kegiatanLokasi,
        'materials': <Map<String, dynamic>>[],
        'peralatans': <Map<String, dynamic>>[],
        'personils': <Map<String, dynamic>>[],
      },
      {
        'no': '15',
        'jenis': 'Bendera K3',
        'volume': '3',
        'lokasi': kegiatanLokasi,
        'materials': <Map<String, dynamic>>[],
        'peralatans': <Map<String, dynamic>>[],
        'personils': <Map<String, dynamic>>[],
      },
      {
        'no': '16',
        'jenis': 'Pembuatan Kartu Identitas Pekerja (KIP)',
        'volume': '13',
        'lokasi': kegiatanLokasi,
        'materials': <Map<String, dynamic>>[],
        'peralatans': <Map<String, dynamic>>[],
        'personils': <Map<String, dynamic>>[],
      },
    ];

    return {
      'id': 'lap-2026-12-04',
      'tanggal': '2026-12-04',
      'tanggalFormatted': 'Jumat, 04 Desember 2026',
      'lokasi': kegiatanLokasi,
      'sumberDana': kegiatanDana,
      'kontraktor': kontraktor,
      'pekerjaanList': pekerjaan16,
      'cuacaKejadianList': [
        {
          'cuaca': 'Cerah',
          'jenisKejadian': 'Nihil',
          'jam': '08:00 - 17:00',
          'lokasi': kegiatanLokasi,
          'tanggungJawab': 'Tidak',
          'akibat': '-',
        },
      ],
      'instruksiKonsultan':
          'Pastikan ketebalan hamparan AC-WC dan kelengkapan rambu K3 terjaga.',
      'ttdPengawasList': [
        {'nama': 'Rizal Prastomo, S.T.', 'jabatan': 'Inspektor', 'signature': ''},
      ],
    };
  }

  group('1. Unit Test Parsing & Agregasi Personel (DailyReportPersonilHelper)',
      () {
    test('Parsing berbagai format cacah tanpa pernah fallback ke 1', () {
      expect(ParsedPersonilCacah.parse('4 orang').numericValue, 4);
      expect(ParsedPersonilCacah.parse('4 orang').unit, 'orang');
      expect(ParsedPersonilCacah.parse('4 orang').formatSingle(), '4 orang');

      expect(ParsedPersonilCacah.parse('4').numericValue, 4);
      expect(ParsedPersonilCacah.parse('4').formatSingle(), '4');

      expect(ParsedPersonilCacah.parse(5).numericValue, 5);
      expect(ParsedPersonilCacah.parse(5).formatSingle(), '5');

      expect(ParsedPersonilCacah.parse('0 orang').numericValue, 0);
      expect(ParsedPersonilCacah.parse('0 orang').formatSingle(), '0 orang');

      // Kosong / null / '-' harus tetap '-' dan TIDAK menjadi 1
      expect(ParsedPersonilCacah.parse('').formatSingle(), '-');
      expect(ParsedPersonilCacah.parse(null).formatSingle(), '-');
      expect(ParsedPersonilCacah.parse('-').formatSingle(), '-');

      // Teks non-numerik tidak boleh diubah menjadi 1 atau dipotong salah
      expect(ParsedPersonilCacah.parse('3-4 orang').numericValue, isNull);
      expect(ParsedPersonilCacah.parse('3-4 orang').formatSingle(), '3-4 orang');
      expect(ParsedPersonilCacah.parse('Sesuai shift').formatSingle(),
          'Sesuai shift');
    });

    test('Agregasi personel antar pekerjaan menjumlahkan cacah dan menggabungkan lokasi unik',
        () {
      final normalized = DailyReportPersonilHelper.normalizePekerjaanList(
        report: {
          'pekerjaanList': [
            {
              'jenis': 'Pekerjaan A',
              'lokasi': 'STA 0+000',
              'personils': [
                {'role': 'Pekerja Proyek', 'cacah': '4 orang', 'lokasi': 'STA 0+000'},
                {'role': 'Mandor', 'cacah': '', 'lokasi': 'STA 0+000'},
              ],
            },
            {
              'jenis': 'Pekerjaan B',
              'lokasi': 'STA 0+500',
              'personils': [
                {'role': 'pekerja proyek', 'cacah': '3 orang', 'lokasi': 'STA 0+500'},
                {'role': 'Operator', 'cacah': '2', 'lokasi': 'STA 0+500'},
              ],
            },
          ],
        },
      );

      final recap = DailyReportPersonilHelper.buildRecapRows(
        normalizedPekerjaanList: normalized,
      );

      expect(recap, [
        ['1', 'Pekerja Proyek', '7 orang', 'STA 0+000, STA 0+500'],
        ['2', 'Mandor', '-', 'STA 0+000'],
        ['3', 'Operator', '2', 'STA 0+500'],
      ]);
    });

    test('Backward compatibility: membaca root personilList jika data lama tanpa nested personils',
        () {
      final legacyReport = {
        'pekerjaanList': [
          {'jenis': 'Pasangan Batu', 'volume': '20 m3', 'lokasi': 'STA 0+100'},
        ],
        'personilList': [
          {
            'pekerjaanIndex': '1',
            'role': 'Pelaksana Lapangan',
            'cacah': '2 Orang',
            'lokasi': 'STA 0+100',
          },
        ],
      };

      final normalized = DailyReportPersonilHelper.normalizePekerjaanList(
        report: legacyReport,
      );
      final recap = DailyReportPersonilHelper.buildRecapRows(
        normalizedPekerjaanList: normalized,
      );

      expect(recap, [
        ['1', 'Pelaksana Lapangan', '2 Orang', 'STA 0+100'],
      ]);
    });
  });

  group('2. Skenario 1 — Laporan 9 Desember Tanpa Personel', () {
    test('PDF tidak menampilkan personel default maupun lokasi personel otomatis',
        () async {
      final report = buildScenario1Report9Des();
      final normalized =
          DailyReportPersonilHelper.normalizePekerjaanList(report: report);

      expect(
        DailyReportPersonilHelper.buildRecapRows(
            normalizedPekerjaanList: normalized),
        equals([
          ['-', '-', '-', '-']
        ]),
      );
      expect(
        DailyReportPersonilHelper.buildDetailRowsForPekerjaan(normalized.first),
        equals([
          ['-', '-', '-', '-']
        ]),
      );

      final pdfBytes = await PdfReportService.generateLaporanHarianPdf(
        report: report,
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      expect(String.fromCharCodes(pdfBytes.sublist(0, 5)), '%PDF-');
      final pages = extractPdfTextPerPage(pdfBytes);
      expect(pages.length, greaterThanOrEqualTo(2));

      final fullText = pages.join('\n');
      for (final forbiddenDefault in const [
        'Pengawas DPU',
        'Konsultan Pengawas',
        'Pelaksana',
        'Logistik',
        'Kepala Tukang',
        'Tukang',
        'Personil proyek umum / terpadu',
      ]) {
        expect(
          fullText.contains(forbiddenDefault),
          isFalse,
          reason:
              'Personel default "$forbiddenDefault" tidak boleh muncul pada laporan tanpa personel',
        );
      }
      // Gunakan word-boundary agar tidak salah cocok dengan "Pekerjaan"
      expect(
        RegExp(r'\bPekerja\b').hasMatch(fullText),
        isFalse,
        reason:
            'Personel default "Pekerja" tidak boleh muncul pada laporan tanpa personel',
      );

      // Bagian F dan tanda tangan harus utuh pada satu halaman di Rekap Utama
      final recapPages = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - CATATAN HARIAN'))
          .toList();
      expect(recapPages, isNotEmpty);
      final recapSectionFPage = recapPages.firstWhere(
        (p) => p.contains('F. INSTRUKSI DAN SARAN-SARAN'),
      );
      expect(recapSectionFPage, contains('Uraian dan Saran - Saran'));
      expect(recapSectionFPage, contains('Konsultan Supervisi'));
      expect(recapSectionFPage, contains('Rizal Prastomo, S.T.'));
    });
  });

  group('3. Skenario 2 — Laporan 8 Desember (Cacah per pekerjaan sama di Rekap & Rincian)',
      () {
    test('Cacah personel tidak berubah menjadi 1 pada Rekap Utama PDF',
        () async {
      final report = buildScenario2Report8Des();
      final normalized =
          DailyReportPersonilHelper.normalizePekerjaanList(report: report);

      final recapRows = DailyReportPersonilHelper.buildRecapRows(
        normalizedPekerjaanList: normalized,
      );
      final detailRows = DailyReportPersonilHelper.buildDetailRowsForPekerjaan(
        normalized.first,
      );

      // Rekap dan rincian harus 100% identik
      expect(recapRows, equals(detailRows));
      expect(recapRows, [
        ['1', 'SE dan Inspektor', '4 orang', 'Ruas Bojongsari-Kutasari'],
        ['2', 'pelaksana dan mandor', '2 orang', 'Ruas Bojongsari-Kutasari'],
        ['3', 'petugas K3', '1 orang', 'Ruas Bojongsari-Kutasari'],
        ['4', 'Driver dan Operator', '5 orang', 'Ruas Bojongsari-Kutasari'],
        ['5', 'pekerja proyek', '5 orang', 'Ruas Bojongsari-Kutasari'],
      ]);

      final pdfBytes = await PdfReportService.generateLaporanHarianPdf(
        report: report,
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      final pages = extractPdfTextPerPage(pdfBytes);
      final recapText = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - CATATAN HARIAN'))
          .join('\n');
      final detailText = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - RINCIAN OPERASIONAL'))
          .join('\n');

      for (final expected in const [
        'SE dan Inspektor',
        '4 orang',
        'pelaksana dan mandor',
        '2 orang',
        'petugas K3',
        '1 orang',
        'Driver dan Operator',
        '5 orang',
        'pekerja proyek',
      ]) {
        expect(recapText, contains(expected),
            reason: 'Rekap utama harus memuat "$expected"');
        expect(detailText, contains(expected),
            reason: 'Rincian operasional harus memuat "$expected"');
      }

      // Pastikan '5 orang' muncul 2 kali pada Rekap Utama (Driver dan Operator + pekerja proyek)
      expect(RegExp(r'5 orang').allMatches(recapText).length, equals(2));

      // Bagian F pada Rincian Operasional (yang di screenshot 3 sempat terpotong)
      // harus berada utuh bersama tabel dan tanda tangannya pada satu halaman.
      final detailPages = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - RINCIAN OPERASIONAL'))
          .toList();
      final detailSectionFPage = detailPages.firstWhere(
        (p) => p.contains('F. INSTRUKSI DAN SARAN-SARAN'),
      );
      expect(detailSectionFPage, contains('Uraian dan Saran - Saran'));
      expect(detailSectionFPage, contains('Konsultan Supervisi'));
      expect(detailSectionFPage, contains('Rizal Prastomo, S.T.'));
      expect(detailSectionFPage, contains('Inspektor'));
    });
  });

  group('4. Skenario 3 — Laporan 4 Desember (Rekap = Rincian & Bagian F tidak terpotong)',
      () {
    test('Personel tetap sesuai dan Bagian F pindah halaman secara utuh dengan seluruh 16 pekerjaan',
        () async {
      final report = buildScenario3Report4Des();
      final pdfBytes = await PdfReportService.generateLaporanHarianPdf(
        report: report,
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      final pages = extractPdfTextPerPage(pdfBytes);
      final recapPages = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - CATATAN HARIAN'))
          .toList();
      final detailPages = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - RINCIAN OPERASIONAL'))
          .toList();

      // Rekap utama 16 pekerjaan + lokasi panjang harus otomatis berpindah halaman (>1 halaman)
      expect(recapPages.length, greaterThanOrEqualTo(2),
          reason:
              'Laporan 4 Desember dengan 16 pekerjaan harus terpaginasi ke lebih dari 1 halaman rekap');

      // Seluruh 16 item pekerjaan tetap tampil di Rekap Utama setelah pagination
      final recapAllText = recapPages.join('\n');
      expect(recapAllText, contains('Laston Lapis Aus (AC-WC)'));
      expect(recapAllText, contains('Rambu Peringatan'));
      expect(recapAllText, contains('Bendera K3'));
      expect(recapAllText, contains('Pembuatan Kartu Identitas Pekerja (KIP)'));

      // Rekap & rincian personel konsisten ('Pengawas Pekerjaan', cacah '4')
      expect(recapAllText, contains('Pengawas Pekerjaan'));
      expect(recapAllText, contains('Ruas Jalan Kutasari - Beji'));

      final detailAllText = detailPages.join('\n');
      expect(detailAllText, contains('Pengawas Pekerjaan'));
      expect(detailAllText, isNot(contains('Personil proyek umum / terpadu')));

      // Bagian F pada Rekap Utama HARUS berada utuh dalam satu halaman
      // (label F, header tabel, uraian, dan area tanda tangan pada halaman yang sama)
      final recapFPage = recapPages.firstWhere(
        (p) => p.contains('F. INSTRUKSI DAN SARAN-SARAN'),
      );
      expect(recapFPage, contains('Uraian dan Saran - Saran'));
      expect(recapFPage, contains('Konsultan Supervisi'));
      expect(recapFPage, contains('Pastikan ketebalan hamparan AC-WC'));
      expect(recapFPage, contains('Rizal Prastomo, S.T.'));
      expect(recapFPage, contains('Inspektor'));

      // Nomor halaman footer dinamis akurat untuk semua halaman dokumen
      for (int i = 0; i < pages.length; i++) {
        expect(
          pages[i],
          contains('Halaman ${i + 1} dari ${pages.length}'),
          reason: 'Footer halaman ${i + 1} harus mencocokkan total halaman sebenarnya',
        );
      }
    });
  });

  group('5. Isolasi State Antar Laporan', () {
    test('Data personel dari laporan sebelumnya tidak ikut terbawa ke laporan lain',
        () async {
      // Generate laporan dengan 5 personel terlebih dahulu
      await PdfReportService.generateLaporanHarianPdf(
        report: buildScenario2Report8Des(),
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      // Segera generate laporan tanpa personel
      final emptyReportBytes = await PdfReportService.generateLaporanHarianPdf(
        report: buildScenario1Report9Des(),
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      final emptyText = extractPdfTextPerPage(emptyReportBytes).join('\n');
      expect(emptyText, isNot(contains('SE dan Inspektor')));
      expect(emptyText, isNot(contains('Driver dan Operator')));
      expect(emptyText, isNot(contains('pekerja proyek')));
      expect(emptyText, isNot(contains('Pengawas DPU')));

      // Segera generate laporan 4 Desember
      final report4Bytes = await PdfReportService.generateLaporanHarianPdf(
        report: buildScenario3Report4Des(),
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      final text4 = extractPdfTextPerPage(report4Bytes).join('\n');
      expect(text4, contains('Pengawas Pekerjaan'));
      expect(text4, isNot(contains('SE dan Inspektor')));
      expect(text4, isNot(contains('Driver dan Operator')));
    });
  });

  group('6. Stress Test Pagination Banyak Data (Rekap & Rincian Operasional)',
      () {
    test('PDF dengan banyak data di A, B, C, D, E terpaginasi penuh tanpa kehilangan data & Bagian F utuh',
        () async {
      final List<Map<String, dynamic>> heavyPekerjaan = List.generate(25, (i) {
        final idx = i + 1;
        return {
          'no': '$idx',
          'jenis': 'Pekerjaan Konstruksi Berat #$idx',
          'volume': '${idx * 12.5} m3',
          'lokasi': 'STA 0+${(idx * 50).toString().padLeft(3, '0')}',
          'materials': idx <= 22
              ? [
                  {
                    'jenis': 'Material Uji #$idx',
                    'volume': '$idx ton',
                    'lokasiAwal': 'Quarry #$idx',
                    'lokasiTujuan': 'STA 0+${idx * 50}',
                  },
                ]
              : <Map<String, dynamic>>[],
          'peralatans': idx <= 18
              ? [
                  {
                    'jenis': 'Alat Berat Uji #$idx',
                    'cacahAktif': '1',
                    'jumlah': '1',
                  },
                ]
              : <Map<String, dynamic>>[],
          'personils': idx <= 18
              ? [
                  {
                    'role': 'Personil Khusus #$idx',
                    'cacah': '${(idx % 5) + 2} orang',
                    'lokasi': 'Zona #$idx',
                  },
                ]
              : <Map<String, dynamic>>[],
        };
      });

      final List<Map<String, dynamic>> heavyCuaca = List.generate(20, (i) {
        final idx = i + 1;
        return {
          'cuaca': 'Cuaca Uji #$idx',
          'jenisKejadian': 'Kejadian #$idx',
          'jam': '08:${(idx % 60).toString().padLeft(2, '0')}',
          'lokasi': 'Lokasi Cuaca #$idx',
          'tanggungJawab': 'Tidak',
          'akibat': 'Catatan Cuaca #$idx',
        };
      });

      final heavyReport = {
        'id': 'lap-heavy-pagination',
        'tanggal': '2026-12-10',
        'tanggalFormatted': 'Kamis, 10 Desember 2026',
        'lokasi': kegiatanLokasi,
        'sumberDana': kegiatanDana,
        'kontraktor': kontraktor,
        'pekerjaanList': heavyPekerjaan,
        'cuacaKejadianList': heavyCuaca,
        'instruksiKonsultan':
            'Instruksi verifikasi pagination lengkap agar seluruh data tampil tanpa terpotong.',
        'ttdPengawasList': [
          {'nama': 'Ir. Pengawas Pertama', 'jabatan': 'Site Engineer', 'signature': ''},
          {'nama': 'Budi Santoso, S.T.', 'jabatan': 'Inspektor', 'signature': ''},
        ],
      };

      final pdfBytes = await PdfReportService.generateLaporanHarianPdf(
        report: heavyReport,
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      final pages = extractPdfTextPerPage(pdfBytes);
      final recapPages = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - CATATAN HARIAN'))
          .toList();
      final detailPages = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - RINCIAN OPERASIONAL'))
          .toList();

      expect(recapPages.length, greaterThanOrEqualTo(2));
      expect(detailPages.length, greaterThanOrEqualTo(3));

      final recapText = recapPages.join('\n');
      final detailText = detailPages.join('\n');

      // Pastikan TIDAK ADA data yang hilang pada Rekap maupun Rincian
      for (int i = 1; i <= 25; i++) {
        expect(recapText, contains('Pekerjaan Konstruksi Berat #$i'));
        expect(detailText, contains('Pekerjaan Konstruksi Berat #$i'));
      }
      for (int i = 1; i <= 22; i++) {
        expect(recapText, contains('Material Uji #$i'));
        expect(detailText, contains('Material Uji #$i'));
      }
      for (int i = 1; i <= 18; i++) {
        expect(recapText, contains('Alat Berat Uji #$i'));
        expect(detailText, contains('Alat Berat Uji #$i'));
        expect(recapText, contains('Personil Khusus #$i'));
        expect(detailText, contains('Personil Khusus #$i'));
      }
      for (int i = 1; i <= 20; i++) {
        expect(recapText, contains('Cuaca Uji #$i'));
        expect(detailText, contains('Cuaca Uji #$i'));
      }

      // Bagian F beserta header tabel & kedua tanda tangan harus utuh di satu halaman
      for (final sectionPages in [recapPages, detailPages]) {
        final fPage = sectionPages.firstWhere(
          (p) => p.contains('F. INSTRUKSI DAN SARAN-SARAN'),
        );
        expect(fPage, contains('Uraian dan Saran - Saran'));
        expect(fPage, contains('Ir. Pengawas Pertama'));
        expect(fPage, contains('Budi Santoso, S.T.'));
      }

      // Footer halaman akurat dari 1..N
      for (int i = 0; i < pages.length; i++) {
        expect(pages[i], contains('Halaman ${i + 1} dari ${pages.length}'));
      }
    });

    test('Satu item pekerjaan dengan 55 material & 45 personel tetap terpaginasi mulus di Rekap & Rincian',
        () async {
      final singleHugeItemReport = {
        'id': 'lap-single-huge-item',
        'tanggal': '2026-12-11',
        'tanggalFormatted': 'Jumat, 11 Desember 2026',
        'lokasi': kegiatanLokasi,
        'sumberDana': kegiatanDana,
        'kontraktor': kontraktor,
        'pekerjaanList': [
          {
            'no': '1',
            'jenis': 'Pengaspalan Utama Skala Besar',
            'volume': '500 ton',
            'lokasi': 'STA 0+000 - 2+000',
            'materials': List.generate(
              55,
              (i) => {
                'jenis': 'MatBesar #${i + 1}',
                'volume': '${i + 1} ton',
                'lokasiAwal': 'AMP Utama Purbalingga',
                'lokasiTujuan': 'STA 0+${((i + 1) * 20).toString().padLeft(3, '0')}',
              },
            ),
            'peralatans': <Map<String, dynamic>>[],
            'personils': List.generate(
              45,
              (i) => {
                'role': 'Tim Lapangan #${i + 1}',
                'cacah': '${(i % 4) + 2} orang',
                'lokasi': 'Sektor Lapangan ${i + 1}',
              },
            ),
          },
        ],
        'cuacaKejadianList': <Map<String, dynamic>>[],
        'instruksiKonsultan': 'Verifikasi item pekerjaan besar tetap aman lintas halaman.',
        'ttdPengawasList': [
          {'nama': 'Rizal Prastomo, S.T.', 'jabatan': 'Inspektor', 'signature': ''},
        ],
      };

      final pdfBytes = await PdfReportService.generateLaporanHarianPdf(
        report: singleHugeItemReport,
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      final pages = extractPdfTextPerPage(pdfBytes);
      final recapPages = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - CATATAN HARIAN'))
          .toList();
      final detailPages = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - RINCIAN OPERASIONAL'))
          .toList();

      expect(recapPages.length, greaterThanOrEqualTo(2));
      expect(detailPages.length, greaterThanOrEqualTo(2));

      final recapText = recapPages.join('\n');
      final detailText = detailPages.join('\n');
      expect(recapText, contains('MatBesar #1'));
      expect(recapText, contains('MatBesar #55'));
      expect(recapText, contains('Tim Lapangan #1'));
      expect(recapText, contains('Tim Lapangan #45'));
      expect(detailText, contains('MatBesar #1'));
      expect(detailText, contains('MatBesar #55'));
      expect(detailText, contains('Tim Lapangan #1'));
      expect(detailText, contains('Tim Lapangan #45'));

      // Bagian F utuh pada satu halaman baik di Rekap maupun Rincian
      for (final group in [recapPages, detailPages]) {
        final fPage =
            group.firstWhere((p) => p.contains('F. INSTRUKSI DAN SARAN-SARAN'));
        expect(fPage, contains('Uraian dan Saran - Saran'));
        expect(fPage, contains('Rizal Prastomo, S.T.'));
      }
    });

    test('Instruksi Bagian F super panjang (>2000 karakter) tetap terpaginasi aman tanpa crash',
        () async {
      final longInstruction = List.generate(
        10,
        (i) =>
            'Paragraf instruksi pengawasan ke-${i + 1}: pastikan kualitas material, ketebalan hamparan, pemadatan bertahap, serta kelengkapan keselamatan kerja di sepanjang ruas terpenuhi sesuai spesifikasi teknis kontrak.',
      ).join('\n');
      expect(longInstruction.length, greaterThan(1800));

      final report = buildScenario2Report8Des()
        ..['instruksiKonsultan'] = longInstruction;

      final pdfBytes = await PdfReportService.generateLaporanHarianPdf(
        report: report,
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      final pages = extractPdfTextPerPage(pdfBytes);
      final fullText = pages.join('\n');
      expect(fullText, contains('Paragraf instruksi pengawasan ke-1:'));
      expect(fullText, contains('Paragraf instruksi pengawasan ke-10:'));
      expect(fullText, contains('Rizal Prastomo, S.T.'));
    });

    test('Agregasi multi-pekerjaan dengan role sama tampil konsisten di PDF Rekap dan Rincian',
        () async {
      final multiJobReport = {
        'id': 'lap-multi-job-personil',
        'tanggal': '2026-12-12',
        'tanggalFormatted': 'Sabtu, 12 Desember 2026',
        'lokasi': kegiatanLokasi,
        'sumberDana': kegiatanDana,
        'kontraktor': kontraktor,
        'pekerjaanList': [
          {
            'no': '1',
            'jenis': 'Pekerjaan AC-WC',
            'volume': '50 ton',
            'lokasi': 'STA 0+100',
            'materials': <Map<String, dynamic>>[],
            'peralatans': <Map<String, dynamic>>[],
            'personils': [
              {'role': 'Pekerja Proyek', 'cacah': '4 orang', 'lokasi': 'STA 0+100'},
              {'role': 'Mandor', 'cacah': '2 orang', 'lokasi': 'STA 0+100'},
            ],
          },
          {
            'no': '2',
            'jenis': 'Pekerjaan AC-BC',
            'volume': '40 ton',
            'lokasi': 'STA 0+500',
            'materials': <Map<String, dynamic>>[],
            'peralatans': <Map<String, dynamic>>[],
            'personils': [
              {'role': 'pekerja proyek', 'cacah': '3 orang', 'lokasi': 'STA 0+500'},
            ],
          },
        ],
        'cuacaKejadianList': <Map<String, dynamic>>[],
        'instruksiKonsultan': 'Pertahankan kualitas pemadatan.',
        'ttdPengawasList': [
          {'nama': 'Rizal Prastomo, S.T.', 'jabatan': 'Inspektor', 'signature': ''},
        ],
      };

      final pdfBytes = await PdfReportService.generateLaporanHarianPdf(
        report: multiJobReport,
        namaKegiatan: kegiatanNama,
        lokasi: kegiatanLokasi,
        dana: kegiatanDana,
        kontraktor: kontraktor,
        konsultan: konsultan,
      );

      final pages = extractPdfTextPerPage(pdfBytes);
      final recapText = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - CATATAN HARIAN'))
          .join('\n');
      final detailText = pages
          .where((p) => p.contains('BUKU HARIAN STANDAR - RINCIAN OPERASIONAL'))
          .join('\n');

      // Rekap utama menjumlahkan 4 orang + 3 orang = 7 orang dan menggabungkan lokasi
      expect(recapText, contains('Pekerja Proyek'));
      expect(recapText, contains('7 orang'));
      expect(recapText, contains('STA 0+100, STA 0+500'));
      expect(recapText, contains('Mandor'));
      expect(recapText, contains('2 orang'));

      // Rincian operasional tetap menampilkan nilai per pekerjaan (4 orang & 3 orang)
      expect(detailText, contains('4 orang'));
      expect(detailText, contains('3 orang'));
      expect(detailText, contains('2 orang'));
    });
  });

  group('7. Konsistensi Preview UI DetailDataLaporanScreen dengan PDF', () {
    ContractModel buildContractWithReport(Map<String, dynamic> report) {
      return ContractModel(
        id: 'c-buku-harian-test',
        namaKontrak: kegiatanNama,
        jenisKegiatan: 'Pekerjaan Konstruksi',
        instansiDinas: ['DPU-PR'],
        nilaiKontrak: 'Rp 500.000.000,00',
        hariKalender: 90,
        tglMulaiSpk: '01 Oktober 2026',
        nomorSpk: 'SPK-01',
        nomorSpmk: 'SPMK-01',
        tglMulaiSpmk: '01 Oktober 2026',
        tglSelesaiSpmk: '30 Desember 2026',
        sumberDana: kegiatanDana,
        deskripsi: 'Pengawasan',
        kegiatans: [
          {
            'id': 'keg-1',
            'namaKegiatan': kegiatanNama,
            'lokasi': kegiatanLokasi,
            'kontraktor': kontraktor,
            'laporans': [report],
          },
        ],
      );
    }

    testWidgets('Preview 9 Desember tanpa personel tidak menampilkan personel default',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final contract = buildContractWithReport(buildScenario1Report9Des());
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ContractProvider()),
          ],
          child: MaterialApp(
            home: DetailDataLaporanScreen(contract: contract),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka & Lihat Dokumen Laporan').first);
      await tester.pumpAndSettle();

      expect(find.text('Pengawas DPU'), findsNothing);
      expect(find.text('Konsultan Pengawas'), findsNothing);
      expect(find.text('Kepala Tukang'), findsNothing);
      expect(find.text('Personil proyek umum / terpadu'), findsNothing);
    });

    testWidgets('Preview 8 Desember menampilkan cacah sebenarnya pada Rekap & Rincian',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final contract = buildContractWithReport(buildScenario2Report8Des());
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ContractProvider()),
          ],
          child: MaterialApp(
            home: DetailDataLaporanScreen(contract: contract),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka & Lihat Dokumen Laporan').first);
      await tester.pumpAndSettle();

      // Muncul di kedua lembar (Rekap Utama & Rincian Operasional)
      expect(find.text('4 orang'), findsNWidgets(2));
      expect(find.text('2 orang'), findsNWidgets(2));
      expect(find.text('1 orang'), findsNWidgets(2));
      expect(find.text('5 orang'), findsNWidgets(4)); // 2 baris x 2 lembar
    });
  });
}
