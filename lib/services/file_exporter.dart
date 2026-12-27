import '../domain/export_table.dart';

export 'file_exporter_io.dart'
    if (dart.library.js_interop) 'file_exporter_web.dart';

/// Como terminou a entrega dos arquivos.
enum ExportOutcome { shared, downloaded, cancelled, failed }

/// Entrega arquivos ao usuário: folha de compartilhar ou download.
abstract interface class FileExporter {
  Future<ExportOutcome> export(List<ExportFile> files);
}
