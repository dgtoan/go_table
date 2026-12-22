import 'package:flutter/material.dart';
import 'package:go_table/src/widgets/go_table_content.dart';
import 'package:go_table/src/widgets/go_table_footer.dart';
import 'package:go_table/src/models/go_table_actions.dart';
import 'package:go_table/src/models/go_table_column.dart';
import 'package:go_table/src/models/go_table_decoration.dart';

class GoTable<T> extends StatelessWidget {
  const GoTable({
    super.key,
    required this.data,
    this.flexMinWidth = defaultFlexMinWidth,
    required this.columns,
    this.showFooter = true,
    this.availableRowsPerPage = const [10, 20, 50],
    this.rowsPerPage = 20,
    this.currentPage = 1,
    this.totalPages = 1,
    this.actions,
    this.decoration = const GoTableDecoration(),
  }) : assert(flexMinWidth >= 0, 'flexMinWidth must not be negative.');

  /// Default [flexMinWidth]: keeps a `flex: 1` column readable when the
  /// screen is narrow and the caller did not set a value.
  static const double defaultFlexMinWidth = 64;

  final List<T> data;

  /// Narrowest width of one flex unit: a column with `flex: n` is never
  /// narrower than `n × flexMinWidth`.
  ///
  /// The table is never narrower than the sum of the fixed column widths,
  /// the dividers and `Σ flex × flexMinWidth`, so adding a fixed column does
  /// not squeeze the flex columns and raising a column's flex widens it. When
  /// the screen is wider, the flex columns take all the extra space by flex.
  /// Ignored when no column uses flex.
  final double flexMinWidth;
  final List<GoTableColumn<T>> columns;
  final bool showFooter;
  final List<int> availableRowsPerPage;
  final int rowsPerPage;
  final int currentPage;
  final int totalPages;
  final GoTableActions<T>? actions;
  final GoTableDecoration decoration;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: GoTableContent(
            data: data,
            flexMinWidth: flexMinWidth,
            columns: columns,
            actions: actions,
            baseRowIndex: (currentPage - 1) * rowsPerPage,
            decoration: decoration,
          ),
        ),
        if (showFooter) ...[
          const Divider(height: 1),
          GoTableFooter(
            rowsPerPage: rowsPerPage,
            availableRowsPerPage: availableRowsPerPage,
            actions: actions,
            currentPage: currentPage,
            totalPages: totalPages,
            decoration: decoration,
          ),
        ],
      ],
    );
  }
}
