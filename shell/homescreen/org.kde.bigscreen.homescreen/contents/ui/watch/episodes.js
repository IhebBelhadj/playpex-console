// The episode after one finished: the next in its season, or the first of
// the next season when the season's length is known and it was the last.
// (The server's Continue watching names the finished episode for kind
// "next"; the client works out which comes next.)
.pragma library

// seasonLengths: { <season>: <episode count> }
function nextEpisode(season, episode, seasonLengths) {
    const lengths = seasonLengths || {};
    const here = lengths[season];
    if (here && episode >= here && lengths[season + 1] > 0) {
        return { season: season + 1, episode: 1 };
    }
    return { season: season, episode: episode + 1 };
}
