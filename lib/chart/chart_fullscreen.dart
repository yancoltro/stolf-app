import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/format.dart';
import '../design_system/art/icons.dart';
import '../design_system/buttons.dart';
import '../design_system/pressable.dart';
import '../design_system/tokens.dart';
import 'chart_painter.dart';
import 'chart_view.dart';
import 'depth_window.dart';
import 'scene.dart';

const _doubleTap = Duration(milliseconds: 320);
const _buttonZoom = 1.5;
const _wheelZoom = 1.12;

/// Abre o gráfico em tela cheia, com zoom na profundidade.
Future<void> showChartFullscreen(
  BuildContext context, {
  required String label,
  required Widget header,
  required SceneBuilder buildScene,
  required double extentCm,
  required double minimumSpanCm,
}) => Navigator.of(context, rootNavigator: true).push(
  RawDialogRoute<void>(
    barrierDismissible: true,
    barrierLabel: 'Fechar tela cheia',
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => ChartFullscreen(
      label: label,
      header: header,
      buildScene: buildScene,
      extentCm: extentCm,
      minimumSpanCm: minimumSpanCm,
    ),
  ),
);

final class ChartFullscreen extends StatefulWidget {
  const ChartFullscreen({
    required this.label,
    required this.header,
    required this.buildScene,
    required this.extentCm,
    required this.minimumSpanCm,
    super.key,
  });

  final String label;
  final Widget header;
  final SceneBuilder buildScene;
  final double extentCm;
  final double minimumSpanCm;

  @override
  State<ChartFullscreen> createState() => _ChartFullscreenState();
}

final class _ChartFullscreenState extends State<ChartFullscreen> {
  late DepthWindow _window = DepthWindow.full(widget.extentCm);
  late DepthWindow _gestureStart = _window;
  double _gestureAnchorCm = 0;
  double? _tipDepthCm;
  DateTime? _lastTap;

  void _zoom(double factor, double anchorCm, {DepthWindow? from}) => setState(
    () => _window = (from ?? _window).zoomed(
      factor,
      anchorCm: anchorCm.clamp(0, widget.extentCm),
      extentCm: widget.extentCm,
      minimumSpanCm: widget.minimumSpanCm,
    ),
  );

  void _move(double deltaCm) => setState(
    () => _window = _window.moved(deltaCm, extentCm: widget.extentCm),
  );

  void _showAll() => setState(() {
    _window = DepthWindow.full(widget.extentCm);
    _tipDepthCm = null;
  });

  /// Toque mostra ou esconde o valor da camada. Dois toques seguidos voltam a
  /// mostrar tudo.
  void _onTap(double depthCm) {
    final now = DateTime.now();
    final previous = _lastTap;
    if (previous != null && now.difference(previous) < _doubleTap) {
      _lastTap = null;
      _showAll();
      return;
    }
    _lastTap = now;
    setState(() {
      final shown = _tipDepthCm;
      final current = shown == null ? null : _titleAt(shown);
      final touched = _titleAt(depthCm);
      _tipDepthCm = touched == null || touched == current ? null : depthCm;
    });
  }

  String? _titleAt(double depthCm) => widget
      .buildScene(const Size(300, 300), window: _window, tipDepthCm: depthCm)
      .tip
      ?.title;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        _move(_window.spanCm / 8);
      case LogicalKeyboardKey.arrowUp:
        _move(-_window.spanCm / 8);
      case LogicalKeyboardKey.add || LogicalKeyboardKey.equal:
        _zoom(1 / _buttonZoom, _window.middleCm);
      case LogicalKeyboardKey.minus:
        _zoom(_buttonZoom, _window.middleCm);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    scopesRoute: true,
    namesRoute: true,
    explicitChildNodes: true,
    child: AppSurface(
      color: AppColors.surface,
      child: SafeArea(
        child: Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                child: Column(
                  spacing: 8,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Semantics(
                            container: true,
                            child: widget.header,
                          ),
                        ),
                        AppIconButton(
                          icon: AppIcon.close,
                          label: 'Fechar tela cheia',
                          color: AppColors.mata,
                          background: AppColors.track,
                          iconSize: 18,
                          weight: 2.4,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    Expanded(child: LayoutBuilder(builder: _buildChart)),
                    _buildControls(),
                    Semantics(
                      container: true,
                      child: Text(
                        'Pinça ou rolagem do mouse para zoom · arraste para '
                        'mover · toque para ver o valor · toque duplo volta',
                        textAlign: TextAlign.center,
                        style: appText(11, color: AppColors.textFaint),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildChart(BuildContext context, BoxConstraints constraints) {
    final size = constraints.biggest;
    final scale = chartScaleFor(size.width);
    final scene = widget.buildScene(
      size / scale,
      window: _window,
      tipDepthCm: _tipDepthCm,
    );
    double depthAt(double dy) => scene.depthAt(dy / scale);
    return Listener(
      onPointerSignal: (signal) => switch (signal) {
        PointerScrollEvent(:final scrollDelta, :final localPosition) => _zoom(
          scrollDelta.dy > 0 ? _wheelZoom : 1 / _wheelZoom,
          depthAt(localPosition.dy),
        ),
        PointerScaleEvent(scale: final factor, :final localPosition) => _zoom(
          1 / factor,
          depthAt(localPosition.dy),
        ),
        _ => null,
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeUpDown,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) => _onTap(depthAt(details.localPosition.dy)),
          onScaleStart: (details) {
            _gestureStart = _window;
            _gestureAnchorCm = depthAt(details.localFocalPoint.dy);
          },
          onScaleUpdate: (details) => details.pointerCount > 1
              ? _zoom(
                  1 / details.scale.clamp(0.05, 20),
                  _gestureAnchorCm,
                  from: _gestureStart,
                )
              : _move(
                  -details.focalPointDelta.dy /
                      scale /
                      scene.plot.height *
                      _window.spanCm,
                ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Semantics(
                container: true,
                image: true,
                label: 'Resistência à penetração em MPa por profundidade em cm',
                child: CustomPaint(size: size, painter: ChartPainter(scene)),
              ),
              if (scene.tip case final tip?)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomSingleChildLayout(
                      delegate: _BelowBand(tip.band.bottom * scale + 8),
                      child: _TipCard(tip),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControls() => Row(
    spacing: 8,
    children: [
      StepButton(
        icon: AppIcon.minus,
        label: 'Diminuir zoom',
        height: 44,
        width: 48,
        onPressed: () => _zoom(_buttonZoom, _window.middleCm),
      ),
      Expanded(
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            depthRange(_window.fromCm, _window.toCm),
            textAlign: TextAlign.center,
            style: appText(14, weight: FontWeight.w800, tabular: true),
          ),
        ),
      ),
      StepButton(
        icon: AppIcon.plus,
        label: 'Aumentar zoom',
        height: 44,
        width: 48,
        onPressed: () => _zoom(1 / _buttonZoom, _window.middleCm),
      ),
      AppButton(
        text: 'Ver tudo',
        height: 44,
        fontSize: 13,
        radius: 14,
        onPressed: _showAll,
      ),
    ],
  );
}

/// Centraliza na horizontal e encosta logo abaixo da camada tocada, sem sair
/// da área do gráfico.
final class _BelowBand extends SingleChildLayoutDelegate {
  const _BelowBand(this.top);

  final double top;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (size.width - childSize.width) / 2,
    top.clamp(0, (size.height - childSize.height).clamp(0, double.infinity)),
  );

  @override
  bool shouldRelayout(_BelowBand oldDelegate) => oldDelegate.top != top;
}

final class _TipCard extends StatelessWidget {
  const _TipCard(this.tip);

  final ChartTip tip;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: Container(
      width: 250,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.mata,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D1E3A2A),
            offset: Offset(0, 8),
            blurRadius: 22,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            tip.title,
            style: appText(
              13,
              weight: FontWeight.w800,
              color: AppColors.onDarkMuted,
            ),
          ),
          for (final row in tip.rows)
            Row(
              spacing: 8,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: row.dot,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                  ),
                ),
                if (row.name.isNotEmpty) _strong(row.name),
                _strong(row.value),
                Expanded(
                  child: Text(
                    row.soilClass,
                    textAlign: TextAlign.right,
                    style: appText(13, color: AppColors.onDarkMuted),
                  ),
                ),
              ],
            ),
          if (tip.footnote case final footnote?)
            Text(footnote, style: appText(13, color: AppColors.onDarkMuted)),
        ],
      ),
    ),
  );

  Widget _strong(String text) => Text(
    text,
    style: appText(
      15,
      weight: FontWeight.w700,
      color: AppColors.surface,
      tabular: true,
    ),
  );
}
