import '../../state/app_state.dart';

/// O que o botão Registrar mostra.
sealed class RegisterView {
  const RegisterView(this.depthCm);

  final double depthCm;
}

/// Haste apoiada, antes do primeiro golpe.
final class InitialReading extends RegisterView {
  const InitialReading(super.depthCm);
}

final class NextImpact extends RegisterView {
  const NextImpact(super.depthCm, {required this.impact});
  final int impact;
}

/// Profundidade menor que a última leitura: o registro fica bloqueado.
final class DepthBelowLast extends RegisterView {
  const DepthBelowLast(super.depthCm, {required this.minimumCm});
  final double minimumCm;
}

RegisterView registerViewOf(Collecting draft) => switch ((
  draft.canRegister,
  draft.last,
)) {
  (false, _) => DepthBelowLast(draft.depthCm, minimumCm: draft.minimumDepthCm),
  (true, null) => InitialReading(draft.depthCm),
  (true, _) => NextImpact(draft.depthCm, impact: draft.nextImpact),
};
