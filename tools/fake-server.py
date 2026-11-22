#!/usr/bin/env python3
"""A stand-in Playpex Media Server for trying the console's screens without
touching the real one: the routes the console uses, in memory, answered like
the real server (docs/api in the Playpex repo). No events WebSocket (the
console's client copes: it retries with back-off).

    tools/fake-server.py [port]          default 28479

Profiles: Iheb (no PIN), Sam (PIN 1234), Kid (a kids profile).
"""
import json, re, sys, uuid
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
        return self.fail(404, 'NOT_FOUND', 'No route ' + method + ' ' + path)

    def do_GET(self): self.route('GET')
    def do_POST(self): self.route('POST')
    def do_PUT(self): self.route('PUT')

print(f'fake Playpex server on http://127.0.0.1:{PORT}', flush=True)
ThreadingHTTPServer(('127.0.0.1', PORT), Handler).serve_forever()
