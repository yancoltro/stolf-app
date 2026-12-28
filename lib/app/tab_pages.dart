import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../design_system/drag_correction.dart';
import '../design_system/tokens.dart';

/// Abas lado a lado, na ordem do menu. No celular, arrastar a tela para os
/// lados leva à aba vizinha, que acompanha o dedo.
final class TabPages extends StatefulWidget {
  const TabPages({
    required this.current,
    required this.onSwiped,
    required this.children,
    super.key,
  });

  final int current;

  /// Chamado quando o arraste termina em outra aba.
  final ValueChanged<int> onSwiped;
  final List<Widget> children;

  @override
  State<TabPages> createState() => _TabPagesState();
}

final class _TabPagesState extends State<TabPages> {
  late final PageController _pages = PageController(
    initialPage: widget.current,
  );
  ScrollHoldController? _hold;
  Drag? _drag;

  /// Último movimento do dedo, com o sinal do sentido.
  double _lastMove = 0;
  double _downAt = 0;

  @override
  void didUpdateWidget(TabPages old) {
    super.didUpdateWidget(old);
    // Ao fim de um arraste, a página já está no lugar.
    if (old.current != widget.current &&
        _pages.page?.round() != widget.current) {
      _pages.jumpToPage(widget.current);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _configure(_TabSwipeRecognizer recognizer) => recognizer
    ..onDown = ((details) {
      _downAt = details.globalPosition.dx;
      _hold = _pages.position.hold(() => _hold = null);
    })
    ..onStart = _start
    ..onUpdate = _move
    ..onEnd = _release
    ..onCancel = () {
      _hold?.cancel();
      _drag?.cancel();
    };

  void _start(DragStartDetails details) {
    _drag = _pages.position.drag(details, () => _drag = null);
    final skipped = skippedMove(
      downAt: _downAt,
      startedAt: details.globalPosition.dx,
    );
    if (skipped != 0) {
      _move(
        DragUpdateDetails(
          globalPosition: details.globalPosition,
          sourceTimeStamp: details.sourceTimeStamp,
          delta: Offset(skipped, 0),
          primaryDelta: skipped,
        ),
      );
    }
  }

  void _move(DragUpdateDetails details) {
    if (details.delta.dx != 0) _lastMove = details.delta.dx;
    _drag?.update(details);
  }

  void _release(DragEndDetails details) {
    final velocity = trustedVelocity(
      estimated: details.primaryVelocity ?? 0,
      lastMove: _lastMove,
    );
    _drag?.end(
      DragEndDetails(
        velocity: Velocity(pixelsPerSecond: Offset(velocity, 0)),
        primaryVelocity: velocity,
      ),
    );
  }

  /// Só vale quando a página para inteira na tela. Um dedo que segura a
  /// página no meio do caminho também encerra a rolagem.
  bool _onScrollEnd(ScrollEndNotification notification) {
    if (notification.metrics case PageMetrics(:final page?)) {
      final index = page.round();
      if ((page - index).abs() < 0.01 && index != widget.current) {
        widget.onSwiped(index);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    excludeFromSemantics: true,
    gestures: {
      if (!isWide(context))
        _TabSwipeRecognizer:
            GestureRecognizerFactoryWithHandlers<_TabSwipeRecognizer>(
              _TabSwipeRecognizer.new,
              _configure,
            ),
    },
    child: NotificationListener<ScrollEndNotification>(
      onNotification: _onScrollEnd,
      child: PageView(
        controller: _pages,
        // O arraste vem do reconhecedor acima, que sabe onde não começar.
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final (index, child) in widget.children.indexed)
            _TabPage(active: index == widget.current, child: child),
        ],
      ),
    ),
  );
}

/// Mantém a aba como estava enquanto ela está fora da tela.
final class _TabPage extends StatefulWidget {
  const _TabPage({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_TabPage> createState() => _TabPageState();
}

final class _TabPageState extends State<_TabPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ExcludeFocus(
      excluding: !widget.active,
      child: TickerMode(enabled: widget.active, child: widget.child),
    );
  }
}

/// Área com arraste próprio: um gesto que começa nela não troca de aba.
final class TabSwipeBarrier extends StatelessWidget {
  const TabSwipeBarrier({required this.child, super.key});

  final Widget child;

  static const _mark = #tabSwipeBarrier;

  static bool _covers(PointerEvent event) {
    final hits = HitTestResult();
    WidgetsBinding.instance.hitTestInView(hits, event.position, event.viewId);
    return hits.path.any(
      (entry) => switch (entry.target) {
        RenderMetaData(metaData: _mark) => true,
        _ => false,
      },
    );
  }

  @override
  Widget build(BuildContext context) => MetaData(metaData: _mark, child: child);
}

final class _TabSwipeRecognizer extends HorizontalDragGestureRecognizer {
  _TabSwipeRecognizer()
    : super(
        supportedDevices: const {
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
        },
      );

  @override
  bool isPointerAllowed(PointerEvent event) =>
      super.isPointerAllowed(event) && !TabSwipeBarrier._covers(event);
}
