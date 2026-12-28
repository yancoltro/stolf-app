import 'package:flutter/widgets.dart';

import '../domain/soil_class.dart';

/// Paleta do campo, como na prancha de identidade.
abstract final class AppColors {
  static const mata = Color(0xFF1E3A2A);
  static const folha = Color(0xFF3F7A23);
  static const broto = Color(0xFF6BA539);
  static const terra = Color(0xFF8A5A35);
  static const palha = Color(0xFFF3F5EE);

  static const surface = Color(0xFFFFFFFF);
  static const textMuted = Color(0xFF44584A);
  static const textFaint = Color(0xFF5F7164);
  static const border = Color(0xFFD5DCCB);
  static const borderSoft = Color(0xFFE1E6D8);
  static const hairline = Color(0xFFEEF1E8);
  static const track = Color(0xFFEEF1E8);
  static const trackOff = Color(0xFFC5CDBA);
  static const leafTint = Color(0xFFE1ECD6);
  static const brotoLight = Color(0xFF8CC56B);
  static const onDarkMuted = Color(0xFFC8D8BE);
  static const dashed = Color(0xFFA9B59C);
  static const warning = Color(0xFF8A3B1E);
  static const scrim = Color(0x731E3A2A);
  static const cardShadow = Color(0x141E3A2A);
}

extension SoilClassColors on SoilClass {
  Color get color => switch (this) {
    SoilClass.low => const Color(0xFF8CC56B),
    SoilClass.moderate => const Color(0xFF3F7A23),
    SoilClass.high => const Color(0xFFD9A21B),
    SoilClass.veryHigh => const Color(0xFF8A3B1E),
  };

  /// Cor do texto sobre a cor da classe.
  Color get onColor => switch (this) {
    SoilClass.low || SoilClass.high => AppColors.mata,
    SoilClass.moderate || SoilClass.veryHigh => AppColors.surface,
  };
}

/// Cores da comparação entre pontos. Diferem também em luminosidade, para não
/// dependerem só do matiz.
const comparisonPalette = [
  Color(0xFF1E3A2A),
  Color(0xFF2F6FB0),
  Color(0xFFC2571A),
  Color(0xFF7B4FA0),
  Color(0xFF2A9D8F),
  Color(0xFFD14B8F),
  Color(0xFF8C9A1B),
  Color(0xFF7A4B2E),
  Color(0xFF62B4E8),
];

const appFontFamily = 'Manrope';
const monoFontFamily = 'JetBrainsMono';
const tabularFigures = [FontFeature.tabularFigures()];

/// Estilo de texto do app.
TextStyle appText(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = AppColors.mata,
  double? height,
  double spacing = 0,
  bool tabular = false,
}) => TextStyle(
  fontFamily: appFontFamily,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: spacing,
  fontFeatures: tabular ? tabularFigures : null,
  decoration: TextDecoration.none,
);

/// Largura a partir da qual o app usa menu lateral e telas em colunas.
const double wideBreakpoint = 900;

bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= wideBreakpoint;

/// Tela em pé, como a de um tablet na vertical: sobra altura, e o conteúdo fica
/// em uma coluna mesmo quando caberiam duas.
bool isUpright(BuildContext context) =>
    MediaQuery.orientationOf(context) == Orientation.portrait;
