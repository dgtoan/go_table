import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_table/go_table.dart';
import 'package:go_table/src/layout/go_table_layout.dart';
import 'package:go_table/src/widgets/go_table_split_row.dart';

GoTableColumn<int> _fixed(double width, {bool pinned = false, String? label}) =>
    GoTableColumn<int>(
      headerLabel: label,
      width: width,
      pinned: pinned,
      cellBuilder: (_, data) => Focus(child: Text('$label-$data')),
    );

GoTableColumn<int> _flex(int flex, {String? label}) => GoTableColumn<int>(
      headerLabel: label,
      flex: flex,
      cellBuilder: (_, data) => Text('$label-$data'),
    );

void main() {
  group('GoTableLayout', () {
    test('flex columns get flexMinWidth per flex unit when narrow', () {
      final layout = GoTableLayout.compute(
        columns: [_fixed(48), _fixed(100), _flex(1), _flex(2)],
        availableWidth: 400,
        flexMinWidth: 100,
      );
      // 48 + 100 + 3 dividers + 8 trailing padding, then 3 flex units.
      expect(layout.widths, [48, 100, 100, 200]);
      expect(layout.scrollContentWidth, 159 + 300);
      expect(layout.minTableWidth, 159 + 300);
      expect(layout.hasPinned, isFalse);
    });

    test('flex columns share the extra space on a wide screen', () {
      final layout = GoTableLayout.compute(
        columns: [_fixed(48), _fixed(100), _flex(1), _flex(2)],
        availableWidth: 1059,
        flexMinWidth: 100,
      );
      expect(layout.widths, [48, 100, 300, 600]);
      expect(layout.scrollContentWidth, 1059);
    });

    test('adding a fixed column does not squeeze the flex columns', () {
      final before = GoTableLayout.compute(
        columns: [_fixed(100), _flex(1)],
        availableWidth: 300,
        flexMinWidth: 500,
      );
      final after = GoTableLayout.compute(
        columns: [_fixed(100), _fixed(120), _flex(1)],
        availableWidth: 300,
        flexMinWidth: 500,
      );
      expect(before.widths.last, 500);
      expect(after.widths.last, 500);
      expect(after.minTableWidth - before.minTableWidth, 121);
    });

    test('flexMinWidth is ignored without flex columns', () {
      final layout = GoTableLayout.compute(
        columns: [_fixed(100), _fixed(50)],
        availableWidth: 1000,
        flexMinWidth: 500,
      );
      expect(layout.scrollContentWidth, 159);
      expect(layout.minTableWidth, 159);
    });

    test('pinned columns are split out and flex uses the rest', () {
      final layout = GoTableLayout.compute(
        columns: [
          _fixed(100),
          _fixed(48, pinned: true),
          _fixed(48, pinned: true),
          _flex(1),
        ],
        availableWidth: 800,
        flexMinWidth: 200,
      );
      expect(layout.pinnedIndexes, [1, 2]);
      expect(layout.scrollIndexes, [0, 3]);
      // 48 + 1 divider + 48 + 2 pinned divider.
      expect(layout.pinnedWidth, 99);
      // 800 - 99 pinned - (100 + 1 divider + 8 padding).
      expect(layout.widths[3], 592);
      expect(layout.pinnedWidth + layout.scrollContentWidth, 800);
    });

    test('pinning is dropped when it would take over half the screen', () {
      final layout = GoTableLayout.compute(
        columns: [_fixed(300, pinned: true), _flex(1)],
        availableWidth: 500,
        flexMinWidth: 200,
      );
      expect(layout.hasPinned, isFalse);
      expect(layout.scrollIndexes, [0, 1]);
    });
  });

  group('GoTable with pinned columns', () {
    final columns = <GoTableColumn<int>>[
      _fixed(60, pinned: true, label: 'STT'),
      for (var i = 0; i < 8; i++) _fixed(150, label: 'C$i'),
      GoTableColumn<int>(
        headerLabel: 'Note',
        flex: 1,
        cellBuilder: (_, data) => Text(
          data == 1 ? 'line 1\nline 2\nline 3\nline 4' : 'note',
        ),
      ),
      GoTableColumn<int>(
        headerLabel: 'Input',
        width: 150,
        cellBuilder: (_, data) => TextField(key: ValueKey('input-$data')),
      ),
      GoTableColumn<int>(
        headerLabel: 'Focusable',
        width: 150,
        cellBuilder: (_, data) => Focus(child: Text('F-$data')),
      ),
    ];

    Future<void> pumpTable(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GoTable<int>(
              data: List.generate(30, (i) => i),
              flexMinWidth: 200,
              columns: columns,
              showFooter: false,
            ),
          ),
        ),
      );
    }

    List<double> horizontalOffsets(WidgetTester tester) => tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        // Skip the TextField's own scrollable.
        .where((s) => '${s.position.runtimeType}' == '_LinkedScrollPosition')
        .map((s) => s.position.pixels)
        .toList();

    testWidgets('header and rows scroll together, pinned cells stay',
        (tester) async {
      await pumpTable(tester);
      final pinnedX = tester.getTopLeft(find.text('STT-0')).dx;
      final c0X = tester.getTopLeft(find.text('C0-0')).dx;

      await tester.drag(find.text('C1'), const Offset(-300, 0));
      await tester.pumpAndSettle();

      final offsets = horizontalOffsets(tester);
      expect(offsets.length, greaterThan(5));
      expect(offsets.toSet(), hasLength(1));
      expect(offsets.first, greaterThan(0));
      expect(tester.getTopLeft(find.text('STT-0')).dx, pinnedX);
      expect(
        tester.getTopLeft(find.text('C0-0')).dx,
        moreOrLessEquals(c0X - offsets.first),
      );

      // Dragging a data row moves the header too.
      await tester.drag(find.text('C3-2'), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(horizontalOffsets(tester).toSet(), hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('rows built after scrolling start at the shared offset',
        (tester) async {
      await pumpTable(tester);
      await tester.drag(find.text('C1'), const Offset(-250, 0));
      await tester.pumpAndSettle();
      final offset = horizontalOffsets(tester).first;

      await tester.dragUntilVisible(
        find.text('STT-25'),
        find.byType(ListView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(find.text('STT-25'), findsOneWidget);
      expect(horizontalOffsets(tester).toSet(), {offset});
    });

    testWidgets('pinned cells take the height of the tallest cell',
        (tester) async {
      await pumpTable(tester);
      final rows = find.byType(GoTableSplitRow);
      // Index 0 is the header; row with data 1 has a four-line note.
      final tall = rows.at(2);
      final short = rows.at(1);
      final dividerInTall = find
          .descendant(of: tall, matching: find.byType(VerticalDivider))
          .first;
      expect(
        tester.getSize(tall).height,
        greaterThan(tester.getSize(short).height),
      );
      expect(
        tester.getSize(dividerInTall).height,
        tester.getSize(tall).height,
      );
    });

    testWidgets('focusing a far cell scrolls every line to it', (tester) async {
      await pumpTable(tester);
      Focus.of(tester.element(find.text('F-0'))).requestFocus();
      await tester.pumpAndSettle();

      final offsets = horizontalOffsets(tester);
      expect(offsets.first, greaterThan(0));
      expect(offsets.toSet(), hasLength(1));
      final cell = tester.getRect(find.text('F-0'));
      expect(cell.right, lessThanOrEqualTo(800));
      // Not hidden behind the pinned column.
      expect(cell.left, greaterThanOrEqualTo(61));

      // Going back to an earlier cell scrolls back, clear of the pinned part.
      Focus.of(tester.element(find.text('C0-0'))).requestFocus();
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('C0-0')).left, greaterThanOrEqualTo(61));
      expect(horizontalOffsets(tester).toSet(), hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('typing in a far text field keeps its caret on screen',
        (tester) async {
      await pumpTable(tester);
      await tester.showKeyboard(find.byKey(const ValueKey('input-0')));
      await tester.pumpAndSettle();

      final offsets = horizontalOffsets(tester);
      expect(offsets.first, greaterThan(0));
      expect(offsets.toSet(), hasLength(1));
      final input = tester.getRect(find.byKey(const ValueKey('input-0')));
      expect(input.left, inInclusiveRange(61, 800));
      expect(tester.takeException(), isNull);
    });
  });

  group('GoTableLayout edge cases', () {
    test('no columns', () {
      final layout = GoTableLayout.compute(
        columns: const [],
        availableWidth: 500,
        flexMinWidth: 64,
      );
      expect(layout.widths, isEmpty);
      expect(layout.hasPinned, isFalse);
      expect(layout.scrollContentWidth, kGoTableTrailingPadding);
    });

    test(
        'only flex columns fill the screen, or flexMinWidth per unit when narrow',
        () {
      final wide = GoTableLayout.compute(
        columns: [_flex(1), _flex(3)],
        availableWidth: 409,
        flexMinWidth: 64,
      );
      // 409 - 1 divider - 8 padding = 400.
      expect(wide.widths, [100, 300]);
      final narrow = GoTableLayout.compute(
        columns: [_flex(1), _flex(3)],
        availableWidth: 50,
        flexMinWidth: 64,
      );
      expect(narrow.widths, [64, 192]);
      expect(narrow.minTableWidth, 4 * 64 + 9);
    });

    test('all columns pinned means nothing is pinned', () {
      final layout = GoTableLayout.compute(
        columns: [_fixed(48, pinned: true), _fixed(48, pinned: true)],
        availableWidth: 1000,
        flexMinWidth: 64,
      );
      expect(layout.hasPinned, isFalse);
      expect(layout.pinnedWidth, 0);
      expect(layout.scrollIndexes, [0, 1]);
    });

    test('pinned exactly half the width is kept, more is dropped', () {
      // 98 + 2 pinned divider = 100.
      List<GoTableColumn<int>> cols() => [_fixed(98, pinned: true), _flex(1)];
      expect(
        GoTableLayout.compute(
          columns: cols(),
          availableWidth: 200,
          flexMinWidth: 64,
        ).hasPinned,
        isTrue,
      );
      expect(
        GoTableLayout.compute(
          columns: cols(),
          availableWidth: 199,
          flexMinWidth: 64,
        ).hasPinned,
        isFalse,
      );
    });

    test('raising a flex raises the minimum width with the default', () {
      GoTableLayout narrow(int nameFlex) => GoTableLayout.compute(
            columns: [_fixed(100), _flex(nameFlex), _flex(1)],
            availableWidth: 200,
            flexMinWidth: GoTable.defaultFlexMinWidth,
          );
      expect(narrow(1).widths, [100, 64, 64]);
      expect(narrow(4).widths, [100, 256, 64]);
      expect(narrow(4).minTableWidth, 100 + 2 + 8 + 5 * 64);
    });

    test('pinned with only fixed scrolling columns ignores flexMinWidth', () {
      final layout = GoTableLayout.compute(
        columns: [_fixed(48, pinned: true), _fixed(100), _fixed(100)],
        availableWidth: 1000,
        flexMinWidth: 64,
      );
      expect(layout.pinnedWidth, 50);
      expect(layout.scrollContentWidth, 209);
      expect(layout.minTableWidth, 50 + 209);
    });

    test('unbounded width uses flexMinWidth and keeps pinning', () {
      final layout = GoTableLayout.compute(
        columns: [_fixed(48, pinned: true), _fixed(100), _flex(1)],
        availableWidth: double.infinity,
        flexMinWidth: 64,
      );
      expect(layout.hasPinned, isTrue);
      expect(layout.widths[2], 64);
    });
  });

  group('GoTable behaviour', () {
    Future<void> pump(
      WidgetTester tester,
      Widget table, {
      Size size = const Size(800, 600),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: table)));
      await tester.pumpAndSettle();
    }

    List<double> offsets(WidgetTester tester) => tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .where((s) => '${s.position.runtimeType}' == '_LinkedScrollPosition')
        .map((s) => s.position.pixels)
        .toList();

    testWidgets('flexMinWidth defaults to 64', (tester) async {
      expect(GoTable<int>(data: const [], columns: const []).flexMinWidth, 64);
      await pump(
        tester,
        GoTable<int>(
          data: const [1],
          showFooter: false,
          columns: [
            for (var i = 0; i < 6; i++) _fixed(150, label: 'C$i'),
            _flex(1, label: 'N'),
          ],
        ),
      );
      final cell = find.ancestor(
        of: find.text('N-1'),
        matching: find.byType(SizedBox),
      );
      expect(tester.getSize(cell.first).width, 64);
    });

    testWidgets('empty data shows the empty widget, header still scrolls',
        (tester) async {
      await pump(
        tester,
        GoTable<int>(
          data: const [],
          showFooter: false,
          columns: [
            _fixed(48, pinned: true, label: 'STT'),
            for (var i = 0; i < 8; i++) _fixed(150, label: 'C$i'),
          ],
        ),
      );
      expect(find.text('No data available'), findsOneWidget);
      await tester.drag(find.text('C1'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      final all = offsets(tester);
      expect(all, hasLength(2), reason: 'header and scrollbar strip');
      expect(all.toSet(), hasLength(1));
      expect(all.first, greaterThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'pinned column declared later still shows first and reports '
        'its own column index', (tester) async {
      final events = <String>[];
      final tapped = <int>[];
      await pump(
        tester,
        GoTable<int>(
          data: const [0, 1],
          showFooter: false,
          actions: GoTableActions<int>(
            onRowTap: tapped.add,
            onCellKeyEvent: (row, column, data, event) {
              if (event is KeyDownEvent) events.add('$row:$column');
              return null;
            },
          ),
          columns: [
            _fixed(150, label: 'A'),
            _fixed(60, pinned: true, label: 'P'),
            _fixed(150, label: 'B'),
          ],
        ),
      );
      expect(
        tester.getTopLeft(find.text('P-0')).dx,
        lessThan(tester.getTopLeft(find.text('A-0')).dx),
      );
      Focus.of(tester.element(find.text('P-1'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      Focus.of(tester.element(find.text('B-0'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      expect(events, ['1:1', '0:2']);

      await tester.tap(find.text('P-1'));
      await tester.tap(find.text('B-0'));
      expect(tapped, [1, 0]);
    });

    testWidgets('resizing toggles pinning and keeps lines in step',
        (tester) async {
      Widget table() => GoTable<int>(
            data: List.generate(20, (i) => i),
            showFooter: false,
            columns: [
              _fixed(250, pinned: true, label: 'P'),
              for (var i = 0; i < 6; i++) _fixed(150, label: 'C$i'),
              _flex(1, label: 'N'),
            ],
          );
      await pump(tester, table());
      await tester.drag(find.text('C1'), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(offsets(tester).toSet(), hasLength(1));
      final pinnedX = tester.getTopLeft(find.text('P-0')).dx;
      expect(pinnedX, lessThan(30));

      // Too narrow: the 250 px column scrolls with the rest.
      tester.view.physicalSize = const Size(450, 600);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(offsets(tester).toSet(), hasLength(1));

      // Very wide: nothing to scroll, every line back at 0.
      tester.view.physicalSize = const Size(2400, 600);
      await tester.pumpAndSettle();
      expect(offsets(tester).toSet(), {0});
      expect(tester.takeException(), isNull);
    });

    testWidgets('new data keeps the horizontal offset', (tester) async {
      Widget table(int n) => GoTable<int>(
            data: List.generate(n, (i) => i),
            showFooter: false,
            columns: [
              _fixed(48, pinned: true, label: 'STT'),
              for (var i = 0; i < 8; i++) _fixed(150, label: 'C$i'),
            ],
          );
      await pump(tester, table(5));
      await tester.drag(find.text('C1'), const Offset(-200, 0));
      await tester.pumpAndSettle();
      final offset = offsets(tester).first;
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: table(15))));
      await tester.pumpAndSettle();
      // Rows 5+ are new.
      expect(find.text('STT-6'), findsOneWidget);
      expect(offsets(tester).toSet(), {offset});
    });

    testWidgets('a fling in one row carries the others', (tester) async {
      await pump(
        tester,
        GoTable<int>(
          data: List.generate(10, (i) => i),
          showFooter: false,
          columns: [
            _fixed(48, pinned: true, label: 'STT'),
            for (var i = 0; i < 12; i++) _fixed(150, label: 'C$i'),
          ],
        ),
      );
      await tester.fling(find.text('C1-4'), const Offset(-300, 0), 2000);
      await tester.pump(const Duration(milliseconds: 50));
      expect(offsets(tester).toSet(), hasLength(1));
      await tester.pumpAndSettle();
      final all = offsets(tester);
      expect(all.toSet(), hasLength(1));
      expect(all.first, greaterThan(300));
    });

    group('horizontal scrollbar', () {
      final strip = find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView &&
            w.scrollDirection == Axis.horizontal &&
            w.child is SizedBox &&
            (w.child as SizedBox).child == null,
      );
      ScrollPosition stripPosition(WidgetTester tester) => tester
          .state<ScrollableState>(
            find.descendant(of: strip, matching: find.byType(Scrollable)),
          )
          .position;
      Widget table() => GoTable<int>(
            data: List.generate(5, (i) => i),
            showFooter: false,
            columns: [
              _fixed(48, pinned: true, label: 'STT'),
              _fixed(100, pinned: true, label: 'Code'),
              for (var i = 0; i < 8; i++) _fixed(150, label: 'C$i'),
            ],
          );

      testWidgets('track spans the scrolling columns to the right edge',
          (tester) async {
        await pump(tester, table());
        // The nearest one; the outer scrollbar is the vertical one.
        final scrollbar =
            find.ancestor(of: strip, matching: find.byType(Scrollbar)).first;
        final rect = tester.getRect(scrollbar);
        // STT 48 + divider + Code 100 + pinned divider.
        expect(rect.left, 151);
        expect(rect.right, 800);
        // The scrollbar sizes its track from the viewport it reports: it must
        // be as wide as the scrollbar itself.
        final position = stripPosition(tester);
        expect(position.viewportDimension, rect.width);
        final row = tester.state<ScrollableState>(
          find
              .ancestor(
                  of: find.text('C1-0'), matching: find.byType(Scrollable))
              .first,
        );
        expect(position.maxScrollExtent, row.position.maxScrollExtent);
      });

      testWidgets('follows the rows and drives them', (tester) async {
        await pump(tester, table());
        await tester.drag(find.text('C1-2'), const Offset(-200, 0));
        await tester.pumpAndSettle();
        expect(stripPosition(tester).pixels, greaterThan(0));
        expect(offsets(tester).toSet(), {stripPosition(tester).pixels});

        stripPosition(tester).jumpTo(0);
        await tester.pump();
        expect(offsets(tester).toSet(), {0});
      });
    });

    group('pinned divider', () {
      Iterable<VerticalDivider> pinnedDividers(WidgetTester tester) => tester
          .widgetList<VerticalDivider>(find.byType(VerticalDivider))
          .where((d) => d.width == kGoTablePinnedDividerWidth);
      Widget table({GoTableDecoration? decoration, bool pinned = true}) =>
          GoTable<int>(
            data: const [0, 1],
            showFooter: false,
            decoration: decoration ?? const GoTableDecoration(),
            columns: [
              _fixed(48, pinned: pinned, label: 'STT'),
              _fixed(100, pinned: pinned, label: 'Code'),
              _flex(1, label: 'Name'),
            ],
          );

      testWidgets('one stronger divider per line after the pinned cells',
          (tester) async {
        await pump(tester, table());
        final dividers = pinnedDividers(tester).toList();
        // Header + 2 rows.
        expect(dividers, hasLength(3));
        final outline = Theme.of(
          tester.element(find.byType(GoTable<int>)),
        ).colorScheme.outline;
        for (final d in dividers) {
          expect(d.thickness, kGoTablePinnedDividerWidth);
          expect(d.color, outline);
        }
        // The other dividers stay thin.
        expect(
          tester
              .widgetList<VerticalDivider>(find.byType(VerticalDivider))
              .where((d) => d.width == kGoTableDividerWidth),
          hasLength(3),
        );
      });

      testWidgets('takes pinnedDividerColor and is absent without pinning',
          (tester) async {
        await pump(
          tester,
          table(
            decoration: const GoTableDecoration(
              pinnedDividerColor: Color(0xFF123456),
            ),
          ),
        );
        expect(
          pinnedDividers(tester).map((d) => d.color).toSet(),
          {const Color(0xFF123456)},
        );
        await pump(tester, table(pinned: false));
        expect(pinnedDividers(tester), isEmpty);
      });
    });
  });
}
