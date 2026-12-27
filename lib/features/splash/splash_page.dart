import 'package:flutter/widgets.dart';

import '../../design_system/art/logo.dart';
import '../../design_system/art/vector.dart';
import '../../design_system/pressable.dart';
import '../../design_system/tokens.dart';

/// Abertura do app. Segue sozinha ao fim da animação; um toque pula.
final class SplashPage extends StatefulWidget {
  const SplashPage({required this.onDone, super.key});

  final VoidCallback onDone;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

final class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (splashSeconds * 1000).round()),
  )..addStatusListener(_onStatus);
  bool _done = false;

  void _onStatus(AnimationStatus status) {
    if (status.isCompleted) _finish();
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating) return;
    MediaQuery.disableAnimationsOf(context)
        ? WidgetsBinding.instance.addPostFrameCallback((_) => _finish())
        : _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: _finish,
    radius: 0,
    label: 'StolfApp, abrindo. Toque para ir direto à coleta',
    child: ColoredBox(
      color: AppColors.mata,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final seconds = _controller.value * splashSeconds;
          final name = splashName(seconds);
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 36,
            children: [
              VectorPicture(
                width: 220,
                height: 220,
                viewBox: const Rect.fromLTWH(2, 4, 120, 120),
                root: logoArt(seconds: seconds),
              ),
              Opacity(
                opacity: name.opacity,
                child: Transform.translate(
                  offset: Offset(0, name.dy),
                  child: Text.rich(
                    TextSpan(
                      text: 'Stolf',
                      style: appText(
                        40,
                        weight: FontWeight.w800,
                        color: AppColors.palha,
                        spacing: -1.1,
                        height: 1,
                      ),
                      children: const [
                        TextSpan(
                          text: 'App',
                          style: TextStyle(color: AppColors.brotoLight),
                        ),
                      ],
                    ),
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
