import 'dart:collection';

/// Hasil parsing nilai cacah personel dari input bebas pengguna
/// (mis. `4`, `'4'`, `'4 orang'`, `'2 Orang'`, `'3-4 orang'`, `''`).
class ParsedPersonilCacah {
  final num? numericValue;
  final String unit;
  final String rawText;
  final bool isEmpty;

  const ParsedPersonilCacah({
    required this.numericValue,
    required this.unit,
    required this.rawText,
    required this.isEmpty,
  });

  static final RegExp _numericWithOptionalUnit = RegExp(
    r'^(\d+(?:[.,]\d+)?)\s*([a-zA-Z][a-zA-Z0-9./\s()\-]*)?$',
  );

  factory ParsedPersonilCacah.parse(dynamic raw) {
    if (raw == null) {
      return const ParsedPersonilCacah(
        numericValue: null,
        unit: '',
        rawText: '',
        isEmpty: true,
      );
    }

    if (raw is num) {
      final normalized = _normalizeNum(raw);
      return ParsedPersonilCacah(
        numericValue: normalized,
        unit: '',
        rawText: formatNumeric(normalized),
        isEmpty: false,
      );
    }

    final text = raw.toString().trim();
    if (text.isEmpty || text == '-') {
      return const ParsedPersonilCacah(
        numericValue: null,
        unit: '',
        rawText: '',
        isEmpty: true,
      );
    }

    final match = _numericWithOptionalUnit.firstMatch(text);
    if (match != null) {
      final numberPart = match.group(1)!.replaceAll(',', '.');
      final parsedDouble = double.tryParse(numberPart);
      if (parsedDouble != null) {
        final normalized = _normalizeNum(parsedDouble);
        final unitPart = (match.group(2) ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
        return ParsedPersonilCacah(
          numericValue: normalized,
          unit: unitPart,
          rawText: text,
          isEmpty: false,
        );
      }
    }

    // Teks bebas non-numerik (mis. "3-4 orang" atau "Belum hadir"):
    // jangan pernah diubah menjadi 1 secara paksa.
    return ParsedPersonilCacah(
      numericValue: null,
      unit: '',
      rawText: text,
      isEmpty: false,
    );
  }

  static num _normalizeNum(num value) {
    final asDouble = value.toDouble();
    if (asDouble == asDouble.roundToDouble()) {
      return asDouble.toInt();
    }
    return asDouble;
  }

  static String formatNumeric(num value) {
    final normalized = _normalizeNum(value);
    if (normalized is int) return normalized.toString();
    return normalized
        .toDouble()
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Representasi teks untuk tampilan tunggal (tanpa fallback ke `1`).
  String formatSingle() {
    if (isEmpty) return '-';
    if (numericValue != null) {
      final numStr = formatNumeric(numericValue!);
      return unit.isNotEmpty ? '$numStr $unit' : numStr;
    }
    return rawText.isNotEmpty ? rawText : '-';
  }
}

/// Entri personel yang sudah dibersihkan dan divalidasi dari satu item pekerjaan.
class NormalizedPersonilEntry {
  final String role;
  final ParsedPersonilCacah cacah;
  final String lokasi;

  const NormalizedPersonilEntry({
    required this.role,
    required this.cacah,
    required this.lokasi,
  });

  String get displayCacah => cacah.formatSingle();
  String get displayLokasi => lokasi.isNotEmpty ? lokasi : '-';
}

/// Sumber kebenaran tunggal untuk normalisasi, ekstraksi, dan agregasi data
/// personel Buku Harian Standar (dipakai bersama oleh generator PDF & preview UI).
class DailyReportPersonilHelper {
  static const List<List<String>> emptyPersonilRows = [
    ['-', '-', '-', '-'],
  ];

  static bool _matchesPekerjaanIndex(Map item, int pIdx, bool isFirst) {
    final rawIdx = item['pekerjaanIdx'] ?? item['pekerjaanIndex'];
    if (rawIdx == null || rawIdx.toString().trim().isEmpty) {
      return isFirst;
    }
    return int.tryParse(rawIdx.toString().trim()) == pIdx;
  }

  /// Menormalisasi `pekerjaanList` dari payload laporan (beserta nested
  /// `materials`, `peralatans`, dan `personils`).
  ///
  /// - Tidak memutasi map sumber sehingga bebas kebocoran state antar laporan.
  /// - Hanya mengambil fallback dari root list (`materialList`, `peralatanList`,
  ///   `personilList`) ketika key nested pada item pekerjaan bernilai `null`
  ///   (format laporan lama). Jika key nested berupa list kosong `[]`, maka
  ///   tetap diperlakukan kosong apa adanya.
  static List<Map<String, dynamic>> normalizePekerjaanList({
    required Map<String, dynamic> report,
    List<dynamic>? preNormalized,
  }) {
    if (preNormalized != null) {
      return preNormalized
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    final pekerjaanList = (report['pekerjaanList'] as List<dynamic>?) ?? const [];
    final materialList = (report['materialList'] as List<dynamic>?) ?? const [];
    final peralatanList = (report['peralatanList'] as List<dynamic>?) ?? const [];
    final personilList = (report['personilList'] as List<dynamic>?) ?? const [];

    final List<Map<String, dynamic>> normalized = [];
    for (int i = 0; i < pekerjaanList.length; i++) {
      final rawItem = pekerjaanList[i];
      if (rawItem is! Map) continue;

      final pMap = Map<String, dynamic>.from(rawItem);
      final pIdx = i + 1;

      final List<dynamic> mats;
      if (pMap['materials'] is List) {
        mats = List<dynamic>.from(pMap['materials'] as List);
      } else {
        mats = materialList
            .where((m) => m is Map && _matchesPekerjaanIndex(m, pIdx, i == 0))
            .toList();
      }

      final List<dynamic> alats;
      if (pMap['peralatans'] is List) {
        alats = List<dynamic>.from(pMap['peralatans'] as List);
      } else {
        alats = peralatanList
            .where((a) => a is Map && _matchesPekerjaanIndex(a, pIdx, i == 0))
            .toList();
      }

      final List<dynamic> pers;
      if (pMap['personils'] is List) {
        pers = List<dynamic>.from(pMap['personils'] as List);
      } else {
        pers = personilList
            .where((pr) => pr is Map && _matchesPekerjaanIndex(pr, pIdx, i == 0))
            .toList();
      }

      pMap['materials'] = mats;
      pMap['peralatans'] = alats;
      pMap['personils'] = pers;
      normalized.add(pMap);
    }

    return normalized;
  }

  /// Mengekstrak entri personel yang benar-benar diisi pengguna dari list mentah.
  /// Baris kosong (tanpa nama/role dan tanpa cacah) diabaikan.
  static List<NormalizedPersonilEntry> extractValidPersonils(
    dynamic rawPersonils, {
    String pekerjaanLokasi = '',
  }) {
    if (rawPersonils is! List) return const [];

    final String cleanPekLok = pekerjaanLokasi.trim();
    final List<NormalizedPersonilEntry> result = [];

    for (final raw in rawPersonils) {
      if (raw is! Map) continue;

      final role = (raw['role'] ?? '').toString().trim();
      final parsedCacah = ParsedPersonilCacah.parse(raw['cacah'] ?? raw['count']);

      // Abaikan entri kosong / placeholder tanpa isi nyata.
      if ((role.isEmpty || role == '-') && parsedCacah.isEmpty) {
        continue;
      }

      final rawLokasi = (raw['lokasi'] ?? '').toString().trim();
      final effectiveLokasi = rawLokasi.isNotEmpty
          ? rawLokasi
          : (cleanPekLok != '-' ? cleanPekLok : '');

      result.add(
        NormalizedPersonilEntry(
          role: role.isNotEmpty ? role : '-',
          cacah: parsedCacah,
          lokasi: effectiveLokasi,
        ),
      );
    }

    return result;
  }

  /// Membangun baris tabel D (Personel) untuk rincian per item pekerjaan.
  /// Jika tidak ada personel diinput pada pekerjaan ini, menampilkan baris
  /// kosong konsisten (`['-', '-', '-', '-']`) tanpa personel default.
  static List<List<String>> buildDetailRowsForPekerjaan(
    Map<String, dynamic> pekerjaan,
  ) {
    final pLokasi = (pekerjaan['lokasi'] ?? '').toString();
    final entries = extractValidPersonils(
      pekerjaan['personils'],
      pekerjaanLokasi: pLokasi,
    );

    if (entries.isEmpty) {
      return emptyPersonilRows;
    }

    return entries.asMap().entries.map((entry) {
      final item = entry.value;
      return [
        '${entry.key + 1}',
        item.role,
        item.displayCacah,
        item.displayLokasi,
      ];
    }).toList();
  }

  /// Membangun baris tabel D (Personel) untuk rekap utama Buku Harian Standar
  /// dengan menggabungkan personel dari seluruh item pekerjaan yang tersimpan.
  ///
  /// - Tidak pernah menyuntikkan daftar personel default.
  /// - Tidak pernah mengubah cacah tak ter-parse atau kosong menjadi `1`.
  /// - Tidak pernah mengisi lokasi otomatis ketika data personel kosong.
  static List<List<String>> buildRecapRows({
    required List<Map<String, dynamic>> normalizedPekerjaanList,
    List<dynamic>? fallbackRootPersonilList,
  }) {
    final List<NormalizedPersonilEntry> allEntries = [];

    if (normalizedPekerjaanList.isNotEmpty) {
      for (final p in normalizedPekerjaanList) {
        final pLok = (p['lokasi'] ?? '').toString();
        allEntries.addAll(
          extractValidPersonils(p['personils'], pekerjaanLokasi: pLok),
        );
      }
    } else if (fallbackRootPersonilList != null &&
        fallbackRootPersonilList.isNotEmpty) {
      allEntries.addAll(
        extractValidPersonils(fallbackRootPersonilList, pekerjaanLokasi: ''),
      );
    }

    if (allEntries.isEmpty) {
      return emptyPersonilRows;
    }

    // Agregasi berdasarkan role (case-insensitive) sambil mempertahankan
    // urutan kemunculan pertama.
    final LinkedHashMap<String, _PersonilAggregate> grouped = LinkedHashMap();

    for (final entry in allEntries) {
      final key = entry.role.toLowerCase();
      final agg = grouped.putIfAbsent(
        key,
        () => _PersonilAggregate(displayRole: entry.role),
      );
      agg.cacahList.add(entry.cacah);
      agg.addLokasi(entry.lokasi);
    }

    final List<List<String>> rows = [];
    int index = 1;
    for (final agg in grouped.values) {
      rows.add([
        '${index++}',
        agg.displayRole,
        _aggregateCacah(agg.cacahList),
        agg.formatLokasi(),
      ]);
    }
    return rows;
  }

  static String _aggregateCacah(List<ParsedPersonilCacah> items) {
    final nonEmpty = items.where((c) => !c.isEmpty).toList();
    if (nonEmpty.isEmpty) return '-';
    if (nonEmpty.length == 1) return nonEmpty.first.formatSingle();

    final numericItems =
        nonEmpty.where((c) => c.numericValue != null).toList();
    final nonNumericItems =
        nonEmpty.where((c) => c.numericValue == null).toList();

    final List<String> parts = [];

    if (numericItems.isNotEmpty) {
      // Cek satuan non-kosong yang digunakan (case-insensitive)
      final LinkedHashMap<String, String> unitLabels = LinkedHashMap();
      for (final item in numericItems) {
        if (item.unit.isNotEmpty) {
          unitLabels.putIfAbsent(item.unit.toLowerCase(), () => item.unit);
        }
      }

      if (unitLabels.length <= 1) {
        // Semua memakai satuan yang sama (atau tanpa satuan) -> jumlahkan langsung
        double total = 0;
        for (final item in numericItems) {
          total += item.numericValue!.toDouble();
        }
        final formattedNum = ParsedPersonilCacah.formatNumeric(total);
        final unitLabel =
            unitLabels.isNotEmpty ? unitLabels.values.first : '';
        parts.add(unitLabel.isNotEmpty ? '$formattedNum $unitLabel' : formattedNum);
      } else {
        // Beberapa satuan berbeda (mis. "4 orang" + "1 tim") -> jumlahkan per satuan
        final LinkedHashMap<String, double> totalsByUnitKey = LinkedHashMap();
        final LinkedHashMap<String, String> displayByUnitKey = LinkedHashMap();
        for (final item in numericItems) {
          final uKey = item.unit.toLowerCase();
          totalsByUnitKey[uKey] =
              (totalsByUnitKey[uKey] ?? 0) + item.numericValue!.toDouble();
          displayByUnitKey.putIfAbsent(uKey, () => item.unit);
        }
        final unitParts = totalsByUnitKey.entries.map((e) {
          final n = ParsedPersonilCacah.formatNumeric(e.value);
          final label = displayByUnitKey[e.key] ?? '';
          return label.isNotEmpty ? '$n $label' : n;
        }).toList();
        parts.add(unitParts.join(', '));
      }
    }

    for (final item in nonNumericItems) {
      if (item.rawText.isNotEmpty) {
        parts.add(item.rawText);
      }
    }

    return parts.isNotEmpty ? parts.join(' + ') : '-';
  }
}

class _PersonilAggregate {
  final String displayRole;
  final List<ParsedPersonilCacah> cacahList = [];
  final LinkedHashMap<String, String> _uniqueLokasis = LinkedHashMap();

  _PersonilAggregate({required this.displayRole});

  void addLokasi(String lokasi) {
    final clean = lokasi.trim();
    if (clean.isEmpty || clean == '-') return;
    _uniqueLokasis.putIfAbsent(clean.toLowerCase(), () => clean);
  }

  String formatLokasi() {
    if (_uniqueLokasis.isEmpty) return '-';
    return _uniqueLokasis.values.join(', ');
  }
}
