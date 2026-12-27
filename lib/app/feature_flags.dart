/// Recursos que podem ser ligados na compilação, com `--dart-define`.
final class FeatureFlags {
  const FeatureFlags({
    this.customEquipment = false,
    this.googleClientId = '',
    this.arcgisKey = '',
  });

  const FeatureFlags.fromBuild()
    : customEquipment = const bool.fromEnvironment('FEATURE_NOVO_EQUIPAMENTO'),
      googleClientId = const String.fromEnvironment('GOOGLE_CLIENT_ID'),
      arcgisKey = const String.fromEnvironment('ARCGIS_API_KEY');

  /// Cadastro de equipamentos.
  final bool customEquipment;

  /// Identificação do app no Google. Sem ela, o Google Drive aparece como
  /// "em breve".
  final String googleClientId;

  /// Chave da Esri para as imagens de satélite. Sem ela, o mapa mostra ruas.
  final String arcgisKey;
}
