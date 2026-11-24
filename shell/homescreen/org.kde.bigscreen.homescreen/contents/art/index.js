// Apps with art in this folder (by storage id without ".desktop"): each has
// poster.jpg (the tile, square), card.jpg (16:9: Watch shelf, the menu's cards), backdrop.jpg (the wide art behind the home,
// 1920 × 620) and logo.png (shown instead of the name). Add a folder, list it.
// They also lead the home row, in this order, before the other favourites.
.pragma library
var ids = ["playpex-game-god-of-war", "playpex-game-rdr2", "playpex-game-black-ops-2", "playpex-game-rocket-league", "playpex-tv",
    "playpex-downloads", "playpex-files", "playpex-add-game", "vacuumtube"];
// each one's colour, for its tile's glass and the home's ambience (the console's own apps:
// a neutral grey, never a colour of their own; fixed here:
// reading posters with Kirigami's ImageColors while the row changes crashed the shell)
var tints = {
    "playpex-game-god-of-war": "#2a6fac",
    "playpex-game-rdr2": "#c6070f",
    "playpex-game-black-ops-2": "#e8671c",
    "playpex-game-rocket-league": "#3a86d0",
    "playpex-tv": "#6b7079",
    "playpex-downloads": "#6b7079",
    "playpex-files": "#6b7079",
    "playpex-add-game": "#6b7079",
    "vacuumtube": "#ff0033"
};
