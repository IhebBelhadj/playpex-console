#!/usr/bin/env python3
"""A stand-in Playpex Media Server for trying the console's screens without
touching the real one: the routes the console uses, in memory, answered like
the real server (docs/api in the Playpex repo). No events WebSocket (the
console's client copes: it retries with back-off).

    tools/fake-server.py [port]          default 28479

Profiles: Iheb (no PIN), Sam (PIN 1234), Kid (a kids profile).
Downloads: four, two of them running (their progress moves as time passes).
"""
import json, re, sys, time, uuid
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 28479

def now():
    return datetime.now(timezone.utc).isoformat().replace('+00:00', 'Z')

def profile(name, avatar, kid=False, pin=None):
    return {'id': str(uuid.uuid4()), 'name': name, 'avatar': avatar, 'isKid': kid,
            '_pin': pin, 'preferences': {}, 'createdAt': now(), 'lastUsedAt': None}

PROFILES = [profile('Iheb', 'avatar-01'), profile('Sam', 'avatar-07', pin='1234'),
            profile('Kid', 'avatar-04', kid=True)]
CONSOLE = {'profileId': None, 'since': None}
LAST = {'id': PROFILES[0]['id']}

GB = 1024 ** 3

def download(h, name, size, done, state, speed=0, peers=0, title=None, intent='download'):
    return {'infoHash': h * 40, 'name': name, 'state': state, 'intent': intent, 'error': None,
            'sizeBytes': size, 'doneBytes': done, 'progress': done / size, 'uploadedBytes': 0, 'ratio': 0,
            'downloadSpeed': speed, 'uploadSpeed': 0, 'peers': peers, 'seeds': peers // 2, 'eta': None,
            'checking': None, 'fileCount': 1, 'selectedFiles': None, 'title': title, 'addedBy': 'admin',
            'profileId': None, 'removeWhenWatched': False, 'label': None, 'queuePosition': None, 'forced': False,
            'seedRatio': None, 'seedMinutes': None, 'downLimitKBps': None, 'upLimitKBps': None, 'swarm': None,
            'pieceMap': None, 'savePath': '/downloads', 'addedAt': now(),
            'completedAt': now() if done >= size else None, 'lastActiveAt': now()}

DOWNLOADS = [
    download('a', 'Dune.Part.Two.2024.2160p.WEB-DL.mkv', 18.4 * GB, 11.2 * GB, 'downloading', 6.1 * 1024 ** 2, 48,
             {'mediaType': 'movie', 'tmdbId': 693134, 'title': 'Dune: Part Two'}),
    download('b', 'Severance.S02E05.1080p.WEB.h264', 2.1 * GB, 0.4 * GB, 'downloading', 2.4 * 1024 ** 2, 17,
             {'mediaType': 'tv', 'tmdbId': 95396, 'season': 2, 'episode': 5, 'title': 'Severance · S02E05'}),
    download('c', 'Ubuntu 24.04.1 Desktop amd64', 5.8 * GB, 1.9 * GB, 'paused'),
    download('d', 'The.Bear.S03.1080p.WEB', 14.0 * GB, 14.0 * GB, 'seeding', 0, 9,
             {'mediaType': 'tv', 'tmdbId': 136315, 'title': 'The Bear · Season 3'}),
]
CLOCK = {'t': time.time()}

def advance():
    t = time.time()
    dt, CLOCK['t'] = t - CLOCK['t'], t
    for d in DOWNLOADS:
        if d['state'] != 'downloading':
            continue
        d['doneBytes'] = min(d['sizeBytes'], d['doneBytes'] + d['downloadSpeed'] * dt * 40)
        d['progress'] = d['doneBytes'] / d['sizeBytes']
        d['eta'] = int((d['sizeBytes'] - d['doneBytes']) / d['downloadSpeed']) if d['downloadSpeed'] else None
        if d['doneBytes'] >= d['sizeBytes']:
            d.update(state='seeding', downloadSpeed=0, eta=None, completedAt=now())

def dl(h):
    return next((d for d in DOWNLOADS if d['infoHash'] == h), None)

def public(p):
    out = {k: v for k, v in p.items() if not k.startswith('_')}
    out['hasPin'] = bool(p['_pin'])
    return out

def find(pid):
    return next((p for p in PROFILES if p['id'] == pid), None)

class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        sys.stderr.write('fake-server: ' + fmt % args + '\n')

    def answer(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def fail(self, status, code, message):
        self.answer(status, {'error': message, 'code': code})

    def body(self):
        n = int(self.headers.get('Content-Length') or 0)
        return json.loads(self.rfile.read(n) or b'{}') if n else {}

    def console(self):
        p = find(CONSOLE['profileId'])
        return {'profile': public(p) if p else None, 'since': CONSOLE['since'] if p else None}

    def route(self, method):
        path = self.path.split('?')[0]
        if not path.startswith('/api/v1/'):
            return self.fail(404, 'NOT_FOUND', 'No route')
        path = path[len('/api/v1'):]
        if method == 'GET' and path == '/server':
            return self.answer(200, {'id': 'fake', 'name': 'fake-server', 'version': '0.0.0', 'apiVersion': 2,
                                     'minApiVersion': 1, 'auth': 'pairing', 'features': {}})
        if method == 'GET' and path == '/profiles':
            return self.answer(200, {'profiles': [public(p) for p in PROFILES], 'lastUsedId': LAST['id'], 'maxProfiles': 8})
        if method == 'POST' and path == '/profiles':
            b = self.body()
            name = str(b.get('name') or '').strip()
            if not name:
                return self.fail(400, 'INVALID', 'name is required')
            if any(p['name'].lower() == name.lower() for p in PROFILES) or len(PROFILES) >= 8:
                return self.fail(409, 'CONFLICT', 'Name taken or too many profiles')
            p = profile(name, b.get('avatar') or 'avatar-01', bool(b.get('isKid')))
            PROFILES.append(p)
            return self.answer(201, public(p))
        m = re.fullmatch(r'/profiles/([^/]+)/pin', path)
        if method == 'PUT' and m:
            p = find(m.group(1))
            if not p:
                return self.fail(404, 'NOT_FOUND', 'Profile not found')
            p['_pin'] = self.body().get('pin')
            return self.answer(200, public(p))
        if path == '/console/profile':
            if method == 'GET':
                return self.answer(200, self.console())
            if method == 'PUT':
                b = self.body()
                if 'profileId' not in b:
                    return self.fail(400, 'INVALID', 'profileId is required')
                if b['profileId'] is None:
                    CONSOLE.update(profileId=None, since=now())
                    return self.answer(200, self.console())
                p = find(b['profileId'])
                if not p:
                    return self.fail(404, 'NOT_FOUND', 'Profile not found')
                if p['_pin'] and b.get('pin') != p['_pin']:
                    return self.fail(403, 'FORBIDDEN', 'Wrong PIN')
                p['lastUsedAt'] = now()
                LAST['id'] = p['id']
                CONSOLE.update(profileId=p['id'], since=now())
                return self.answer(200, self.console())
        advance()
        if method == 'GET' and path == '/downloads':
            return self.answer(200, DOWNLOADS)
        if method == 'POST' and path == '/downloads':
            link = str(self.body().get('link') or '')
            m = re.search(r'btih:([0-9a-fA-F]{40})', link) or re.fullmatch(r'([0-9a-fA-F]{40})', link)
            if not m:
                return self.fail(400, 'INVALID', 'Not a magnet link or an info hash')
            h = m.group(1).lower()
            if not dl(h):
                n = re.search(r'dn=([^&]+)', link)
                d = download('0', n.group(1).replace('+', ' ') if n else None, 3.5 * GB, 0, 'downloading', 3.2 * 1024 ** 2, 21)
                d['infoHash'] = h
                DOWNLOADS.append(d)
            return self.answer(200, dl(h))
        m = re.fullmatch(r'/downloads/([0-9a-f]{40})/(pause|start)', path)
        if method == 'POST' and m:
            d = dl(m.group(1))
            if not d:
                return self.fail(404, 'NOT_FOUND', 'No such download')
            if m.group(2) == 'pause':
                d.update(state='paused', downloadSpeed=0, eta=None)
            elif d['doneBytes'] < d['sizeBytes']:
                d.update(state='downloading', downloadSpeed=2.8 * 1024 ** 2)
            return self.answer(200, d)
        # the Downloads app's details: files, peers, trackers, changes
        m = re.fullmatch(r'/downloads/([0-9a-f]{40})(/files|/peers|/trackers|/recheck|/reannounce)?', path)
        if m and dl(m.group(1)):
            d, what = dl(m.group(1)), m.group(2)
            if method == 'GET' and what is None:
                size = d['sizeBytes']
                names = ['Sample/' + (d['name'] or 'video') + '.mkv', 'Sample/Subs/English.srt', 'Sample/Extras/Making of.mkv', 'Sample/poster.jpg']
                parts = [0.86, 0.001, 0.13, 0.009]
                files = [{'name': n.split('/')[-1], 'path': n, 'ref': 'r%d' % i, 'size': size * f, 'offset': 0,
                          'selected': i != 2, 'doneBytes': size * f * d['progress']} for i, (n, f) in enumerate(zip(names, parts))]
                return self.answer(200, dict(d, files=files))
            if method == 'GET' and what == '/peers':
                peers = [{'address': '81.%d.12.%d:51413' % (i, 40 + i), 'client': c, 'flags': 'D', 'progress': p,
                          'downloadSpeed': sp, 'uploadSpeed': sp / 9, 'downloaded': 0, 'uploaded': 0}
                         for i, (c, p, sp) in enumerate([('qBittorrent 5.0.1', 1.0, 1.2e6), ('Transmission 4.0.6', 0.73, 640e3), ('libtorrent 2.0', 1.0, 310e3)])]
                return self.answer(200, {'running': True, 'availability': 3.4, 'peers': peers})
            if method == 'GET' and what == '/trackers':
                ts = [{'url': u, 'status': st, 'seeds': se, 'peers': pe, 'message': None, 'ours': False, 'added': False, 'swarm': None}
                      for u, st, se, pe in [('udp://tracker.opentrackr.org:1337/announce', 'working', 412, 37), ('udp://open.stealth.si:80/announce', 'working', 198, 12), ('udp://tracker.torrent.eu.org:451/announce', 'error', None, None)]]
                return self.answer(200, {'running': True, 'scraping': False, 'trackers': ts})
            if method == 'PUT' and what == '/files':
                return self.answer(200, d)
            if method == 'PATCH' and what is None:
                b = self.body()
                if 'force' in b:
                    d['forced'] = bool(b['force'])
                return self.answer(200, d)
            if method == 'POST' and what in ('/recheck', '/reannounce'):
                return self.answer(200, {'ok': True})
        m = re.fullmatch(r'/console/downloads/([0-9a-f]{40})', path)
        if method == 'DELETE' and m:
            if 'data=keep' not in self.path and 'data=delete' not in self.path:
                return self.fail(400, 'INVALID', 'data must be keep or delete')
            d = dl(m.group(1))
            if not d:
                return self.fail(404, 'NOT_FOUND', 'No such download')
            DOWNLOADS.remove(d)
            return self.answer(200, {'ok': True})
        # the admin's routes, as Playpex Console's Settings use them (security.consoleAdmin on)
        if method == 'GET' and path == '/admin/plugins':
            return self.answer(200, {'plugins': PLUGINS, 'kept': [], 'developerMode': False, 'publisherKeys': [], 'devDir': '', 'pluginsDir': ''})
        m = re.fullmatch(r'/admin/plugins/([a-z0-9.-]+)', path)
        if method == 'PATCH' and m:
            p = next((x for x in PLUGINS if x['id'] == m.group(1)), None)
            if not p:
                return self.fail(404, 'NOT_FOUND', 'No such plugin')
            p['enabled'] = bool(self.body().get('enabled'))
            p['state'] = 'enabled' if p['enabled'] else 'disabled'
            return self.answer(200, p)
        m = re.fullmatch(r'/admin/plugins/([a-z0-9.-]+)/settings', path)
        if m and m.group(1) in PLUGIN_SETTINGS:
            ps = PLUGIN_SETTINGS[m.group(1)]
            if method == 'PUT':
                for k, v in (self.body().get('values') or {}).items():
                    if any(d['key'] == k and d['type'] == 'secret' for d in ps['definitions']):
                        ps['secrets'][k] = bool(v)
                    else:
                        ps['server'][k] = v
            return self.answer(200, ps)
        # the user settings (@playpex/protocol settings.js): this device's, a profile's
        if method == 'GET' and path == '/settings':
            pid = (re.search(r'[?&]profile=([^&]+)', self.path) or [None, None])[1]
            return self.answer(200, {'device': USER_DEVICE, 'profile': USER_PROFILE.setdefault(pid, dict(PROFILE_DEFAULTS)) if pid else None})
        if method == 'PATCH' and path == '/settings/device':
            USER_DEVICE.update(self.body())
            return self.answer(200, USER_DEVICE)
        m = re.fullmatch(r'/profiles/([^/]+)/settings', path)
        if method == 'PATCH' and m:
            values = USER_PROFILE.setdefault(m.group(1), dict(PROFILE_DEFAULTS))
            values.update(self.body())
            return self.answer(200, values)
        # the library's folders, as the console's Settings › Library uses them
        if method == 'GET' and path == '/admin/library':
            return self.answer(200, {'folders': FOLDERS, 'scan': {'running': False, 'queue': []}, 'matchers': []})
        if method == 'POST' and path == '/admin/library/folders':
            b = self.body()
            f = folder('f' + str(len(FOLDERS) + 1), b.get('path', ''), b.get('kind', 'mixed'), 0)
            FOLDERS.append(f)
            return self.answer(201, f)
        m = re.fullmatch(r'/admin/library/folders/([^/]+)', path)
        if m:
            f = next((x for x in FOLDERS if x['id'] == m.group(1)), None)
            if not f:
                return self.fail(404, 'NOT_FOUND', 'No such folder')
            if method == 'PATCH':
                f.update({k: v for k, v in self.body().items() if k in ('kind', 'audience', 'dlna')})
                return self.answer(200, f)
            if method == 'DELETE':
                if f['builtin']:
                    return self.fail(409, 'CONFLICT', 'The download folder stays')
                FOLDERS.remove(f)
                return self.answer(200, {'ok': True})
        if method == 'POST' and path == '/admin/library/scan':
            return self.answer(200, {'running': False, 'queue': []})
        if method == 'POST' and path == '/admin/restart':
            return self.answer(200, {'ok': True})
        if path == '/admin/settings':
            if method == 'PUT':
                body = self.body()
                self.body = lambda: body
                for group, values in body.items():
                    SETTINGS.setdefault(group, {}).update(values)
            later = [g + '.' + k for g, v in (self.body().items() if method == 'PUT' else []) for k in v if g + '.' + k in RESTART]
            view = {'settings': SETTINGS, 'sources': {}, 'env': {}, 'file': '', 'logLevels': ['error', 'warn', 'info', 'debug'],
                    'engines': [{'id': 'torrent-stream', 'name': 'torrent-stream', 'available': True}, {'id': 'rqbit', 'name': 'rqbit', 'available': True}],
                    'engine': SETTINGS['downloads']['engine']}
            if method == 'PUT':
                return self.answer(200, {'settings': view, 'changed': [], 'restartRequired': later, 'lockedByEnv': []})
            return self.answer(200, view)
        return self.fail(404, 'NOT_FOUND', 'No route ' + method + ' ' + path)

    def do_GET(self): self.route('GET')
    def do_POST(self): self.route('POST')
    def do_PUT(self): self.route('PUT')
    def do_DELETE(self): self.route('DELETE')
    def do_PATCH(self): self.route('PATCH')

PLUGINS = [
    {'id': 'opensubtitles', 'name': 'OpenSubtitles', 'version': '1.4.0', 'description': 'Subtitles in your languages, found by the film or episode', 'origin': 'repository', 'enabled': True, 'state': 'enabled', 'error': None},
    {'id': 'torrentio', 'name': 'Torrentio', 'version': '2.1.0', 'description': 'Torrents for films and shows', 'origin': 'repository', 'enabled': True, 'state': 'enabled', 'error': None},
    {'id': 'trakt', 'name': 'Trakt', 'version': '0.9.2', 'description': None, 'origin': 'url', 'enabled': False, 'state': 'disabled', 'error': None},
]
PLUGIN_SETTINGS = {
    'opensubtitles': {'plugin': 'opensubtitles', 'state': 'enabled', 'personal': [], 'profiles': [], 'secrets': {'apiKey': True},
        'definitions': [
            {'key': 'languages', 'scope': 'server', 'type': 'choice', 'label': 'Language', 'level': 'basic', 'options': [{'value': 'en', 'label': 'English'}, {'value': 'fr', 'label': 'French'}, {'value': 'ar', 'label': 'Arabic'}]},
            {'key': 'hearingImpaired', 'scope': 'server', 'type': 'switch', 'label': 'Subtitles for the hard of hearing', 'level': 'basic'},
            {'key': 'maxResults', 'scope': 'server', 'type': 'number', 'label': 'Results per search', 'level': 'basic', 'min': 5, 'max': 50, 'step': 5, 'integer': True},
            {'key': 'apiKey', 'scope': 'server', 'type': 'secret', 'label': 'API key', 'level': 'advanced', 'description': 'From opensubtitles.com'},
            {'key': 'clearCache', 'scope': 'server', 'type': 'action', 'label': 'Forget found subtitles', 'level': 'advanced'},
        ],
        'server': {'languages': 'en', 'hearingImpaired': False, 'maxResults': 20}},
}
USER_DEVICE = {'player.streamQuality': 'auto', 'subtitles.size': 'medium', 'player.volume': 100}
PROFILE_DEFAULTS = {'player.autoplayNext': True, 'player.preferLocalFiles': True, 'player.autoplayKind': 'ask',
                    'player.audioLanguage': 'original', 'player.subtitleLanguage': 'off', 'player.subtitleForcedOnly': False}
USER_PROFILE = {}
SETTINGS = {
    'general': {'serverName': 'playpex', 'port': 28470, 'logLevel': 'info'},
    'network': {'lanSharing': True, 'discovery': True, 'hostname': 'playpex', 'allowedHosts': [], 'corsOrigins': []},
    'security': {'requirePairingOnLoopback': False, 'pairingRequestMinutes': 10, 'consoleAdmin': True},
    'storage': {'downloadDir': ''},
    'streaming': {'maxTorrents': 4, 'maxTranscodes': 2, 'maxLive': 2, 'idleTimeoutMinutes': 10},
    'downloads': {'engine': 'torrent-stream', 'peerPort': 6881, 'portForwarding': False, 'maxActive': 3, 'seedRatio': 1,
                  'seedMinutes': 0, 'uploadSlots': 10, 'downLimitKBps': 0, 'upLimitKBps': 0, 'paused': False},
    'dlna': {'enabled': False, 'port': 28472},
    'cast': {'enabled': True, 'youtube': False},
    'metadata': {'language': 'en-US', 'region': ''},
    'providers': {'tmdbApiKey': '', 'openSubtitlesApiKey': '', 'wyzieApiKey': ''},
}
RESTART = {'storage.downloadDir', 'downloads.engine', 'downloads.peerPort', 'downloads.portForwarding', 'network.lanSharing', 'security.pairingRequestMinutes'}

def folder(fid, path, kind, ok, builtin=False):
    return {'id': fid, 'path': path, 'kind': kind, 'audience': 'everyone', 'dlna': False, 'matcher': None, 'builtin': builtin,
            'status': 'ok', 'addedAt': now(), 'lastScanAt': now(), 'counts': {'ok': ok, 'missing': 0, 'unmatched': 2 if ok else 0, 'ignored': 0},
            'scanning': False, 'queued': False}
FOLDERS = [folder('f0', '/home/iheb/.cache/Playpex/torrent_data', 'mixed', 12, True),
           folder('f1', '/mnt/data/Films', 'movies', 214), folder('f2', '/mnt/data/Series', 'shows', 987)]

print(f'fake Playpex server on http://127.0.0.1:{PORT}', flush=True)
ThreadingHTTPServer(('127.0.0.1', PORT), Handler).serve_forever()
