/// Recursos que podem ser ligados na compilação, com `--dart-define`.
final class FeatureFlags {
  const FeatureFlags({this.customEquipment = false, this.googleClientId = ''});

  const FeatureFlags.fromBuild()
    : customEquipment = const bool.fromEnvironment('FEATURE_NOVO_EQUIPAMENTO'),
      googleClientId = const String.fromEnvironment('GOOGLE_CLIENT_ID');

  /// Cadastro de equipamentos.
  final bool customEquipment;

  /// Identificação do app no Google. Sem ela, o Google Drive aparece como
  /// "em breve".
  final String googleClientId;

  bool get googleDrive => googleClientId.isNotEmpty;
}
