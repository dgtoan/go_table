import 'package:flutter/widgets.dart';

/// Keeps the horizontal scroll offset of the table's header and rows in step.
///
/// Every row scrolls its non-pinned cells in its own horizontal [Scrollable],
/// so each row keeps its own intrinsic height next to the pinned cells. All
/// those scrollables share this group: when one of them moves (drag, wheel,
/// fling, scrollbar or `ensureVisible`), the others are moved to the same
/// offset with [ScrollPosition.forcePixels], which only repaints them. They
/// send no scroll notifications and do no layout, so a frame costs one
/// repaint per visible row.
///
/// Rows built later (vertical scrolling) start at the current offset.
class LinkedScrollGroup {
  final Set<_LinkedScrollPosition> _positions = {};
  double _offset = 0;
  bool _syncing = false;

  /// Current horizontal offset shared by the group.
  double get offset => _offset;

  /// A new controller in this group. One controller may serve many
  /// scrollables (the rows); give a scrollbar a controller of its own, since
  /// a scrollbar needs exactly one position.
  ///
  /// With [notifies], a scrollable of this controller follows the group with
  /// [ScrollPosition.jumpTo] instead of [ScrollPosition.forcePixels], so it
  /// sends scroll notifications: use it for the scrollable a [Scrollbar]
  /// listens to.
  ScrollController newController({bool notifies = false}) =>
      _LinkedScrollController(this, notifies: notifies);

  /// Whether [notification] comes from a scrollable of this group.
  bool owns(ScrollNotification notification) {
    final context = notification.context;
    if (context == null) return false;
    for (final position in _positions) {
      if (position.context.notificationContext == context) return true;
    }
    return false;
  }

  void _attach(_LinkedScrollPosition position) {
    _positions.add(position);
    position.addListener(() => _onPositionChanged(position));
  }

  void _detach(_LinkedScrollPosition position) {
    _positions.remove(position);
  }

  void _onPositionChanged(_LinkedScrollPosition source) {
    if (_syncing || !source.hasPixels || !_positions.contains(source)) return;
    final pixels = source.pixels;
    if (pixels == _offset) return;
    _offset = pixels;
    _syncing = true;
    try {
      for (final position in _positions) {
        if (!identical(position, source)) position._follow(pixels);
      }
    } finally {
      _syncing = false;
    }
  }
}

class _LinkedScrollController extends ScrollController {
  _LinkedScrollController(this.group, {required this.notifies})
      : super(keepScrollOffset: false);

  final LinkedScrollGroup group;
  final bool notifies;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return _LinkedScrollPosition(
      physics: physics,
      context: context,
      initialPixels: group.offset,
      oldPosition: oldPosition,
      notifies: notifies,
    );
  }

  @override
  void attach(ScrollPosition position) {
    super.attach(position);
    group._attach(position as _LinkedScrollPosition);
  }

  @override
  void detach(ScrollPosition position) {
    group._detach(position as _LinkedScrollPosition);
    super.detach(position);
  }
}

class _LinkedScrollPosition extends ScrollPositionWithSingleContext {
  _LinkedScrollPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.oldPosition,
    required this.notifies,
  }) : super(keepScrollOffset: false);

  final bool notifies;

  void _follow(double value) {
    if (!hasPixels || value == pixels) return;
    if (notifies) {
      // jumpTo also stops a running fling or animation.
      jumpTo(value);
      return;
    }
    // Stop a fling or animation this position was running on its own, so it
    // does not fight the scrollable that is driving the group now.
    if (activity is! IdleScrollActivity) goIdle();
    forcePixels(value);
  }
}
