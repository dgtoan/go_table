import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_table/src/layout/go_table_layout.dart';
import 'package:go_table/src/models/go_table_actions.dart';
import 'package:go_table/src/models/go_table_column.dart';
import 'package:go_table/src/models/go_table_decoration.dart';
import 'package:go_table/src/widgets/go_table_row.dart';
import 'package:go_table/src/widgets/go_table_split_row.dart';
import 'package:go_table/src/widgets/linked_scroll_group.dart';

class GoTableContent<T> extends StatefulWidget {
  const GoTableContent({
    super.key,
    required this.data,
    required this.flexMinWidth,
    required this.columns,
    this.actions,
    required this.baseRowIndex,
    required this.decoration,
  });

  final List<T> data;
  final double flexMinWidth;
  final List<GoTableColumn<T>> columns;
  final GoTableActions<T>? actions;
  final int baseRowIndex;
  final GoTableDecoration decoration;

  @override
  State<GoTableContent<T>> createState() => _GoTableContentState<T>();
}

class _GoTableContentState<T> extends State<GoTableContent<T>> {
  final ScrollController _verticalScrollController = ScrollController();
  final LinkedScrollGroup _horizontalGroup = LinkedScrollGroup();

  /// Used by the header only, so the horizontal scrollbar has exactly one
  /// position to drag.
  late final ScrollController _headerScrollController =
      _horizontalGroup.newController();

  /// Shared by every data row.
  late final ScrollController _rowsScrollController =
      _horizontalGroup.newController();

  @override
  void dispose() {
    _verticalScrollController.dispose();
    _headerScrollController.dispose();
    _rowsScrollController.dispose();
    super.dispose();
  }

  bool _isOwnNotification(
    ScrollNotification notification,
    ScrollController controller,
  ) =>
      controller.hasClients &&
      notification.context == controller.position.context.notificationContext;

  Widget _buildHeaderCell(BuildContext context, int columnIndex) {
    final column = widget.columns[columnIndex];
    return column.header?.call(context) ??
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            column.headerLabel ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final showScrollbar = kIsWeb ? true : false;
    return Scrollbar(
      controller: _verticalScrollController,
      thumbVisibility: showScrollbar,
      trackVisibility: showScrollbar,
      notificationPredicate: (notification) =>
          _isOwnNotification(notification, _verticalScrollController),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = GoTableLayout.compute(
            columns: widget.columns,
            availableWidth: constraints.maxWidth,
            flexMinWidth: widget.flexMinWidth,
          );
          return _ScrollbarInset(
            left: layout.pinnedWidth,
            child: Scrollbar(
              controller: _headerScrollController,
              thumbVisibility: showScrollbar,
              trackVisibility: showScrollbar,
              // Any line of the table may drive the scroll; they all report
              // the same metrics.
              notificationPredicate: (notification) =>
                  notification.metrics.axis == Axis.horizontal &&
                  _horizontalGroup.owns(notification),
              child: _ScrollbarInset.restore(
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(
                    context,
                  ).copyWith(scrollbars: false),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Column(
                      children: [
                        ColoredBox(
                          color: widget.decoration.headerBackgroundColor ??
                              Theme.of(
                                context,
                              ).primaryColor.withValues(alpha: 0.1),
                          child: GoTableSplitRow(
                            layout: layout,
                            controller: _headerScrollController,
                            cellBuilder: (columnIndex) =>
                                _buildHeaderCell(context, columnIndex),
                          ),
                        ),
                        const Divider(height: 2),
                        if (widget.data.isEmpty)
                          Expanded(child: widget.decoration.emptyWidget)
                        else
                          Expanded(
                            child: ListView.builder(
                              controller: _verticalScrollController,
                              itemCount: widget.data.length,
                              itemBuilder: (context, index) {
                                final rowIndex = widget.baseRowIndex + index;
                                return GoTableRow<T>(
                                  rowIndex: rowIndex,
                                  index: index,
                                  data: widget.data,
                                  columns: widget.columns,
                                  layout: layout,
                                  scrollController: _rowsScrollController,
                                  decoration: widget.decoration,
                                  actions: widget.actions,
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Moves the horizontal scrollbar track right of the pinned columns.
///
/// [Scrollbar] keeps its track inside `MediaQuery.padding`, so this adds the
/// pinned width to the left padding for the scrollbar, and
/// [_ScrollbarInset.restore] gives the table cells the original value back.
class _ScrollbarInset extends StatelessWidget {
  const _ScrollbarInset({required this.left, required this.child})
      : _restore = false;

  const _ScrollbarInset.restore({required this.child})
      : left = 0,
        _restore = true;

  final double left;
  final bool _restore;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (_restore) {
      final original = context
          .dependOnInheritedWidgetOfExactType<_OriginalMediaQuery>()
          ?.data;
      if (original == null) return child;
      return MediaQuery(data: original, child: child);
    }
    final data = MediaQuery.maybeOf(context);
    if (data == null || left == 0) return child;
    return _OriginalMediaQuery(
      data: data,
      child: MediaQuery(
        data: data.copyWith(
          padding: data.padding.copyWith(left: data.padding.left + left),
        ),
        child: child,
      ),
    );
  }
}

class _OriginalMediaQuery extends InheritedWidget {
  const _OriginalMediaQuery({required this.data, required super.child});

  final MediaQueryData data;

  @override
  bool updateShouldNotify(_OriginalMediaQuery oldWidget) =>
      data != oldWidget.data;
}
