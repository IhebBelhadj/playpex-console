import { Location } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { Injector } from '@angular/core';
import { NavigationEnd, Router } from '@angular/router';
import { debounceTime, filter, first, firstValueFrom, timeout } from 'rxjs';
import { desktop } from './desktop';
import { Navigator } from './nav/navigator.service';
import { Profile, ProfilesService } from './profiles.service';
import { ServerEvents } from './server-events.service';
import { ServerService } from './server.service';
import { SplashService } from './splash.service';

// Playpex Console (the playpex-console repo's console-plan.md, D3): the
// console starts this app with `--console` and owns the profile choice. Its
// own picker asks for the PIN and sets the console's profile on the server
// (GET / PUT /console/profile, docs/api/profiles.md); this app then opens on
// that profile, with no splash video and no "Who's watching?", and follows
// it when the console switches (`console.profile.changed`). Switching
// profile and powering off are the console's: the menu and the power page
// send there.
//
// Not on a console (every other start, every other platform): nothing here
// runs, the app is as it always was.

export const consoleMode = { enabled: false };

// The console's Resume / Play (a `playpex:` link with ?play=resume|start): the
// title's page plays it once it has loaded (EpisodePageComponent,
// MovieOptionsComponent), without asking Resume or start over again
let autoplay:{ key:string, play:'resume' | 'start' } | null = null;

export function takeAutoplay(mediaType:'movie' | 'tv', id:number | string | undefined, season?:number, episode?:number):'resume' | 'start' | null {
  let key = `${mediaType}:${id}` + (mediaType == 'tv' ? `:${season}:${episode}` : '');
  if (!autoplay || autoplay.key != key) return null;
  let play = autoplay.play;
  autoplay = null;
  return play;
}

const WAIT_MS = 8000;

async function consoleProfile(injector:Injector):Promise<Profile | null> {
  let server = injector.get(ServerService);
  try {
    let answer = await firstValueFrom(injector.get(HttpClient)
      .get<{ profile:Profile | null }>(`${server.api}/console/profile`).pipe(timeout(WAIT_MS)));
    return answer.profile;
  } catch (e) {
    console.info('[console] no profile from the console', String((e as any)?.message || e));
    return null;
  }
}

/**
 * At start (before the session restore): on a console, opens the console's
 * profile at Home. Answers whether it did (then the restore is skipped: a
 * reload opens the console's profile too, at Home).
 */
export async function startOnConsole(injector:Injector):Promise<boolean> {
  let bridge = desktop();
  let on = !!bridge?.console && await bridge.console.enabled().catch(() => false);
  if (!on) return false;
  consoleMode.enabled = true;

  let profile = await consoleProfile(injector);
  follow(injector);
  if (!profile) {
    // nobody signed in on the console (it couldn't reach the server, or a
    // server from before the console's routes): Playpex's own picker
    console.info('[console] no profile on the console: the picker');
    return true;
  }
  injector.get(ProfilesService).current.next(profile);
  injector.get(SplashService).skip = true;
  let navigator = injector.get(Navigator);
  injector.get(Location).replaceState(navigator.urlFor({ screen: 'core.home' }));
  console.info('[console] opened on the console\'s profile', profile.name);
  // started by a `playpex:` link (the console's Watch): that screen over Home,
  // once the start has settled (Home's own redirects run after the first
  // navigation and would replace it)
  let intent = await bridge!.console!.intent?.().catch(() => null);
  if (intent) {
    injector.get(Router).events.pipe(filter(e => e instanceof NavigationEnd), debounceTime(600), first())
      .subscribe(() => open(injector, intent!));
  }
  return true;
}

// A `playpex:` link's screen (apps/tv/electron/intents.js), over Home
function open(injector:Injector, intent:{ screen:string, params?:Record<string, any> }) {
  if (!injector.get(ProfilesService).current.value) return;
  console.info('[console] opening', intent.screen, JSON.stringify(intent.params || {}));
  let p = intent.params || {};
  autoplay = p['play'] == 'resume' || p['play'] == 'start'
    ? { key: intent.screen == 'core.movie' ? `movie:${p['id']}` : `tv:${p['id']}:${p['season']}:${p['episode']}`, play: p['play'] }
    : null;
  let navigator = injector.get(Navigator);
  // an episode opens over its show's page, so Back (and the page's show
  // button, top left) goes to the series, then Home
  let below = intent.screen == 'core.episode' && intent.params?.['id']
    ? [{ screen: 'core.show', params: { id: intent.params['id'] } }] : [];
  navigator.reset({ screen: 'core.home' })
    .then(() => below.reduce((done, i) => done.then(() => navigator.open(i)), Promise.resolve(true)))
    .then(() => navigator.open(intent))
    .then(() => {
      // Back lands on the episode's season, as the page's own show button does
      let stack = navigator.stack, below = stack[stack.length - 2];
      if (below?.screen.id == 'core.show' && intent.params?.['season'] != null) below.state['season'] = intent.params['season'];
    });
}

// The console switched profile (or signed out): this app follows
function follow(injector:Injector) {
  // `playpex:` links opened while the app runs
  desktop()?.console?.onOpen?.(intent => open(injector, intent));
  let profiles = injector.get(ProfilesService);
  let navigator = injector.get(Navigator);
  injector.get(ServerEvents).on<{ profileId:string | null }>('console.profile.changed')
    .pipe(filter(e => (e.data?.profileId ?? null) !== (profiles.current.value?.id ?? null)))
    .subscribe(async () => {
      let profile = await consoleProfile(injector);
      if (profile) {
        profiles.current.next(profile);
        navigator.reset({ screen: 'core.home' });
      } else {
        profiles.current.next(null);
        navigator.reset({ screen: 'core.profiles' });
      }
    });
}
