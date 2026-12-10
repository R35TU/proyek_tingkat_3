import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tata_saka_app/models/timeline_event_model.dart';
import 'package:tata_saka_app/providers/timeline_provider.dart';
import 'package:tata_saka_app/providers/user_profile_provider.dart';
import 'package:tata_saka_app/services/local_storage_migration.dart';

TimelineEventModel _event({
  required String id,
  required String title,
  String contractId = 'kontrak-uji',
  String actorUid = '',
}) {
  return TimelineEventModel(
    id: id,
    timestamp: DateTime(2026, 5, 18, 10, 30),
    actorName: 'Pelaku Uji',
    actorUid: actorUid,
    actorRole: 'Konsultan',
    actionType: 'CREATE',
    entityType: 'KONTRAK',
    contractId: contractId,
    contractName: 'Kontrak Uji',
    title: title,
    description: 'Deskripsi $title',
  );
}

/// Sesi uji: UID dapat diganti, dan perubahan diteruskan lewat stream auth
/// yang sama seperti `FirebaseAuth.authStateChanges()`.
class _Session {
  _Session(this.uid);

  String uid;
  final controller = StreamController<String?>.broadcast();

  TimelineProvider buildProvider() => TimelineProvider(
        uidProvider: () => uid,
        authUidStream: controller.stream,
      );

  Future<void> switchTo(String newUid) async {
    uid = newUid;
    controller.add(newUid.isEmpty ? null : newUid);
    await pumpEventQueue(times: 20);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Isolasi cache Timeline per UID', () {
    test('Akun A menyimpan Timeline ke cache miliknya, bukan ke kunci bersama',
        () async {
      SharedPreferences.setMockInitialValues({});
      final session = _Session('uid-a');
      final provider = session.buildProvider();
      await provider.ensureLoaded();

      await provider.logEvent(
        actorName: 'Budi',
        actionType: 'CREATE',
        entityType: 'KONTRAK',
        contractId: 'kontrak-a',
        contractName: 'Kontrak A',
        title: 'Aksi Akun A',
        description: 'Kegiatan akun A',
      );
      await pumpEventQueue(times: 20);

      final prefs = await SharedPreferences.getInstance();
      final ownCache = prefs.getString(TimelineProvider.cacheKeyForUid('uid-a'));
      expect(ownCache, isNotNull);
      expect(ownCache, contains('Aksi Akun A'));
      // Kunci lama bersama tidak pernah ditulis lagi.
      expect(prefs.getString(TimelineProvider.legacyGlobalStorageKey), isNull);
    });

    test('Logout lalu login akun B saat offline tidak menampilkan Timeline A',
        () async {
      SharedPreferences.setMockInitialValues({
        TimelineProvider.cacheKeyForUid('uid-a'): jsonEncode([
          _event(id: 'a-1', title: 'Aksi Akun A', actorUid: 'uid-a').toJson(),
        ]),
        TimelineProvider.cacheKeyForUid('uid-b'): jsonEncode([
          _event(id: 'b-1', title: 'Aksi Akun B', actorUid: 'uid-b').toJson(),
        ]),
      });

      final session = _Session('uid-a');
      final provider = session.buildProvider();
      await provider.ensureLoaded();
      expect(provider.allEvents.map((e) => e.title), contains('Aksi Akun A'));
      expect(provider.allEvents.map((e) => e.title),
          isNot(contains('Aksi Akun B')));

      // Logout.
      await session.switchTo('');
      expect(provider.allEvents, isEmpty,
          reason: 'timeline akun sebelumnya tidak boleh tetap tampil');

      // Login akun B (kondisi offline: tanpa Firestore sama sekali).
      await session.switchTo('uid-b');
      expect(provider.allEvents.map((e) => e.title), contains('Aksi Akun B'));
      expect(provider.allEvents.map((e) => e.title),
          isNot(contains('Aksi Akun A')));
    });

    test('Akun A login kembali mendapat Timeline miliknya', () async {
      SharedPreferences.setMockInitialValues({
        TimelineProvider.cacheKeyForUid('uid-a'): jsonEncode([
          _event(id: 'a-1', title: 'Aksi Akun A', actorUid: 'uid-a').toJson(),
        ]),
        TimelineProvider.cacheKeyForUid('uid-b'): jsonEncode([
          _event(id: 'b-1', title: 'Aksi Akun B', actorUid: 'uid-b').toJson(),
        ]),
      });

      final session = _Session('uid-a');
      final provider = session.buildProvider();
      await provider.ensureLoaded();

      await session.switchTo('uid-b');
      await session.switchTo('uid-a');

      expect(provider.allEvents.map((e) => e.title), contains('Aksi Akun A'));
      expect(provider.allEvents.map((e) => e.title),
          isNot(contains('Aksi Akun B')));
    });

    test('Event baru akun B tidak masuk ke cache akun A', () async {
      SharedPreferences.setMockInitialValues({
        TimelineProvider.cacheKeyForUid('uid-a'): jsonEncode([
          _event(id: 'a-1', title: 'Aksi Akun A', actorUid: 'uid-a').toJson(),
        ]),
        TimelineProvider.cacheKeyForUid('uid-b'): jsonEncode([]),
      });

      final session = _Session('uid-a');
      final provider = session.buildProvider();
      await provider.ensureLoaded();

      await session.switchTo('uid-b');
      await provider.logEvent(
        actorName: 'Akun B',
        actionType: 'CREATE',
        entityType: 'KONTRAK',
        contractId: 'kontrak-b',
        contractName: 'Kontrak B',
        title: 'Aksi Baru Akun B',
        description: 'Hanya milik akun B',
      );
      await pumpEventQueue(times: 20);

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(TimelineProvider.cacheKeyForUid('uid-a')),
        isNot(contains('Aksi Baru Akun B')),
      );
      expect(
        prefs.getString(TimelineProvider.cacheKeyForUid('uid-b')),
        contains('Aksi Baru Akun B'),
      );
    });

    test('Sinkronisasi ulang setelah offline membaca cache akun yang benar',
        () async {
      SharedPreferences.setMockInitialValues({
        TimelineProvider.cacheKeyForUid('uid-a'): jsonEncode([
          _event(id: 'a-1', title: 'Aksi Akun A', actorUid: 'uid-a').toJson(),
        ]),
        TimelineProvider.cacheKeyForUid('uid-b'): jsonEncode([
          _event(id: 'b-1', title: 'Aksi Akun B', actorUid: 'uid-b').toJson(),
        ]),
      });

      // Sesi aplikasi baru (mis. dibuka lagi setelah offline) untuk akun B.
      final session = _Session('uid-b');
      final provider = session.buildProvider();
      await provider.ensureLoaded();
      await provider.loadEvents();

      expect(provider.allEvents.map((e) => e.title), contains('Aksi Akun B'));
      expect(provider.allEvents.map((e) => e.title),
          isNot(contains('Aksi Akun A')));
    });

    test('Cache lama tanpa pemilik tidak dibaca dan tetap tersimpan', () async {
      SharedPreferences.setMockInitialValues({
        TimelineProvider.legacyGlobalStorageKey: jsonEncode([
          _event(id: 'legacy-1', title: 'Aksi Akun Tidak Diketahui').toJson(),
        ]),
      });

      final session = _Session('uid-a');
      final provider = session.buildProvider();
      await provider.ensureLoaded();

      expect(provider.allEvents, isEmpty,
          reason: 'pemilik data lama tidak diketahui, jadi tidak boleh tampil');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(TimelineProvider.legacyGlobalStorageKey), isNotNull);
    });
  });

  group('Migrasi ke cache Timeline per UID', () {
    test('cache lama dipindah ke karantina, bukan dihapus atau ditempel ke UID',
        () async {
      final legacy = jsonEncode([_event(id: 'legacy-1', title: 'Lama').toJson()]);
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 1,
        LocalStorageMigration.legacyTimelineKey: legacy,
      });
      final prefs = await SharedPreferences.getInstance();

      final result = await LocalStorageMigration(prefs: prefs).run();

      expect(result.failed, isFalse);
      expect(prefs.getString(LocalStorageMigration.legacyTimelineKey), isNull);
      expect(
        prefs.getString(LocalStorageMigration.quarantinedTimelineKey),
        legacy,
      );
      expect(result.toVersion, LocalStorageMigration.defaultCurrentVersion);
    });

    test('migrasi karantina idempotent dan tidak menimpa cadangan lama',
        () async {
      final legacy = jsonEncode([_event(id: 'legacy-1', title: 'Lama').toJson()]);
      const previousBackup = 'cadangan-lama';
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 1,
        LocalStorageMigration.legacyTimelineKey: legacy,
        LocalStorageMigration.quarantinedTimelineKey: previousBackup,
      });
      final prefs = await SharedPreferences.getInstance();

      await LocalStorageMigration(prefs: prefs).run();
      await LocalStorageMigration(prefs: prefs).run();

      expect(
        prefs.getString(LocalStorageMigration.quarantinedTimelineKey),
        previousBackup,
      );
      expect(prefs.getString(LocalStorageMigration.legacyTimelineKey), isNull);
    });
  });

  group('Password plaintext dihapus dari penyimpanan lokal', () {
    test('verifikasi password benar dikembalikan true', () async {
      final provider = UserProfileProvider(
        passwordVerifier: (p) async => p == 'Benar2026!',
      );

      expect(await provider.verifyCurrentPassword('Benar2026!'), isTrue);
    });

    test('verifikasi password salah dikembalikan false', () async {
      final provider = UserProfileProvider(
        passwordVerifier: (p) async => p == 'Benar2026!',
      );

      expect(await provider.verifyCurrentPassword('salah'), isFalse);
    });

    test('re-authentication gagal (exception) dianggap gagal', () async {
      final provider = UserProfileProvider(
        passwordVerifier: (_) async => throw StateError('reauth gagal'),
        passwordChanger: (_, __) async => throw StateError('reauth gagal'),
      );

      expect(await provider.verifyCurrentPassword('apa-saja'), isFalse);
      expect(
        await provider.changePassword('apa-saja', 'Baru2026!'),
        isFalse,
      );
    });

    test('tanpa sesi Firebase verifikasi tidak pernah dianggap berhasil',
        () async {
      final provider = UserProfileProvider();
      expect(await provider.verifyCurrentPassword('password123'), isFalse);
      expect(await provider.verifyCurrentPassword(''), isFalse);
    });

    test('perubahan password berhasil memakai re-authentication Firebase',
        () async {
      var calls = 0;
      final provider = UserProfileProvider(
        passwordVerifier: (p) async => p == 'Lama2026!',
        passwordChanger: (oldP, newP) async {
          calls++;
          if (oldP != 'Lama2026!') throw StateError('password lama salah');
        },
      );

      expect(await provider.changePassword('Lama2026!', 'Baru2026!'), isTrue);
      expect(calls, 1);
    });

    test('migrasi menghapus currentPassword tanpa menghapus field profil lain',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 2,
        'user_profile_data': jsonEncode({
          'uid': 'uid-a',
          'username': 'budi',
          'role': 'Kontraktor',
          'namaLengkap': 'Budi Santoso',
          'companyOrAgency': 'CV. Budi',
          'profileImagePath': 'foto.png',
          'currentPassword': 'rahasia123',
        }),
      });
      final prefs = await SharedPreferences.getInstance();

      final result = await LocalStorageMigration(prefs: prefs).run();
      expect(result.failed, isFalse);

      final raw = prefs.getString('user_profile_data')!;
      expect(raw, isNot(contains('currentPassword')));
      expect(raw, isNot(contains('rahasia123')));
      final profile = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      expect(profile['uid'], 'uid-a');
      expect(profile['username'], 'budi');
      expect(profile['role'], 'Kontraktor');
      expect(profile['namaLengkap'], 'Budi Santoso');
      expect(profile['companyOrAgency'], 'CV. Budi');
      expect(profile['profileImagePath'], 'foto.png');

      // Profil tetap dapat dipakai sesi yang cocok setelah migrasi.
      final provider = UserProfileProvider(
        authSessionResolver: () async =>
            (enforceAuth: true, uid: 'uid-a'),
      );
      while (!provider.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(provider.uid, 'uid-a');
      expect(provider.username, 'budi');
      expect(provider.namaLengkap, 'Budi Santoso');
    });

    test('migrasi password idempotent dan membiarkan data rusak apa adanya',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 2,
        'user_profile_data': 'bukan json',
      });
      final prefs = await SharedPreferences.getInstance();

      await LocalStorageMigration(prefs: prefs).run();

      expect(prefs.getString('user_profile_data'), 'bukan json');
      expect(prefs.getInt(LocalStorageMigration.versionKey),
          LocalStorageMigration.defaultCurrentVersion);
    });

    test('profil tanpa password tersimpan tanpa field password setelah login lokal',
        () async {
      SharedPreferences.setMockInitialValues({});
      UserProfileProvider().loginAs(const RegisteredUser(
        username: 'konsultan',
        password: 'password123',
        role: 'Konsultan',
        namaLengkap: 'Konsultan Uji',
        companyOrAgency: 'CV. Tata Saka Consultant',
      ));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('user_profile_data') ?? '';
      expect(raw, contains('konsultan'));
      expect(raw, isNot(contains('password')));
    });
  });
}
