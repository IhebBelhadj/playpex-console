// Where Watch's column sits for a focus: at rest on the chips and the
// spotlight; on a row, that row's title at `anchorY` (never past the top).
.pragma library

function offset(focus, rowTops, rowsTop, anchorY) {
    if (!focus || focus.area !== "rows") return 0;
    return Math.max(0, rowsTop + (rowTops[focus.row] || 0) - anchorY);
}
