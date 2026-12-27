import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import '../domain/export_table.dart';
import 'file_exporter.dart';

FileExporter createFileExporter() => const _BrowserExporter();

/// Página que hospeda o app e salva os arquivos por conta própria. Serve para
/// ambientes em que o download direto é bloqueado.
@JS('stolfHost')
external _StolfHost? get _host;

extension type _StolfHost(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> saveFile(String name, String content);
}

/// No celular abre a folha de compartilhar. No computador baixa o arquivo.
final class _BrowserExporter implements FileExporter {
  const _BrowserExporter();

  @override
  Future<ExportOutcome> export(List<ExportFile> files) async {
    try {
      final host = _host;
      if (host != null) return await _saveWithHost(host, files);
      if (web.window.matchMedia('(pointer: coarse)').matches) {
        final shared = await _share(files);
        if (shared != null) return shared;
      }
      return _download(files);
    } on Object {
      return ExportOutcome.failed;
    }
  }

  Future<ExportOutcome> _saveWithHost(
    _StolfHost host,
    List<ExportFile> files,
  ) async {
    for (final file in files) {
      final saved = await host.saveFile(file.name, file.content).toDart;
      if (!saved.toDart) return ExportOutcome.cancelled;
    }
    return ExportOutcome.downloaded;
  }

  /// `null` quando o navegador não compartilha arquivos.
  Future<ExportOutcome?> _share(List<ExportFile> files) async {
    final navigator = web.window.navigator;
    if (!navigator.has('canShare')) return null;
    final data = web.ShareData(
      files: [
        for (final file in files)
          web.File(
            [file.content.toJS].toJS,
            file.name,
            web.FilePropertyBag(type: 'text/csv'),
          ),
      ].toJS,
    );
    if (!navigator.canShare(data)) return null;
    try {
      await navigator.share(data).toDart;
      return ExportOutcome.shared;
    } on Object catch (error) {
      return '$error'.contains('AbortError') ? ExportOutcome.cancelled : null;
    }
  }

  ExportOutcome _download(List<ExportFile> files) {
    for (final file in files) {
      final url = web.URL.createObjectURL(
        web.Blob(
          [file.content.toJS].toJS,
          web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
        ),
      );
      final anchor = web.HTMLAnchorElement()
        ..href = url
        ..download = file.name;
      web.document.body!.appendChild(anchor);
      anchor
        ..click()
        ..remove();
      // O navegador ainda pode estar lendo o arquivo logo após o clique.
      Future.delayed(
        const Duration(seconds: 30),
        () => web.URL.revokeObjectURL(url),
      );
    }
    return ExportOutcome.downloaded;
  }
}
