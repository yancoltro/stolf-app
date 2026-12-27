import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../state/settings.dart';
import 'scene.dart';

final class LegendItem {
  const LegendItem({
    required this.color,
    required this.label,
    this.shortDetail = '',
    this.longDetail = '',
    this.outlined = false,
  });

  final Color color;
  final String label;

  /// Complemento na legenda horizontal.
  final String shortDetail;

  /// Complemento na legenda lateral.
  final String longDetail;

  /// Amostra de área (tracejada) em vez de cor cheia.
  final bool outlined;
}

const _swatch = 10.0;
const _textOffset = 14.0;
const _itemGap = 12.0;
const legendRowHeight = 15.0;
const _ink = Color(0xFF1E3A2A);
const _muted = Color(0xFF44584A);
const _outline = Color(0xFF8A5A35);

/// Quantas linhas a legenda horizontal ocupa.
int legendRowCount(int items, int perRow) =>
    math.max(1, (items / perRow).ceil());

/// Legenda horizontal, com cada linha centralizada em [centerX].
List<ChartMark> horizontalLegend(
  List<LegendItem> items, {
  required double centerX,
  required double top,
  required int perRow,
  required bool round,
  required TextMeasure measure,
}) {
  double widthOf(LegendItem item) =>
      _textOffset +
      measure(item.label, 9, FontWeight.w700) +
      (item.shortDetail.isEmpty
          ? 0
          : 3 + measure(item.shortDetail, 9, FontWeight.w400));
  final marks = <ChartMark>[];
  for (var row = 0; row * perRow < items.length; row++) {
    final inRow = items.skip(row * perRow).take(perRow).toList();
    final total =
        inRow.map(widthOf).fold(0.0, (a, b) => a + b) +
        _itemGap * (inRow.length - 1);
    var x = centerX - total / 2;
    final y = top + row * legendRowHeight;
    for (final item in inRow) {
      final labelWidth = measure(item.label, 9, FontWeight.w700);
      marks
        ..add(_swatchOf(item, x, y, round: round))
        ..add(
          LabelMark(
            item.label,
            Offset(x + _textOffset, y + 8.5),
            weight: FontWeight.w700,
            color: _ink,
          ),
        );
      if (item.shortDetail.isNotEmpty) {
        marks.add(
          LabelMark(
            item.shortDetail,
            Offset(x + _textOffset + labelWidth + 3, y + 8.5),
            color: _ink,
          ),
        );
      }
      x += widthOf(item) + _itemGap;
    }
  }
  return marks;
}

/// Legenda à direita do gráfico, um item por linha.
List<ChartMark> verticalLegend(
  List<LegendItem> items, {
  required double left,
  required double top,
  required double availableHeight,
  required bool round,
}) {
  final gap = math.min(30.0, availableHeight / math.max(1, items.length));
  return [
    for (final (index, item) in items.indexed) ...[
      _swatchOf(item, left, top + index * gap, round: round),
      LabelMark(
        item.label,
        Offset(left + _textOffset, top + index * gap + 8),
        weight: FontWeight.w700,
        color: _ink,
      ),
      if (item.longDetail.isNotEmpty)
        LabelMark(
          item.longDetail,
          Offset(left + _textOffset, top + index * gap + 18),
          size: 8,
          color: _muted,
        ),
    ],
  ];
}

ChartMark _swatchOf(
  LegendItem item,
  double x,
  double y, {
  required bool round,
}) => BoxMark(
  Rect.fromLTWH(x, y, _swatch, _swatch),
  radius: round && !item.outlined ? _swatch / 2 : 2,
  fill: item.color,
  stroke: item.outlined ? _outline : null,
  dash: item.outlined ? const [2, 2] : const [],
);

/// Espaço reservado para a legenda acima e abaixo do gráfico.
({double top, double bottom}) legendInsets(
  LegendPosition position, {
  required double topSpace,
  required double bottomSpace,
}) => switch (position) {
  LegendPosition.top => (top: topSpace, bottom: 0),
  LegendPosition.bottom => (top: 0, bottom: bottomSpace),
  LegendPosition.none || LegendPosition.right => (top: 0, bottom: 0),
};
