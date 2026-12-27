/// Endereços das telas.
abstract final class Routes {
  static const splash = '/';
  static const collect = '/coletar';
  static const reports = '/relatorios';
  static const equipment = '/equipamentos';
  static const newEquipment = '/equipamentos/novo';
  static const export = '/exportar';
  static const about = '/sobre';

  /// Parâmetro com o ponto que o relatório já abre escolhido.
  static const pointParameter = 'ponto';

  static String fieldReport(String fieldId, {String? pointId}) => Uri(
    pathSegments: ['', 'relatorios', fieldId],
    queryParameters: pointId == null ? null : {pointParameter: pointId},
  ).toString();
}
