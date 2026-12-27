import 'dart:convert';

import 'package:share_plus/share_plus.dart';

import '../domain/export_table.dart';
import 'file_exporter.dart';

FileExporter createFileExporter() => const _ShareSheetExporter();

/// Folha de compartilhar do sistema.
final class _ShareSheetExporter implements FileExporter {
  const _ShareSheetExporter();

  @override
  Future<ExportOutcome> export(List<ExportFile> files) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            for (final file in files)
              XFile.fromData(utf8.encode(file.content), mimeType: 'text/csv'),
          ],
          fileNameOverrides: [for (final file in files) file.name],
        ),
      );
      return switch (result.status) {
        ShareResultStatus.success ||
        ShareResultStatus.unavailable => ExportOutcome.shared,
        ShareResultStatus.dismissed => ExportOutcome.cancelled,
      };
    } on Object {
      return ExportOutcome.failed;
    }
  }
}
