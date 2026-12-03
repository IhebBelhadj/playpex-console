// Where Watch's column sits for a focus: at rest on the chips and the
// spotlight; on a row, that row's title at `anchorY`, below Watch's header
// (rows that start above it, with no spotlight, come down to it).
.pragma library

function offset(focus, rowTops, rowsTop, anchorY) {
    if (!focus || focus.area !== "rows") return 0;
    return rowsTop + (rowTops[focus.row] || 0) - anchorY;
}
