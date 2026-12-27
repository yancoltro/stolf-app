import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/format.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/art/stolf_art.dart';
import '../../design_system/art/vector.dart';
import '../../design_system/buttons.dart';
import '../../design_system/pressable.dart';
import '../../design_system/tokens.dart';
import '../../domain/profile.dart';
import '../../domain/survey.dart';
import '../../state/app_event.dart';
import '../../state/app_state.dart';

/// Conclusão do ponto: a animação do golpe e, em seguida, o resumo.
///
/// O ponto já está gravado quando a animação começa. Ela só toca para pontos
/// concluídos agora, não ao reabrir o app com o resumo pendente.
final class PointSavedOverlay extends StatefulWidget {
  const PointSavedOverlay({required this.onSeeMap, super.key});

  final ValueChanged<SamplePoint> onSeeMap;

  @override
  State<PointSavedOverlay> createState() => _PointSavedOverlayState();
}

final class _PointSavedOverlayState extends State<PointSavedOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _strike = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (strikeSeconds * 1000).round()),
  )..addStatusListener(_onStrikeStatus);
  CollectStage? _previous;
  bool _striking = false;

  void _onStrikeStatus(AnimationStatus status) {
    if (status.isCompleted) _endStrike();
  }

  void _endStrike() {
    if (!mounted || !_striking) return;
    _strike.stop();
    setState(() => _striking = false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stage = context.appState.stage;
    final previous = _previous;
    _previous = stage;
    if (previous is Collecting && stage is PointSaved) {
      if (MediaQuery.disableAnimationsOf(context)) return;
      _striking = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _strike.forward(from: 0);
      });
    } else if (stage is Collecting) {
      _striking = false;
      _strike.stop();
    }
  }

  @override
  void dispose() {
    _strike.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.appState;
    final point = switch (state.stage) {
      Collecting() => null,
      PointSaved(:final pointId) =>
        state.points.where((p) => p.id == pointId).firstOrNull,
    };
    if (point == null) return const SizedBox.shrink();
    return BlockSemantics(
      child: _striking
          ? _Strike(animation: _strike, point: point, onSkip: _endStrike)
          : _Summary(
              point: point,
              fieldName: state.fields
                  .firstWhere((field) => field.id == point.fieldId)
                  .name,
              onSeeMap: () => widget.onSeeMap(point),
            ),
    );
  }
}

final class _Strike extends StatelessWidget {
  const _Strike({
    required this.animation,
    required this.point,
    required this.onSkip,
  });

  final Animation<double> animation;
  final SamplePoint point;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onSkip,
    radius: 0,
    label: 'Ponto ${pointLabel(point.number)} concluído. Pular animação',
    child: ColoredBox(
      color: AppColors.mata,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final seconds = animation.value * strikeSeconds;
          final message = Curves.easeOut.transform(
            progressAt(seconds, delay: strikeMessageAt, duration: 0.35),
          );
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 18,
            children: [
              VectorPicture(
                width: 330,
                height: 363,
                viewBox: stolfStrikeViewBox,
                root: stolfStrike(seconds),
              ),
              Opacity(
                opacity: message,
                child: Transform.translate(
                  offset: Offset(0, 12 * (1 - message)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 10,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.folha,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(9),
                          child: AppIconView(
                            AppIcon.check,
                            color: AppColors.surface,
                            weight: 3,
                          ),
                        ),
                      ),
                      Text(
                        '${pointLabel(point.number)} salvo',
                        style: appText(
                          24,
                          weight: FontWeight.w800,
                          color: AppColors.palha,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

final class _Summary extends StatelessWidget {
  const _Summary({
    required this.point,
    required this.fieldName,
    required this.onSeeMap,
  });

  final SamplePoint point;
  final String fieldName;
  final VoidCallback onSeeMap;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final label = pointLabel(point.number);
    final place = switch (point.location) {
      null => 'sem GPS',
      final location =>
        '${coordinate(location.latitude)}; ${coordinate(location.longitude)}',
    };
    final peak = standardPeakOf(point.profile);
    void reopen() => context.dispatch(const PointReopened());
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): reopen},
      child: FocusScope(
        autofocus: true,
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: 'Voltar ao ponto',
                onTap: reopen,
                child: GestureDetector(
                  excludeFromSemantics: true,
                  onTap: reopen,
                  child: const ColoredBox(color: AppColors.scrim),
                ),
              ),
            ),
            Align(
              alignment: wide ? Alignment.center : Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 440 : 640),
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  label: '$label salvo',
                  child: AppSurface(
                    color: AppColors.surface,
                    borderRadius: wide
                        ? BorderRadius.circular(24)
                        : const BorderRadius.vertical(top: Radius.circular(24)),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 14,
                          children: [
                            _heading(label, place, reopen),
                            Row(
                              spacing: 8,
                              children: [
                                _Figure('Golpes', '${point.impacts}'),
                                _Figure(
                                  'Profundidade',
                                  '${compact(point.maxDepthCm)} cm',
                                ),
                                _Figure(
                                  'Pico',
                                  peak == null
                                      ? '—'
                                      : megapascals(peak.megapascals),
                                ),
                              ],
                            ),
                            AppButton(
                              text: 'Coletar ${pointLabel(point.number + 1)}',
                              height: 54,
                              fontSize: 16,
                              onPressed: () =>
                                  context.dispatch(const NextPointStarted()),
                            ),
                            AppButton(
                              text: 'Ver no mapa',
                              tone: ButtonTone.ghost,
                              height: 44,
                              onPressed: onSeeMap,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String label, String place, VoidCallback reopen) => Row(
    spacing: 12,
    children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.leafTint,
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: EdgeInsets.all(10),
          child: AppIconView(
            AppIcon.check,
            size: 24,
            color: AppColors.folha,
            weight: 3,
          ),
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label salvo', style: appText(20, weight: FontWeight.w800)),
            Text(
              '$fieldName · $place',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: appText(13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
      AppButton(
        text: 'Desfazer',
        label: 'Desfazer conclusão e voltar ao ponto',
        icon: AppIcon.undo,
        tone: ButtonTone.outline,
        height: 40,
        radius: 20,
        fontSize: 13,
        onPressed: reopen,
      ),
    ],
  );
}

final class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.palha,
        borderRadius: BorderRadius.circular(12),
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: appText(11, color: AppColors.textMuted)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: appText(20, weight: FontWeight.w800, tabular: true),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
