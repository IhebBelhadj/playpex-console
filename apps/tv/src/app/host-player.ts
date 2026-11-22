// Playpex Console's player (apps/player, console plan D6): this app's player
// page running inside `playpex-player`, a Qt window where libmpv draws the
// video under a transparent web view. The page reaches mpv through the
// QWebChannel object `player` (apps/player/qml/Main.qml). Started by
// `playpex-player`, the app opens straight on the player
// (startInHost, before the session restore) and the window closes with it.
//
//   http://<server>/tv/?host=mpv      the URL playpex-player loads
//
// Anywhere else (Electron, a browser) nothing here runs.

import { Location } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { Injector } from '@angular/core';
import { NavigationEnd, Router } from '@angular/router';
import { debounceTime, filter, first, firstValueFrom } from 'rxjs';
import { Navigator } from './nav/navigator.service';
import { Profile, ProfilesService } from './profiles.service';
import { ServerService } from './server.service';
import { SplashService } from './splash.service';
import { applyFrame, display, previewUiScale } from './ui/display';

/** The QWebChannel object of apps/player (its properties come in as plain values, kept current) */
export interface MpvBridge {
  position:number;
  duration:number;
  paused:boolean;
  buffering:boolean;
  ended:boolean;
  cacheAhead:number;
  videoWidth:number;
  videoHeight:number;
  droppedFrames:number;
  hwdec:string;
  request:string;
  profileId:string;
  // Playpex TV's { scale, frame, width } (JSON), or ""
  display:string;
  // signals: <property>Changed.connect(fn), event.connect((name:string, detail:string) => …)
  [signal:string]:any;
  load(url:string, start:number):void;
  play():void;
  pause():void;
  seek(seconds:number):void;
  setSpeed(rate:number):void;
  setVolume(volume:number, muted:boolean):void;
  setSubtitle(url:string):void;
  setSubtitleDelay(seconds:number):void;
  setSubtitleScale(scale:number):void;
  selectAudio(id:number):void;
  addAudio(url:string):void;
  close():void;
}

export const hostPlayer:{ bridge:MpvBridge | null } = { bridge: null };

declare const QWebChannel:any;

function inHost():boolean {
  return new URLSearchParams(location.search).get('host') == 'mpv'
    && !!(window as any).qt?.webChannelTransport && typeof QWebChannel == 'function';
}

function connect():Promise<MpvBridge | null> {
  return new Promise(resolve => {
    try {
      new QWebChannel((window as any).qt.webChannelTransport, (channel:any) => resolve(channel.objects.player || null));
    } catch (e) {
      resolve(null);
    }
  });
}

/**
 * At start (before the session restore): inside playpex-player, the
 * profile it was given and the player on what it was asked to play.
 * Answers whether it did (then the restore is skipped).
 */
export async function startInHost(injector:Injector):Promise<boolean> {
  if (!inHost()) return false;
  let bridge = await connect();
  if (!bridge) return false;
  hostPlayer.bridge = bridge;
  document.documentElement.classList.add('mpv-host');
  // Playpex TV's UI scale and screen frame (its page's CSS width: the window's zoom)
  try {
    let shown = JSON.parse(bridge.display || 'null');
    if (shown?.scale > 0) {
      display.scale = shown.scale;
      previewUiScale(shown.scale);
    }
    if (shown?.frame) applyFrame(shown.frame);
  } catch (e) { }
  injector.get(SplashService).skip = true;

  let server = injector.get(ServerService);
  let profile = await firstValueFrom(injector.get(HttpClient)
    .get<{ profiles:Profile[] }>(`${server.api}/profiles`)).then(r => r.profiles.find(p => p.id == bridge!.profileId) || null)
    .catch(() => null);
  if (profile) injector.get(ProfilesService).current.next(profile);

  let request:any = null;
  try { request = JSON.parse(bridge.request || 'null'); } catch (e) { }
  let navigator = injector.get(Navigator);
  injector.get(Location).replaceState(navigator.urlFor({ screen: 'core.home' }));
  if (!request || !profile) {
    console.warn('[host] nothing to play, or no profile');
    bridge.close();
    return true;
  }
  // the player once the start has settled (as console-mode's links), over the
  // home (hidden here): Back pops it like anywhere, and with no player left
  // the window closes (PlayerPageComponent.ngOnDestroy)
  injector.get(Router).events.pipe(filter(e => e instanceof NavigationEnd), debounceTime(300), first())
    .subscribe(() => navigator.reset({ screen: 'core.home' })
      .then(() => navigator.open({ screen: 'core.player', params: { session: Date.now().toString(36) }, payload: request })));
  return true;
}
