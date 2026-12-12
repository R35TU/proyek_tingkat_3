import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:tata_saka_app/services/pdf_report_service.dart';
import 'package:tata_saka_app/core/theme/app_theme.dart';
import 'package:tata_saka_app/widgets/responsive_layout.dart';
import 'package:tata_saka_app/widgets/saka_ui_components.dart';
import 'package:tata_saka_app/widgets/web_dashboard_layout.dart';

class PdfViewerScreen extends StatelessWidget {
  final String title;
  final Future<Uint8List> Function() buildPdf;
  final String fileName;
  final PdfPageFormat pageFormat;

  const PdfViewerScreen({
    super.key,
    required this.title,
    required this.buildPdf,
    required this.fileName,
    this.pageFormat = PdfPageFormat.a4,
  });

  Future<void> _handleDownload(BuildContext context, Uint8List bytes) async {
    final safeFileName = fileName.endsWith('.pdf') ? fileName : '$fileName.pdf';

    if (context.mounted) {
      await PdfReportService.downloadAndOpenPdf(
        context: context,
        bytes: bytes,
        fileName: safeFileName,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = ResponsiveBreakpoints.isDesktop(context);
    final colorScheme = context.colorScheme;
    final semantic = context.semantic;

    final downloadButton = IconButton(
      tooltip: 'Simpan / Buka File PDF',
      icon: const Icon(Icons.file_download_outlined),
      onPressed: () async {
        try {
          final bytes = await buildPdf();
          if (context.mounted) {
            await _handleDownload(context, bytes);
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Gagal menyimpan PDF: $e',
                  style: TextStyle(color: semantic.onDanger),
                ),
                backgroundColor: semantic.danger,
              ),
            );
          }
        }
      },
    );

    final mainBody = PdfPreview(
      build: (format) => buildPdf(),
      initialPageFormat: pageFormat,
      pdfFileName: fileName,
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      maxPageWidth: 700,
      scrollViewDecoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
      ),
      pdfPreviewPageDecoration: BoxDecoration(
        color: semantic.documentPaper,
        border: Border.all(color: colorScheme.outline),
        boxShadow: context.isDarkMode
            ? const []
            : [
                BoxShadow(
                  color: colorScheme.onSurface.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      actionBarTheme: PdfActionBarTheme(
        backgroundColor: colorScheme.surface,
        iconColor: colorScheme.onSurface,
        textStyle: TextStyle(color: colorScheme.onSurface),
        elevation: 0,
      ),
      loadingWidget: const SakaLoadingState(
        message: 'Menyiapkan Pratinjau Dokumen PDF...',
      ),
      onError: (errContext, error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                color: errContext.semantic.danger,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                'Gagal memuat pratinjau PDF: $error',
                textAlign: TextAlign.center,
                style: TextStyle(color: errContext.semantic.danger),
              ),
            ],
          ),
        ),
      ),
      actions: [
        PdfPreviewAction(
          icon: const Icon(Icons.download_rounded),
          onPressed: (actionContext, buildPdfCallback, previewPageFormat) async {
            try {
              final bytes = await buildPdfCallback(previewPageFormat);
              if (actionContext.mounted) {
                await _handleDownload(actionContext, bytes);
              }
            } catch (e) {
              if (actionContext.mounted) {
                ScaffoldMessenger.of(actionContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Gagal mengunduh PDF: $e',
                      style: TextStyle(color: actionContext.semantic.onDanger),
                    ),
                    backgroundColor: actionContext.semantic.danger,
                  ),
                );
              }
            }
          },
        ),
      ],
    );

    if (isDesktop) {
      return WebDashboardLayout(
        title: title,
        activeMenu: 'laporan',
        showBackButton: true,
        actions: [downloadButton],
        child: mainBody,
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colorScheme.outline),
        ),
        actions: [downloadButton],
      ),
      body: mainBody,
    );
  }
}
