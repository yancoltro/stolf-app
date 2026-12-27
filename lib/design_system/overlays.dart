import 'dart:async';

import 'package:flutter/widgets.dart';

import 'art/icons.dart';
import 'buttons.dart';
import 'pressable.dart';
import 'tokens.dart';

const _sheetMaxWidth = 460.0;

/// Abre uma folha: presa embaixo no celular e centralizada em telas largas.
/// Tocar fora ou apertar Esc fecha.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String label,
  required WidgetBuilder builder,
}) => Navigator.of(context, rootNavigator: true).push(
  RawDialogRoute<T>(
    barrierDismissible: true,
    barrierLabel: 'Fechar',
    barrierColor: AppColors.scrim,
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) => _SheetFrame(label: label, builder: builder),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return isWide(context)
          ? FadeTransition(opacity: curved, child: child)
          : SlideTransition(
              position: Tween(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            );
    },
  ),
);

final class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.label, required this.builder});

  final String label;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final media = MediaQuery.of(context);
    return Align(
      alignment: wide ? Alignment.center : Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: wide ? _sheetMaxWidth : 640,
            maxHeight: media.size.height * (wide ? 0.88 : 0.92),
          ),
          child: Semantics(
            label: label,
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            child: AppSurface(
              color: AppColors.surface,
              borderRadius: wide
                  ? BorderRadius.circular(24)
                  : const BorderRadius.vertical(top: Radius.circular(24)),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                  child: Builder(builder: builder),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Título de uma folha de configurações, com o botão Pronto.
final class SheetHeader extends StatelessWidget {
  const SheetHeader({required this.title, this.trailing, super.key});

  final String title;

  /// Conteúdo logo após o título.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Row(
          spacing: 2,
          children: [
            Flexible(
              child: Semantics(
                header: true,
                child: Text(title, style: appText(19, weight: FontWeight.w800)),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
      AppButton(
        text: 'Pronto',
        tone: ButtonTone.ghost,
        height: 40,
        padding: 6,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}

/// Aviso curto no rodapé. Some sozinho ou com OK.
void showToast(
  BuildContext context, {
  required String title,
  String? message,
  bool success = true,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _Toast(
      title: title,
      message: message,
      success: success,
      onClose: entry.remove,
    ),
  );
  overlay.insert(entry);
}

final class _Toast extends StatefulWidget {
  const _Toast({
    required this.title,
    required this.message,
    required this.success,
    required this.onClose,
  });

  final String title;
  final String? message;
  final bool success;
  final VoidCallback onClose;

  @override
  State<_Toast> createState() => _ToastState();
}

final class _ToastState extends State<_Toast> {
  late final Timer _timer = Timer(const Duration(seconds: 6), _close);
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _timer;
  }

  void _close() {
    if (_closed) return;
    _closed = true;
    _timer.cancel();
    widget.onClose();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 16,
    right: 16,
    bottom: 84 + MediaQuery.paddingOf(context).bottom,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Semantics(
          liveRegion: true,
          container: true,
          child: AppSurface(
            color: AppColors.mata,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                spacing: 12,
                children: [
                  AppIconView(
                    widget.success ? AppIcon.check : AppIcon.info,
                    color: AppColors.brotoLight,
                    weight: widget.success ? 3 : 2.2,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: appText(
                            14,
                            weight: FontWeight.w700,
                            color: AppColors.surface,
                          ),
                        ),
                        if (widget.message case final message?)
                          Text(
                            message,
                            style: appText(12, color: AppColors.onDarkMuted),
                          ),
                      ],
                    ),
                  ),
                  Pressable(
                    onPressed: _close,
                    radius: 12,
                    label: 'OK',
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      child: Text(
                        'OK',
                        style: appText(
                          14,
                          weight: FontWeight.w800,
                          color: AppColors.brotoLight,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
