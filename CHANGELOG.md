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
