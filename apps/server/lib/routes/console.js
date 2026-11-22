'use strict';

// /api/v1/console/*: Playpex Console, the living-room console built on this
// server (docs: the playpex-console repo's console-plan.md, D3). The console
// owns the profile choice: its own picker asks for the PIN, then sets the
// console's profile here; Playpex TV, started on the console, opens that one
// instead of its "Who's watching?" and follows it when it changes.
//
// The console's profile is this machine's: only clients on the server
// machine (loopback, not a web page of another origin) may read or set it.
// Kept in <config>/console.json, so a restart of the server doesn't sign the
// console out (a locked profile would need its PIN again).

var express = require('express'),
  fs = require('fs'),
  path = require('path'),
  paths = require('../paths'),
  handle = require('./handle'),
  errors = require('../services/errors'),
  events = require('../events'),
  authHttp = require('../auth/http');

var router = express.Router();

var FILE = path.join(paths.config, 'console.json'),
  NOBODY = { profileId: null, since: null },
  current = read();

function read() {
  try {
    var data = JSON.parse(fs.readFileSync(FILE, 'utf8'));
    return typeof data.profileId === 'string' ? { profileId: data.profileId, since: data.since || null } : NOBODY;
  } catch (e) {
    return NOBODY;
  }
}

function save(next) {
  current = next;
  try {
    var tmp = FILE + '.tmp';
    fs.mkdirSync(paths.config, { recursive: true });
    fs.writeFileSync(tmp, JSON.stringify(next, null, 2) + '\n');
    fs.renameSync(tmp, FILE);
  } catch (e) {
    require('../logger').child('console').warn('console.json not written', { err: e });
  }
}

function answer(s) {
  if (!current.profileId) {
    return Promise.resolve({ profile: null, since: null });
  }
  return s.profiles.get(current.profileId).then(function (profile) {
    return { profile: profile, since: current.since };
  }, function (err) {
    if (err.code !== 'NOT_FOUND') {
      throw err;
    }
    // removed since: nobody is on the console any more
    save(NOBODY);
    return { profile: null, since: null };
  });
}

router.use(authHttp.localOnly);

// → { profile: Profile | null, since }
router.get('/profile', handle(function (s) {
  return answer(s);
}));

// body: { profileId, pin? } → { profile, since }; { profileId: null } signs out.
// A profile with a PIN needs it (403 wrong, 429 locked out: the profiles'
// own unlock, which also records it as last used).
router.put('/profile', handle(function (s, req) {
  var body = req.body || {};
  if (!Object.prototype.hasOwnProperty.call(body, 'profileId')) {
    throw errors.invalid('profileId is required (null signs out)');
  }
  if (body.profileId !== null && typeof body.profileId !== 'string') {
    throw errors.invalid('profileId must be a string or null');
  }
  var before = current.profileId,
    pending = body.profileId === null ? Promise.resolve(null) :
      s.profiles.unlock(body.profileId, body.pin == null ? null : String(body.pin));
  return pending.then(function (profile) {
    save({ profileId: profile ? profile.id : null, since: new Date().toISOString() });
    if (current.profileId !== before) {
      events.publish('console.profile.changed', { profileId: current.profileId });
    }
    return answer(s);
  });
}));

module.exports = router;
