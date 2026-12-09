// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';

/// Web: trigger a browser file download via Blob + AnchorElement.
Future<void> savePdfPlatform({
  required BuildContext context,
  required Uint8List bytes,
  required String fileName,
}) async {
  final sanitized = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  final blob = html.Blob([bytes], 'application/pdf');
  final url = html.Url.createObjectUrlFromBlob(blob);
  // ignore: unused_local_variable
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', sanitized)
    ..click();
  html.Url.revokeObjectUrl(url);

  if (!context.mounted) return;
  final semantic = context.semantic;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Icon(Icons.picture_as_pdf, color: semantic.onSuccess, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'PDF berhasil diunduh ke folder Downloads browser Anda.',
              style: TextStyle(color: semantic.onSuccess),
            ),
          ),
        ],
      ),
      backgroundColor: semantic.success,
      duration: const Duration(seconds: 4),
    ),
  );
}
