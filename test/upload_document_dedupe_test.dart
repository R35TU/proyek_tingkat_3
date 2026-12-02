import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/models/contract_model.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';

ContractModel _contractWithDocument() {
  return ContractModel(
    id: 'kontrak-upload-uji',
    jenisKegiatan: 'Pengawasan Teknis',
    namaKontrak: 'PENGAWASAN JALAN UJI',
    nomorSpk: '001/SPK/2026',
    tglMulaiSpk: '20 April 2026',
    nomorSpmk: '001/SPMK/2026',
    tglMulaiSpmk: '20 April 2026',
    tglSelesaiSpmk: '18 Juli 2026',
    hariKalender: 90,
    nilaiKontrak: 'Rp 100.000.000,00',
    instansiDinas: const ['DPU-PR Kab. Purbalingga'],
    sumberDana: 'APBD',
    deskripsi: 'Kontrak uji unggah dokumen',
    kegiatans: [
      {
        'namaKegiatan': 'Ruas Jalan Uji',
        'kontraktor': 'CV. UJI',
        'folders': const [],
        'laporans': const [],
        'laporanMingguan': const [],
        'addendums': const [],
      },
    ],
    folders: [
      {
        'name': 'HAI',
        'isExpanded': true,
        'documents': [
          {
            'id': 'doc-ronaldo-1',
            'name': 'Cristiano_Ronaldo_Foto',
            'type': 'IMG',
            'sizeBytes': 408576,
            'sizeFormatted': '398,9 KB',
            'uploadDate': '2026-11-30T08:42:00.000',
          },
        ],
      },
      {'name': 'SPMK', 'isExpanded': true, 'documents': const []},
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Unggah dokumen ber-id deterministik tidak digandakan oleh sync',
      () async {
    final timeline = TimelineProvider();
    await timeline.loadEvents();

    final contract = _contractWithDocument();
    final eventId = 'timeline_doc_contract_${contract.id}_doc-ronaldo-1';

    await timeline.logEvent(
      id: eventId,
      actorName: 'CV. Tata Saka Consultant',
      actionType: 'UPLOAD',
      entityType: 'DOKUMEN',
      contractId: contract.id,
      contractName: contract.namaKontrak,
      title: 'Unggah Dokumen Kontrak: Cristiano_Ronaldo_Foto',
      description:
          'Dokumen Cristiano_Ronaldo_Foto (IMG) berhasil diunggah ke folder "HAI".',
      metadata: const {'folder': 'HAI', 'type': 'IMG'},
    );

    await timeline.syncWithContracts([contract]);

    final uploads =
        timeline.allEvents.where((e) => e.entityType == 'DOKUMEN').toList();
    expect(uploads.length, 1);
    expect(uploads.single.id, eventId);
  });

  test('Event unggah lama ber-id acak dibersihkan saat sync', () async {
    final timeline = TimelineProvider();
    await timeline.loadEvents();

    final contract = _contractWithDocument();

    await timeline.logEvent(
      actorName: 'CV. Tata Saka Consultant',
      actionType: 'UPLOAD',
      entityType: 'DOKUMEN',
      contractId: contract.id,
      contractName: contract.namaKontrak,
      title: 'Unggah Dokumen Kontrak: Cristiano_Ronaldo_Foto',
      description:
          'Dokumen Cristiano_Ronaldo_Foto (IMG) berhasil diunggah ke folder "HAI".',
      metadata: const {'folder': 'HAI', 'type': 'IMG'},
      customTimestamp: DateTime(2026, 11, 30, 8, 42),
    );
    expect(timeline.allEvents.length, 1);

    await timeline.syncWithContracts([contract]);

    final uploads =
        timeline.allEvents.where((e) => e.entityType == 'DOKUMEN').toList();
    expect(uploads.length, 1);
    expect(
      uploads.single.id,
      'timeline_doc_contract_${contract.id}_doc-ronaldo-1',
    );
  });
}
