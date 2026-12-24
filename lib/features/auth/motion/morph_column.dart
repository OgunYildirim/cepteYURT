import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// [MorphColumn] içindeki bir satır; önceki ve sonraki düzendeki üst boşluklarını tutar.
/// `null` değer, satırın o düzende yer almadığını belirtir.
class MorphRow extends ParentDataWidget<MorphRowData> {
  const MorphRow({
    super.key,
    required this.before,
    required this.after,
    required super.child,
  });

  final double? before;
  final double? after;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as MorphRowData;
    if (data.before == before && data.after == after) return;
    data
      ..before = before
      ..after = after;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => MorphColumn;
}

/// İki farklı düzeni tek sütunda birleştiren animasyonlu sütun.
/// Ortak satırlar yer değiştirirken, yeni açılan satırlar komşularının arasından süzülür.
class MorphColumn extends MultiChildRenderObjectWidget {
  const MorphColumn({
    super.key,
    required this.turn,
    required List<MorphRow> super.children,
  });

  static const glide = Curves.easeInOutQuad;

  final Animation<double> turn;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderMorphColumn(turn);

  @override
  void updateRenderObject(BuildContext context, RenderMorphColumn renderObject) =>
      renderObject.turn = turn;
}

class MorphRowData extends ContainerBoxParentData<RenderBox> {
  double? before;
  double? after;
}

class RenderMorphColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MorphRowData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MorphRowData> {
  RenderMorphColumn(this._turn);

  static const _bob = 7.0;

  Animation<double> _turn;
  set turn(Animation<double> value) {
    if (value == _turn) return;
    if (attached) {
      _turn.removeListener(markNeedsLayout);
      value.addListener(markNeedsLayout);
    }
    _turn = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MorphRowData) child.parentData = MorphRowData();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _turn.addListener(markNeedsLayout);
  }

  @override
  void detach() {
    _turn.removeListener(markNeedsLayout);
    super.detach();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final row = BoxConstraints.tightFor(width: width);
    final t = _turn.value.clamp(0.0, 1.0);
    final glide = MorphColumn.glide.transform(t);
    var before = 0.0;
    var after = 0.0;
    var index = 0;

    for (var child = firstChild; child != null; child = childAfter(child)) {
      child.layout(row, parentUsesSize: true);
      final data = child.parentData! as MorphRowData;
      before += data.before ?? 0;
      after += data.after ?? 0;
      final passing = (t * 1.5 - 0.07 * index).clamp(0.0, 1.0);
      final bob = math.pow(math.sin(math.pi * passing), 2) * _bob;
      data.offset = Offset(0, ui.lerpDouble(before, after, glide)! - bob);
      if (data.before != null) before += child.size.height;
      if (data.after != null) after += child.size.height;
      index++;
    }
    size = constraints.constrain(Size(width, ui.lerpDouble(before, after, glide)!));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
