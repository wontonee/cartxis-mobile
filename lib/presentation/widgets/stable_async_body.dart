import 'package:flutter/material.dart';

/// Keeps every async UI state mounted and only changes [IndexedStack.index].
///
/// Swapping subtree types (skeleton [ListView] → product [ListView] → empty
/// [Center]) can leave Flutter semantics nodes with dirty parent data and
/// trip `'!semantics.parentDataDirty'` during `PipelineOwner.flushSemantics`.
class StableIndexedBody extends StatelessWidget {
  const StableIndexedBody({
    super.key,
    required this.index,
    required this.children,
    this.sizing = StackFit.loose,
  });

  final int index;
  final List<Widget> children;
  final StackFit sizing;

  @override
  Widget build(BuildContext context) {
    assert(children.isNotEmpty);
    final safeIndex = index.clamp(0, children.length - 1);
    return IndexedStack(
      index: safeIndex,
      sizing: sizing,
      children: children,
    );
  }
}
