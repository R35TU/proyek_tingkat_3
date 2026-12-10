import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Judul mengikuti commit terbaru pada web/index.html ("Pengawasan").
  const expectedTitle = 'SAKA-REP | Sistem Informasi Pengawasan';
  const expectedDescription =
      'SAKA-REP adalah sistem informasi pelaporan dan monitoring proyek konstruksi jalan oleh CV. Tata Saka Konsultan.';
  // web/index.html memakai deskripsi tanpa kata "jalan" sejak commit terbaru.
  const indexDescription =
      'SAKA-REP adalah sistem informasi pelaporan dan monitoring proyek konstruksi oleh CV. Tata Saka Konsultan.';

  group('Web SEO & PWA Identity Metadata', () {
    test('web/index.html defines SAKA-REP SEO, Open Graph, Twitter Card, favicon, and preserved base href', () {
      final html = File('web/index.html').readAsStringSync();

      expect(html, contains('<base href="\$FLUTTER_BASE_HREF">'));
      expect(html, contains('<title>$expectedTitle</title>'));
      expect(
        html,
        contains('<meta name="description" content="$indexDescription">'),
      );
      expect(html, contains('<meta name="application-name" content="SAKA-REP">'));
      expect(html, contains('<meta name="robots" content="index, follow">'));
      expect(html, contains('<link rel="canonical" href="https://lapakdir.com/">'));

      // Open Graph
      expect(html, contains('<meta property="og:type" content="website">'));
      expect(html, contains('<meta property="og:site_name" content="SAKA-REP">'));
      expect(html, contains('<meta property="og:locale" content="id_ID">'));
      expect(html, contains('<meta property="og:url" content="https://lapakdir.com/">'));
      expect(html, contains('<meta property="og:title" content="$expectedTitle">'));
      expect(
        html,
        contains('<meta property="og:description" content="$indexDescription">'),
      );
      expect(
        html,
        contains('<meta property="og:image" content="https://lapakdir.com/icons/Icon-512.png">'),
      );

      // Twitter Card
      expect(html, contains('<meta name="twitter:card" content="summary">'));
      expect(html, contains('<meta name="twitter:title" content="$expectedTitle">'));
      expect(
        html,
        contains('<meta name="twitter:description" content="$indexDescription">'),
      );
      expect(
        html,
        contains('<meta name="twitter:image" content="https://lapakdir.com/icons/Icon-512.png">'),
      );

      // PWA iOS title & favicon
      expect(
        html,
        contains('<meta name="apple-mobile-web-app-title" content="SAKA-REP">'),
      );
      expect(html, contains('href="favicon.png"'));
      expect(File('web/favicon.png').existsSync(), isTrue);

      // No leftover Flutter defaults
      expect(html, isNot(contains('A new Flutter project.')));
      expect(html, isNot(contains('tata_saka_app')));
    });

    test('web/manifest.json defines official SAKA-REP PWA metadata', () {
      final raw = File('web/manifest.json').readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      expect(decoded['name'], 'SAKA-REP');
      expect(decoded['short_name'], 'SAKA-REP');
      expect(decoded['description'], expectedDescription);
      expect(raw, isNot(contains('A new Flutter project.')));
      expect(raw, isNot(contains('tata_saka_app')));
    });

    test('pubspec.yaml uses official SAKA-REP description', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains(expectedDescription));
      expect(pubspec, isNot(contains('A new Flutter project.')));
    });
  });
}
