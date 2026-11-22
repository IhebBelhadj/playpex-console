// Playpex's player in playpex-player (apps/player, Playpex Console's plan D6):
// libmpv plays the video and this app's own player page runs over it, from
// the server's web build (src/app/host-player.ts). On a machine that has it
// (Linux: /usr/local/bin/playpex-player, or PLAYPEX_PLAYER), Play hands the
// playback request over (PlaybackService.play) instead of the in-app
// <video>; this window stays where it was and hears when the player closed.

const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');

const CANDIDATES = [process.env.PLAYPEX_PLAYER, '/usr/local/bin/playpex-player', '/usr/bin/playpex-player'].filter(Boolean);

function binary() {
  if (process.platform != 'linux' || process.env.PLAYPEX_PLAYER === 'off') return null;
  return CANDIDATES.find(p => {
    try { fs.accessSync(p, fs.constants.X_OK); return true; } catch (e) { return false; }
  }) || null;
}

let running = null;

/**
 * Plays `request` (PlaybackRequest) for `profileId` from `server` (its URL);
 * `onClosed(failed)` once the player's window is gone: `failed` when it
 * couldn't start (it ended with an error within seconds: this app plays it
 * itself then). A second Play while one plays replaces it.
 */
function play({ request, profileId, server, display }, onClosed) {
  let bin = binary();
  if (!bin) return Promise.reject(new Error('no playpex-player'));
  if (running) {
    try { running.kill('SIGTERM'); } catch (e) { }
  }
  let file = path.join(os.tmpdir(), `playpex-request-${process.pid}-${Date.now()}.json`);
  fs.writeFileSync(file, JSON.stringify(request), { mode: 0o600 });
  let args = ['--request', file, '--profile', String(profileId || ''), '--server', String(server).replace(/\/+$/, '')];
  if (display) args.push('--display', JSON.stringify(display));
  let child = spawn(bin, args, {
    stdio: 'ignore',
    env: process.env,
  });
  running = child;
  let started = Date.now(), told = false;
  let tell = failed => { if (!told) { told = true; onClosed(failed); } };
  child.on('exit', (code, signal) => {
    fs.rm(file, { force: true }, () => {});
    if (running === child) running = null;
    tell(!signal && code !== 0 && Date.now() - started < 8000);
  });
  child.on('error', () => tell(true));
  return Promise.resolve(true);
}

module.exports = { available: () => !!binary(), play };
