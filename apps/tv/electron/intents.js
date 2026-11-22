// `playpex:` links: Playpex TV opened at a screen (Playpex Console's Watch,
// "Open in Playpex"). The desktop entry handles x-scheme-handler/playpex, so a
// link opened anywhere starts the app with it, or reaches the running one
// through `second-instance`.
//
//   playpex://home
//   playpex://movie/<tmdb id>
//   playpex://show/<tmdb id>
//   playpex://episode/<tmdb id>/<season>/<episode>
//   …?play=resume | start      and play it at once (the console's Resume / Play)
//
// Answers the navigator's intent ({ screen, params }), or null.

const ID = /^[1-9]\d{0,9}$/;
const NUMBER = /^\d{1,4}$/;

function parse(link) {
  let url;
  try {
    url = new URL(String(link));
  } catch (e) {
    return null;
  }
  if (url.protocol !== 'playpex:') return null;
  // playpex://movie/603: the host is the first part
  let parts = [url.hostname, ...url.pathname.split('/')].filter(Boolean);
  let [kind, id, season, episode] = parts;
  let play = url.searchParams.get('play');
  let withPlay = intent => intent && kind != 'home' && (play == 'resume' || play == 'start')
    ? { ...intent, params: { ...intent.params, play } } : intent;
  return withPlay(screenOf(kind, parts, id, season, episode));
}

function screenOf(kind, parts, id, season, episode) {
  switch (kind) {
    case 'home':
      return parts.length === 1 ? { screen: 'core.home' } : null;
    case 'movie':
    case 'show':
      return parts.length === 2 && ID.test(id) ? { screen: kind === 'movie' ? 'core.movie' : 'core.show', params: { id: Number(id) } } : null;
    case 'episode':
      return parts.length === 4 && ID.test(id) && NUMBER.test(season) && NUMBER.test(episode)
        ? { screen: 'core.episode', params: { id: Number(id), season: Number(season), episode: Number(episode) } }
        : null;
    default:
      return null;
  }
}

// The first `playpex:` link of a command line
function fromArgv(argv) {
  for (let arg of argv || []) {
    if (typeof arg === 'string' && arg.startsWith('playpex:')) {
      let intent = parse(arg);
      if (intent) return intent;
    }
  }
  return null;
}

module.exports = { parse, fromArgv };
