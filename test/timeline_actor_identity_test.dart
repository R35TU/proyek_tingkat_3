import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/models/timeline_event_model.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';

/// Identitas pelaku di Timeline: UID sebagai kunci, nama dari profil terbaru,
/// dengan fallback aman untuk event lama yang belum punya UID.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<TimelineProvider> makeProvider(
    Future<Map<String, String>> Function(List<String> uids) loader,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final provider = TimelineProvider(actorNameLoader: loader);
    await provider.ensureLoaded();
    // Beri kesempatan resolusi awal (tanpa event) selesai.
    await Future<void>.delayed(Duration.zero);
    return provider;
  }

  Future<void> seedEvent(
    TimelineProvider provider, {
    required String id,
    required String actorName,
    String? actorUid,
    String actorRole = 'Konsultan',
    String description = 'Deskripsi asli aktivitas',
  }) {
    return provider.logEvent(
      id: id,
      actorName: actorName,
      actorUid: actorUid,
      actorRole: actorRole,
      actionType: 'UPDATE',
      entityType: 'KONTRAK',
      contractId: 'kontrak-1',
      contractName: 'Kontrak Uji',
      title: 'Judul asli aktivitas',
      description: description,
      customTimestamp: DateTime(2026, 11, 1, 9, 30),
    );
  }

  test('1. event lama menampilkan nama terbaru setelah profil berubah',
      () async {
    var calls = 0;
    final provider = await makeProvider((uids) async {
      calls++;
      return {'u1': 'Konsultan Testing'};
    });

    await seedEvent(provider, id: 'e1', actorName: 'CV. Tata Saka Consultant', actorUid: 'u1');

    // Sebelum resolusi, nama yang tercatat dipakai.
    expect(provider.actorDisplayName(provider.allEvents.first),
        'CV. Tata Saka Consultant');

    await provider.resolveActorNames(force: true);
    expect(provider.actorDisplayName(provider.allEvents.first),
        'Konsultan Testing');
    expect(calls, 1);
  });

  test('lookup profil tidak diulang untuk UID yang sudah diketahui', () async {
    var calls = 0;
    final provider = await makeProvider((uids) async {
      calls++;
      return {'u1': 'Nama A'};
    });

    await seedEvent(provider, id: 'e1', actorName: 'Nama Lama', actorUid: 'u1');
    await provider.resolveActorNames(force: true);
    expect(calls, 1);

    // Pemuatan berikutnya memakai cache, tanpa memanggil loader lagi.
    await provider.resolveActorNames();
    await provider.resolveActorNames();
    expect(calls, 1);
  });

  test('2. event baru menyimpan UID pelaku yang benar dan tetap setelah JSON',
      () async {
    final provider = await makeProvider((uids) async => {});

    await seedEvent(provider, id: 'e1', actorName: 'Nama Baru', actorUid: 'uid-baru');

    final event = provider.allEvents.first;
    expect(event.actorUid, 'uid-baru');
    expect(event.hasActorUid, isTrue);

    final roundTrip = TimelineEventModel.fromJson(event.toJson());
    expect(roundTrip.actorUid, 'uid-baru');
    expect(roundTrip.actorName, 'Nama Baru');
  });

  test('3. penggantian nama tidak mengubah waktu dan deskripsi aktivitas',
      () async {
    final provider = await makeProvider((uids) async => {'u1': 'Nama Setelah Ubah'});
    await seedEvent(provider, id: 'e1', actorName: 'Nama Sebelum Ubah', actorUid: 'u1');

    final before = provider.allEvents.first;
    await provider.resolveActorNames(force: true);
    final after = provider.allEvents.first;

    expect(after.timestamp, before.timestamp);
    expect(after.description, before.description);
    expect(after.title, before.title);
    expect(after.actionType, before.actionType);
    expect(after.entityType, before.entityType);
    expect(after.contractId, before.contractId);
    expect(after.contractName, before.contractName);
    expect(provider.actorDisplayName(after), 'Nama Setelah Ubah');
  });

  test('4. profil yang tidak ditemukan menghasilkan fallback aman', () async {
    final provider = await makeProvider((uids) async => {});

    await seedEvent(provider, id: 'e1', actorName: 'Nama Tercatat', actorUid: 'u-hilang');
    await provider.resolveActorNames(force: true);
    expect(provider.actorDisplayName(provider.allEvents.first), 'Nama Tercatat');

    await seedEvent(provider, id: 'e2', actorName: '', actorUid: 'u-tanpa-nama');
    await provider.resolveActorNames(force: true);
    final tanpaNama = provider.allEvents.firstWhere((e) => e.id == 'e2');
    expect(provider.actorDisplayName(tanpaNama), 'Pengguna');
    expect(provider.unresolvedActorUids, contains('u-tanpa-nama'));
    expect(provider.unresolvedActorUids, isNot(contains('u-tanpa-nama-x')));
  });

  test('5. event dari pengguna berbeda tidak tertukar', () async {
    final provider = await makeProvider((uids) async => {
          'u1': 'Nama Pengguna Satu',
          'u2': 'Nama Pengguna Dua',
        });

    await seedEvent(provider, id: 'e1', actorName: 'Lama Satu', actorUid: 'u1');
    await seedEvent(provider, id: 'e2', actorName: 'Lama Dua', actorUid: 'u2');
    await provider.resolveActorNames(force: true);

    final e1 = provider.allEvents.firstWhere((e) => e.id == 'e1');
    final e2 = provider.allEvents.firstWhere((e) => e.id == 'e2');
    expect(provider.actorDisplayName(e1), 'Nama Pengguna Satu');
    expect(provider.actorDisplayName(e2), 'Nama Pengguna Dua');
  });

  test('6. histori lama tanpa UID tidak ditebak dan tetap aman', () async {
    var requestedUids = <String>[];
    final provider = await makeProvider((uids) async {
      requestedUids = uids;
      // Pengguna lain dengan nama yang sama tidak boleh dipakai.
      return {'u-lain': 'CV. Tata Saka Consultant'};
    });

    await seedEvent(provider, id: 'legacy', actorName: 'CV. Tata Saka Consultant', actorUid: '');
    await provider.resolveActorNames(force: true);

    final legacy = provider.allEvents.first;
    expect(legacy.actorUid, '');
    expect(provider.actorDisplayName(legacy), 'CV. Tata Saka Consultant');
    expect(requestedUids, isEmpty);
    expect(provider.eventsWithoutActorUidCount, 1);
    expect(provider.eventsWithoutActorUid.single.id, 'legacy');
  });

  test('JSON lama tanpa actorUid tetap terbaca', () {
    final model = TimelineEventModel.fromJson({
      'id': 'lama',
      'timestamp': '2026-10-01T08:00:00.000',
      'actorName': 'Nama Lama',
      'actorRole': 'Konsultan',
      'actionType': 'CREATE',
      'entityType': 'KONTRAK',
      'contractId': 'k1',
      'contractName': 'Kontrak',
      'title': 'Judul',
      'description': 'Deskripsi',
    });

    expect(model.actorUid, '');
    expect(model.hasActorUid, isFalse);
    expect(model.actorName, 'Nama Lama');
  });

  test('nama profil sendiri langsung dipakai tanpa membaca Firestore', () async {
    var calls = 0;
    final provider = await makeProvider((uids) async {
      calls++;
      return {};
    });

    await seedEvent(provider, id: 'e1', actorName: 'Nama Lama', actorUid: 'u-me');
    provider.applyLocalActorName('u-me', 'Nama Baru Sendiri');

    expect(provider.actorDisplayName(provider.allEvents.first), 'Nama Baru Sendiri');
    expect(calls, 0);
  });
}
