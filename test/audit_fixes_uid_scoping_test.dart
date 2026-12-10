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
  required String actorUid,
}) {
  return TimelineEventModel(
    id: id,
    timestamp: DateTime(2026, 5, 18, 10, 30),
    actorName: 'Pelaku $actorUid',
    actorUid: actorUid,
    actorRole: 'Konsultan',
    actionType: 'CREATE',
    entityType: 'KONTRAK',
    contractId: 'kontrak-uji',
    contractName: 'Kontrak Uji',
    title: title,
    description: 'Deskripsi $title',
  );
}

/// Penyimpanan cloud tiruan: peta UID → daftar id event milik UID itu.
class _FakeCloud {
  _FakeCloud(Map<String, List<String>> initial)
      : docs = {
          for (final entry in initial.entries) entry.key: [...entry.value],
        };

  final Map<String, List<String>> docs;
  final List<String> deleteCalls = [];

  Future<int> deleteOwned(String uid) async {
    deleteCalls.add(uid);
    final removed = docs.remove(uid) ?? const <String>[];
    return removed.length;
  }
}

/// Sesi uji Timeline: UID dapat diganti seperti `authStateChanges()`.
class _Session {
  _Session(this.uid, {this.cloud});

  final String uid;
  final _FakeCloud? cloud;

  TimelineProvider buildProvider() => TimelineProvider(
        uidProvider: () => uid,
        authUidStream: const Stream<String?>.empty(),
        cloudOwnedDeleter: cloud?.deleteOwned,
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Penghapusan Timeline hanya untuk akun aktif', () {
    test('clearEvents akun A tidak menghapus event akun B', () async {
      final cloud = _FakeCloud({
        'uid-a': ['a-1'],
        'uid-b': ['b-1'],
      });
      SharedPreferences.setMockInitialValues({
        TimelineProvider.cacheKeyForUid('uid-a'): jsonEncode([
          _event(id: 'a-1', title: 'Aksi Akun A', actorUid: 'uid-a').toJson(),
          _event(id: 'b-1', title: 'Aksi Akun B', actorUid: 'uid-b').toJson(),
        ]),
      });

      final provider = _Session('uid-a', cloud: cloud).buildProvider();
      await provider.ensureLoaded();
      expect(provider.allEvents.map((e) => e.id), containsAll(['a-1', 'b-1']));

      await provider.clearEvents();

      // Cloud: hanya event akun A yang dihapus, akun B tetap utuh.
      expect(cloud.deleteCalls, ['uid-a']);
      expect(cloud.docs.containsKey('uid-a'), isFalse);
      expect(cloud.docs['uid-b'], ['b-1']);

      // Memori & cache lokal akun A: event akun B tidak ikut terhapus.
      expect(provider.allEvents.map((e) => e.id), ['b-1']);
      final prefs = await SharedPreferences.getInstance();
      final cached =
          prefs.getString(TimelineProvider.cacheKeyForUid('uid-a')) ?? '';
      expect(cached, contains('Aksi Akun B'));
      expect(cached, isNot(contains('Aksi Akun A')));

      // Cache akun B tidak disentuh sama sekali.
      expect(prefs.getString(TimelineProvider.cacheKeyForUid('uid-b')), isNull);
    });

    test('clearEvents tanpa sesi login tidak menghapus apa pun', () async {
      final cloud = _FakeCloud({
        'uid-a': ['a-1'],
      });
      SharedPreferences.setMockInitialValues({});

      final provider = _Session('', cloud: cloud).buildProvider();
      await provider.ensureLoaded();

      await provider.clearEvents();

      expect(cloud.deleteCalls, isEmpty);
      expect(cloud.docs['uid-a'], ['a-1']);
    });

    test('resetToDefaultEvents hanya membersihkan event milik akun aktif',
        () async {
      final cloud = _FakeCloud({
        'uid-a': ['a-1'],
        'uid-b': ['b-1'],
      });
      SharedPreferences.setMockInitialValues({
        TimelineProvider.cacheKeyForUid('uid-a'): jsonEncode([
          _event(id: 'a-1', title: 'Aksi Akun A', actorUid: 'uid-a').toJson(),
          _event(id: 'b-1', title: 'Aksi Akun B', actorUid: 'uid-b').toJson(),
        ]),
      });

      final provider = _Session('uid-a', cloud: cloud).buildProvider();
      await provider.ensureLoaded();
      await provider.resetToDefaultEvents();

      expect(cloud.deleteCalls, ['uid-a']);
      expect(cloud.docs['uid-b'], ['b-1']);
      expect(provider.allEvents.map((e) => e.id), ['b-1']);
    });

    test('event tanpa UID pemilik tidak dianggap milik akun mana pun', () {
      final orphan = _event(id: 'old-1', title: 'Event Lama', actorUid: '');

      expect(TimelineProvider.isEventOwnedBy(orphan, 'uid-a'), isFalse);
      expect(TimelineProvider.isEventOwnedBy(orphan, ''), isFalse);
      expect(
        TimelineProvider.isEventOwnedBy(
          _event(id: 'a-1', title: 'Aksi', actorUid: 'uid-a'),
          'uid-a',
        ),
        isTrue,
      );
    });

    test('deleteEvent event akun lain tidak memicu penghapusan cloud', () async {
      final cloud = _FakeCloud({
        'uid-a': ['a-1'],
        'uid-b': ['b-1'],
      });
      SharedPreferences.setMockInitialValues({});

      final provider = _Session('uid-a', cloud: cloud).buildProvider();
      await provider.ensureLoaded();

      await provider.deleteEvent('b-1');

      // Hanya event milik sendiri yang boleh memakai jalur hapus cloud.
      expect(cloud.deleteCalls, isEmpty);
      expect(cloud.docs['uid-b'], ['b-1']);
      expect(provider.allEvents, isEmpty);
    });
  });

  group('Profil pengguna terisolasi per UID', () {
    test('profil akun A tidak terbaca saat sesi akun B aktif', () async {
      SharedPreferences.setMockInitialValues({});
      final a = UserProfileProvider(
        authSessionResolver: () async => (enforceAuth: true, uid: 'uid-a'),
      );
      a.loginAs(
        const RegisteredUser(
          username: 'akun-a',
          password: '',
          role: 'Kontraktor',
          namaLengkap: 'Akun A',
          companyOrAgency: 'CV. A',
        ),
        uid: 'uid-a',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString(UserProfileProvider.profileKeyForUid('uid-a')),
        contains('Akun A'),
      );

      final b = UserProfileProvider(
        authSessionResolver: () async => (enforceAuth: true, uid: 'uid-b'),
      );
      while (!b.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(b.isAuthenticated, isFalse);
      expect(b.namaLengkap, isEmpty);
    });

    test('profil dibaca saat offline memakai kunci akun yang login', () async {
      SharedPreferences.setMockInitialValues({
        UserProfileProvider.profileKeyForUid('uid-a'): jsonEncode({
          'uid': 'uid-a',
          'username': 'akun-a',
          'role': 'Konsultan',
          'namaLengkap': 'Akun A',
          'companyOrAgency': 'CV. Tata Saka Consultant',
        }),
        UserProfileProvider.profileKeyForUid('uid-b'): jsonEncode({
          'uid': 'uid-b',
          'username': 'akun-b',
          'role': 'Kontraktor',
          'namaLengkap': 'Akun B',
          'companyOrAgency': 'CV. B',
        }),
      });

      // Firebase Auth tetap menyimpan sesi saat offline, jadi UID tersedia.
      final provider = UserProfileProvider(
        authSessionResolver: () async => (enforceAuth: true, uid: 'uid-b'),
      );
      while (!provider.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(provider.username, 'akun-b');
      expect(provider.namaLengkap, 'Akun B');
    });

    test('login ulang akun yang sama memakai kembali profil tersimpannya',
        () async {
      SharedPreferences.setMockInitialValues({
        UserProfileProvider.profileKeyForUid('uid-a'): jsonEncode({
          'uid': 'uid-a',
          'username': 'akun-a',
          'role': 'Konsultan',
          'namaLengkap': 'Akun A',
          'companyOrAgency': 'CV. Tata Saka Consultant',
        }),
      });

      final provider = UserProfileProvider(
        authSessionResolver: () async => (enforceAuth: true, uid: 'uid-a'),
      );
      while (!provider.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(provider.isAuthenticated, isTrue);
      expect(provider.uid, 'uid-a');
      expect(provider.role, 'Konsultan');
    });
  });

  group('Migrasi profil ke kunci per UID', () {
    test('profil dengan UID dipindah lengkap tanpa menggandakan password',
        () async {
      final profile = {
        'uid': 'uid-a',
        'username': 'akun-a',
        'role': 'Kontraktor',
        'namaLengkap': 'Akun A',
        'companyOrAgency': 'CV. A',
        'profileImagePath': 'foto.png',
        'currentPassword': 'rahasia',
      };
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 3,
        LocalStorageMigration.profileKey: jsonEncode(profile),
        'app_settings_data': '{"themeMode":"Gelap"}',
      });
      final prefs = await SharedPreferences.getInstance();

      final result = await LocalStorageMigration(prefs: prefs).run();

      expect(result.failed, isFalse);
      expect(prefs.getString(LocalStorageMigration.profileKey), isNull);
      final moved = Map<String, dynamic>.from(
        jsonDecode(
          prefs.getString(LocalStorageMigration.profileKeyForUid('uid-a'))!,
        ) as Map,
      );
      expect(moved['username'], 'akun-a');
      expect(moved['role'], 'Kontraktor');
      expect(moved['namaLengkap'], 'Akun A');
      expect(moved['companyOrAgency'], 'CV. A');
      expect(moved['profileImagePath'], 'foto.png');
      expect(moved.containsKey('currentPassword'), isFalse);
      expect(prefs.getString('app_settings_data'), contains('Gelap'));
    });

    test('profil tanpa UID tidak dipetakan ke akun mana pun', () async {
      final raw = jsonEncode({
        'username': 'tanpa-uid',
        'role': 'Dinas',
        'namaLengkap': 'Tanpa UID',
      });
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 3,
        LocalStorageMigration.profileKey: raw,
      });
      final prefs = await SharedPreferences.getInstance();

      await LocalStorageMigration(prefs: prefs).run();

      expect(prefs.getString(LocalStorageMigration.profileKey), isNull);
      expect(prefs.getString(LocalStorageMigration.quarantinedProfileKey), raw);
      // Provider tidak pernah membaca profil tanpa pemilik.
      final provider = UserProfileProvider(
        authSessionResolver: () async => (enforceAuth: true, uid: 'uid-z'),
      );
      while (!provider.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(provider.isAuthenticated, isFalse);
    });

    test('migrasi berurutan v1 sampai v5 dan berulang tidak mengulang langkah',
        () async {
      SharedPreferences.setMockInitialValues({
        LocalStorageMigration.versionKey: 1,
        LocalStorageMigration.legacyTimelineKey: jsonEncode([
          _event(id: 'old-1', title: 'Lama', actorUid: '').toJson(),
        ]),
        LocalStorageMigration.profileKey: jsonEncode({
          'uid': 'uid-a',
          'username': 'akun-a',
          'currentPassword': 'rahasia',
        }),
      });
      final prefs = await SharedPreferences.getInstance();

      final first = await LocalStorageMigration(prefs: prefs).run();
      expect(first.appliedSteps, [2, 3, 4, 5]);
      expect(first.toVersion, LocalStorageMigration.defaultCurrentVersion);
      expect(prefs.getInt(LocalStorageMigration.versionKey),
          LocalStorageMigration.defaultCurrentVersion);

      // Tidak ada password plaintext di penyimpanan mana pun.
      for (final key in prefs.getKeys()) {
        final value = prefs.get(key);
        if (value is! String) continue;
        expect(value, isNot(contains('rahasia')), reason: 'kunci $key');
      }

      final second = await LocalStorageMigration(prefs: prefs).run();
      expect(second.alreadyUpToDate, isTrue);
      expect(second.appliedSteps, isEmpty);
    });
  });
}
