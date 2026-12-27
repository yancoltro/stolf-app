/// Formatação em pt-BR. Só funções puras.
library;

/// Número com casas fixas e vírgula decimal: `decimal(4.6, 1)` → `4,6`.
String decimal(double value, int digits) =>
    value.toStringAsFixed(digits).replaceAll('.', ',');

/// Número com até uma casa, sem `,0` no fim: `23.0` → `23`, `12.5` → `12,5`.
String compact(double value) {
  final rounded = (value * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : decimal(rounded, 1);
}

/// Resistência com unidade: `4,6 MPa`.
String megapascals(double value) => '${decimal(value, 1)} MPa';

/// Intervalo de profundidade: `15–20 cm`.
String depthRange(double from, double to) =>
    '${compact(from)}–${compact(to)} cm';

/// Rótulo do ponto no padrão do app: `P-08`, `P-112`.
String pointLabel(int number) => 'P-${number.toString().padLeft(2, '0')}';

/// Coordenada com quatro casas: `-22,7251`.
String coordinate(double value) => decimal(value, 4);

/// `1 ponto`, `8 pontos`.
String counted(int amount, String singular, String plural) =>
    '$amount ${amount == 1 ? singular : plural}';

/// Lê um número digitado com vírgula ou ponto. Texto inválido vira `null`.
double? parseDecimal(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  return value != null && value.isFinite ? value : null;
}
