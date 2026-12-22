## 2.1.0

### Behavior change

* `flexMinWidth` is now the narrowest width of **one flex unit**: a column
  with `flex: n` is at least `n × flexMinWidth` wide, and the table at least
  `Σ width + dividers + 8 + Σ flex × flexMinWidth`. Before, all flex columns
  shared one `flexMinWidth`, so raising a column's flex did not widen it on
  a narrow screen. Migration: `flexMinWidth = old value / Σ flex`.

### Features

* The divider between the pinned and the scrolling columns is stronger:
  2 px, `colorScheme.outline` by default, or
  `GoTableDecoration.pinnedDividerColor`. The pinned part is 1 px wider.

## 2.0.1

* Fix the horizontal scrollbar with pinned columns: its track ended about one
  pinned width before the right edge of the table and the thumb was sized
  wrong. The scrollbar now sits on an 8 px strip under the scrolling columns,
  whose own scrollable is linked to the rows, so the track spans exactly the
  scrolling part.
* Internals: `LinkedScrollGroup.newController(notifies: true)` gives a member
  that follows the group with `jumpTo`, so the scrollbar listening to it
  stays in step.

## 2.0.0

### Breaking changes

* `GoTable.minWidth` is replaced by `flexMinWidth` (default `64`, `GoTable.defaultFlexMinWidth`). The table now
  computes its own minimum width: `Σ width of fixed columns + 1 px divider
  between columns + 8 px trailing padding + flexMinWidth`. Adding a fixed
  column no longer squeezes the flex columns. On a wider screen the flex
  columns share the extra space by `flex`. Without flex columns the space
  right of the last column stays empty.
  Migration: `flexMinWidth = old minWidth − Σ fixed widths − dividers − 8`;
  drop the parameter when the table has no flex column
  (it is ignored then).

### Features

* `GoTableColumn.pinned`: keeps a column on the left while the rest of the
  table scrolls horizontally. Pinned columns must use `width` and are shown in
  front of the scrolling columns. Pinning is turned off when the pinned
  columns would take more than half of the table width.
* Row height still follows the tallest cell, pinned cells included.
* Focus / Tab into a cell scrolls it into view without hiding it behind the
  pinned columns.
* The horizontal scrollbar track starts after the pinned columns.

### Internals

* Column widths are resolved once per layout (`GoTableLayout`) and shared by
  the header and every row.
* Each line scrolls its non-pinned cells in its own horizontal scrollable; all
  of them are linked (`LinkedScrollGroup`) and followers are moved with
  `forcePixels` (repaint only, no layout, no scroll notifications).

## 1.2.3

* Only drive table scrollbars from the table's own scrollables.
