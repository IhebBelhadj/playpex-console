# Work: the agents backend (playpex-work) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A service that runs Claude Code agents for the owner, each in its own git worktree, holds their permission requests and questions until someone answers, and is reachable from the TV and the phone through the media server at `/api/v1/work/*`.

**Architecture:** `apps/work` is a new Node service (ESM, Express) running as the owner on 127.0.0.1:28472. It wraps the Claude Agent SDK's `query()`, keeps its state in JSON files and per-agent JSONL logs, and streams changes over Server-Sent Events. The media server proxies `/api/v1/work/*` to it, adding a shared token, behind the access rule D8. The TV (Media Manager) and phone (dashboard) UIs come in later plans.

**Tech Stack:** Node 24 (ESM), Express 4, `@anthropic-ai/claude-agent-sdk`, the git CLI, `node:test`; the server side is the existing CommonJS server (`apps/server`) and `packages/protocol/openapi.yaml`.

**Spec:** `docs/work-plan.md` (§3 Architecture, D1, D5, D6, D8, D9, S1, W3). Out of this plan: reading and writing a project's files (the editor's plan, W5), the UIs (W4, W6), the remote and the keyboard (W1, W2).

## Global Constraints

- Agents run as the owner (the user the media server runs as), never as `tv`.
- playpex-work listens on `127.0.0.1` only, port `28472`; every request must carry `X-Playpex-Work-Token: <token>`, the token read from `<config>/Playpex/work.token` (`$XDG_CONFIG_HOME`, default `~/.config`), created with mode `0600` (32 random bytes, hex) if missing. Missing or wrong token → 401.
- Worktrees: `<data>/worktrees/<projectId>/<agentId>` on branch `work/<agentId>`, `<data>` = `$XDG_DATA_HOME/playpex-work` (default `~/.local/share/playpex-work`). Projects are never modified except by Merge.
- Approvals and questions never time out (D6): a pending request waits until answered, the agent is interrupted, or the service stops.
- The server's access rule (D8): the admin's session (phone, dashboard) passes; the console (loopback, `X-Playpex-Client: playpex-console/…`, no Origin) passes only while the console's profile equals the server setting `work.consoleProfileId` (`null` by default: the console has no Work access until the owner sets it). `security.consoleAdmin` alone never grants Work.
- Commits: a subject line only, `feat(work): …` / `feat(server): …`, no body, no `Co-Authored-By` or any Claude attribution (CLAUDE.md).
- Do not modify `~/projects/Playpex`.

## Review Focus

- **The service restarts while an agent waits for an approval**: the agent comes back `interrupted`, its request is gone, and sending it a message resumes the same Claude session (Task 4 test `restart marks running agents interrupted` and `send resumes an interrupted agent`).
- **A request answered twice, or after the agent was interrupted**: 409 `REQUEST_GONE`, nothing else changes (Task 4 test `answering a gone request throws REQUEST_GONE`; Task 5 maps it to 409).
- **Merging an agent whose branch conflicts with the project**: `{ok: false, conflicts: [paths]}`, and the project's checkout is left exactly as before (`git merge --abort`) (Task 3 test `merge with a conflict aborts and lists files`).
- **A project with uncommitted changes**: the worktree starts from the project's `HEAD`; the dirty files stay in the project, untouched (Task 3 test `worktree starts from HEAD and leaves a dirty checkout alone`).
- **playpex-work is down or not installed**: the server answers 503 `WORK_UNAVAILABLE` within 2 s, and a dropped SSE client leaves no listener behind (Task 6 tests `503 when the service is down`; Task 5 test `closing an event stream removes its listener`).

---

### Task 0: Spike S1, the Agent SDK as the owner (throwaway)

No code is kept. The result goes into `docs/work-plan.md` §8 S1, and any field name that differs from this plan's Interfaces is corrected in this plan before Task 4.

- [ ] **Step 1:** In the scratchpad, `npm init -y && npm i @anthropic-ai/claude-agent-sdk`, and write `spike.mjs` calling `query({prompt: 'Run `ls` then ask me one question with AskUserQuestion', options: {cwd: <a temp git repo>, canUseTool}})`, printing every message as JSON and every `canUseTool(toolName, input, opts)` call, answering allow.
- [ ] **Step 2:** Run it as the owner **with `ANTHROPIC_API_KEY` unset**, from a non-login context like the service's: `systemd-run --user --wait --pipe node spike.mjs`.
  Expected: it authenticates with the owner's Claude Code login, or fails with an auth error. Record which.
- [ ] **Step 3:** Record in `docs/work-plan.md` §8 S1: how it authenticated (or that `ANTHROPIC_API_KEY` is required, read by the service from `<config>/Playpex/work.env`), the `system`/`init` message's session id field, the `result` message's fields (`subtype`, `total_cost_usd`), the `AskUserQuestion` input shape and how answers go back (`updatedInput.answers`), and how `query()` resumes (`options.resume`).
- [ ] **Step 4:** Commit the doc change: `git commit -m "docs(work): the Agent SDK spike's result"`

### Task 1: The service's skeleton: config, token, health

**Files:**
- Create: `apps/work/package.json` (`"name": "@playpex/work"`, `"type": "module"`, scripts `start: node bin/playpex-work.js`, `test: node --test 'test/**/*.test.js'`; deps `express`, `@anthropic-ai/claude-agent-sdk`)
- Create: `apps/work/src/config.js`, `apps/work/src/server.js`, `apps/work/bin/playpex-work.js`
- Create: `apps/work/test/config.test.js`, `apps/work/test/server.test.js`
- Modify: root `package.json` scripts: `"work": "npm start -w apps/work"`, `"test:work": "npm test -w apps/work"`

**Interfaces:**
- Produces: `loadConfig(env = process.env) → {host: '127.0.0.1', port: number, dataDir, worktreesDir, token}` (`PLAYPEX_WORK_PORT` overrides 28472; `XDG_CONFIG_HOME`, `XDG_DATA_HOME` honoured; creates the token file and dirs).
- Produces: `createApp({config, agents, store, git}) → express.Application`. Its token middleware is applied to every route; Task 5 adds the routes. `GET /health → {ok: true, version}`.
- Produces: `bin/playpex-work.js` wires config → store → git → agents → app, listens on `config.host:config.port`, stops cleanly on SIGTERM.

- [ ] **Step 1: Write the failing tests**

```js
test('creates a 0600 token once and reuses it', () => {
  const env = { XDG_CONFIG_HOME: tmp('cfg'), XDG_DATA_HOME: tmp('data') };
  const a = loadConfig(env), b = loadConfig(env);
  assert.match(a.token, /^[0-9a-f]{64}$/);
  assert.equal(b.token, a.token);
  assert.equal(fs.statSync(path.join(env.XDG_CONFIG_HOME, 'Playpex/work.token')).mode & 0o777, 0o600);
  assert.equal(a.port, 28472);
  assert.equal(a.worktreesDir, path.join(env.XDG_DATA_HOME, 'playpex-work/worktrees'));
});
test('rejects requests without the token', async () => {
  assert.equal((await get('/health')).status, 401);
  assert.equal((await get('/health', { 'X-Playpex-Work-Token': 'nope' })).status, 401);
  assert.deepEqual(await (await get('/health', { 'X-Playpex-Work-Token': token })).json(), { ok: true, version: pkg.version });
});
```

- [ ] **Step 2:** `npm install && npm run test:work` → FAIL (modules missing).
- [ ] **Step 3:** Implement `loadConfig` and `createApp` (token compared with `crypto.timingSafeEqual`; errors as `{error: {code, message}}` like the server's).
- [ ] **Step 4:** `npm run test:work` → PASS.
- [ ] **Step 5:** `git add apps/work package.json package-lock.json && git commit -m "feat(work): the playpex-work service's skeleton: config, token, health"`

### Task 2: The store: projects, agents, logs

**Files:**
- Create: `apps/work/src/store.js`, `apps/work/test/store.test.js`

**Interfaces:**
- Produces: `createStore(dataDir) → {projects, agents, log}`:
  - `projects.list() → Project[]`, `projects.get(id) → Project | null`, `projects.add({path, name?}) → Project`, `projects.remove(id)`. `Project = {id, name, path, addedAt}`; `id` is a slug of the name, made unique; `name` defaults to the folder's name. `add` doesn't check git: Task 5 does, with `git.isRepo`.
  - `agents.list() → Agent[]`, `agents.get(id)`, `agents.put(agent)` (whole record). The `Agent` shape is Task 4's.
  - `log.append(agentId, entry) → seq` (seq from 1, per agent), `log.read(agentId, {after = 0}) → [{seq, at, ...entry}]`.
- Files: `<dataDir>/projects.json`, `<dataDir>/agents.json` (written tmp + rename), `<dataDir>/logs/<agentId>.jsonl` (appended).

- [ ] **Step 1: Write the failing tests**: `add gives unique slugs` (`/a/web` and `/b/web` → `web`, `web-2`), `agents survive a reopen` (put, `createStore(sameDir).agents.get` equals it), `log reads after a seq` (append 3, `read(id, {after: 1})` returns seqs 2 and 3), `a torn last line is skipped` (append 2, then append `{"seq":` garbage to the file; `read` returns the 2 and `append` gives seq 3).
- [ ] **Step 2:** `npm run test:work` → FAIL.
- [ ] **Step 3:** Implement `createStore`.
- [ ] **Step 4:** `npm run test:work` → PASS.
- [ ] **Step 5:** `git commit -m "feat(work): the store: projects, agents and their logs"`

### Task 3: Git: worktrees, diffs, merge

**Files:**
- Create: `apps/work/src/git.js`, `apps/work/test/git.test.js` (real git in temp repos; `git config user.*` set per test repo)

**Interfaces:**
- Produces (all async, `execFile('git', …)`, never a shell):
  - `isRepo(dir) → boolean`
  - `createWorktree({repo, dir, branch}) → {base}`: `git -C repo worktree add -b branch dir HEAD`; `base` = the commit it started from.
  - `removeWorktree({repo, dir, branch})`: `worktree remove --force`, then `branch -D`.
  - `diff({dir, base}) → {files: [{path, status: 'added'|'modified'|'deleted'|'renamed', additions, deletions}], patch}`: everything since `base`, committed or not, untracked files included (`git add -N .` first, in the worktree).
  - `commitAll({dir, message}) → {commit | null}` (null when nothing changed)
  - `merge({repo, branch}) → {ok: true, commit} | {ok: false, conflicts: string[]}`: `merge --no-ff branch` in `repo`; on conflict lists `diff --name-only --diff-filter=U`, then `merge --abort`. Refuses with `{ok: false, conflicts: [], reason: 'DIRTY'}` when the project's checkout has uncommitted changes to tracked files.

- [ ] **Step 1: Write the failing tests**
  - `worktree starts from HEAD and leaves a dirty checkout alone`: repo with `a.txt` committed and then modified (uncommitted); `createWorktree` → the worktree's `a.txt` has the committed text; the repo's `a.txt` still has the modified text.
  - `diff sees new, changed and deleted files`: in the worktree add `b.txt` (untracked), change `a.txt`, delete `c.txt` → three files with statuses `added`, `modified`, `deleted`.
  - `merge brings the branch in`: commitAll in the worktree, `merge` → `ok: true`, the repo has the change.
  - `merge with a conflict aborts and lists files`: change `a.txt` differently in repo (committed) and worktree (committed) → `{ok: false, conflicts: ['a.txt']}`, `git -C repo status --porcelain` is empty, HEAD unchanged.
  - `merge refuses a dirty project`: → `reason: 'DIRTY'`, nothing changed.
- [ ] **Step 2:** `npm run test:work` → FAIL.
- [ ] **Step 3:** Implement `git.js`.
- [ ] **Step 4:** `npm run test:work` → PASS.
- [ ] **Step 5:** `git commit -m "feat(work): git worktrees, diffs and merges for agents"`

### Task 4: Agents: running, requests, answers, restart

**Files:**
- Create: `apps/work/src/agents.js`, `apps/work/test/agents.test.js`, `apps/work/test/fake-query.js`

**Interfaces:**
- Consumes: `createStore` (Task 2), `git` (Task 3).
- Produces: `createAgents({store, git, query, worktreesDir, newId = randomId}) → EventEmitter & {...}`; `query` is the SDK's `query` (tests pass `fakeQuery`).
  - `start({projectId, prompt, model?, permissionMode = 'default'}) → Agent`: creates the worktree (D9), the record, and runs `query({prompt, options: {cwd: worktree, model, permissionMode, canUseTool, resume?}})` in the background.
  - `send(agentId, text) → Agent`: allowed when `idle`, `failed` or `interrupted`; a new `query` with `options.resume = agent.sessionId`. Otherwise throws `code: 'BUSY'`.
  - `interrupt(agentId)`: calls the running query's `interrupt()`; state `interrupted`; a pending request is dropped (its `canUseTool` promise resolves `{behavior: 'deny', message: 'Interrupted', interrupt: true}`).
  - `answer(agentId, requestId, reply) → Agent`: `reply` is `{allow: true, always?: boolean}` | `{allow: false, message: string}` | `{answers: {[question: string]: string}}`. Throws `code: 'REQUEST_GONE'` when `requestId` isn't the agent's pending one.
  - `diff(agentId)`, `merge(agentId)` (commitAll with the agent's title, then `git.merge`; on `ok` state `merged` and the worktree removed), `discard(agentId)` (interrupt if running, remove the worktree and branch, state `discarded`).
  - `list()`, `get(id)`, `recover()`: called once at start; every agent in `starting`, `working` or `waiting` becomes `interrupted`, `request: null`.
  - Events: `'agent'` (the whole Agent, on every change), `'message'` (`{agentId, seq, message}`, after `store.log.append`).
- `Agent = {id, projectId, title, prompt, model, permissionMode, state, sessionId, branch, worktree, base, request, costUsd, createdAt, updatedAt, error}`; `state ∈ starting | working | waiting | idle | failed | interrupted | merged | discarded`; `title` = the prompt's first line, cut to 80 characters.
- `request = {id, kind: 'tool' | 'question', tool, input, questions?, suggestions?, at}`: `kind: 'question'` when the tool is `AskUserQuestion` (`questions` = its `input.questions`).
- State rules: `system`/`init` message → `sessionId`, `working`; `canUseTool` → `waiting` with `request`; answer → `working`; `result` `success` → `idle` and `costUsd += total_cost_usd`; `result` error or a thrown query → `failed` with `error`. Every SDK message goes to the log as `{message}`.
- Allow-always: an `always: true` answer returns the SDK's `suggestions` as `updatedPermissions`; nothing is stored by playpex-work itself.

- [ ] **Step 1: Write `fake-query.js`**: `fakeQuery(script)` returns a `query` function whose async iterator plays `script` (an array of messages and `{ask: toolName, input}` steps that call `options.canUseTool` and wait for it), with `interrupt()`; it records each call's `options` in `fakeQuery.calls`.
- [ ] **Step 2: Write the failing tests**
  - `an agent runs to idle`: script `[init('s1'), assistantText('done'), result(0.02)]` → events end with state `idle`, `sessionId: 's1'`, `costUsd: 0.02`; `store.log.read` has 3 entries; `calls[0].options.cwd` is the worktree.
  - `a tool request waits until answered`: script asks `Bash {command: 'ls'}` → state `waiting`, `request.kind: 'tool'`; `answer(id, request.id, {allow: true})` → the fake's canUseTool resolved `{behavior: 'allow', updatedInput: {command: 'ls'}}`; state ends `idle`.
  - `deny carries the message`: `{allow: false, message: 'use git status'}` → resolved `{behavior: 'deny', message: 'use git status'}`.
  - `a question gets answers back`: asks `AskUserQuestion {questions: [{question: 'Which db?', …}]}` → `request.kind: 'question'`; answer `{answers: {'Which db?': 'sqlite'}}` → resolved `updatedInput.answers` equals it.
  - `answering a gone request throws REQUEST_GONE`: answer twice → second throws `REQUEST_GONE`; answer with a wrong id → throws.
  - `restart marks running agents interrupted`: an agent left `waiting` in the store → after `createAgents(...).recover()` it's `interrupted`, `request: null`.
  - `send resumes an interrupted agent`: then `send(id, 'go on')` → `calls.at(-1).options.resume === 's1'`, prompt `'go on'`.
  - `send while working throws BUSY`.
  - `merge marks merged and removes the worktree` (fake query writes a file in `cwd` before `result`).
- [ ] **Step 3:** `npm run test:work` → FAIL.
- [ ] **Step 4:** Implement `agents.js`.
- [ ] **Step 5:** `npm run test:work` → PASS.
- [ ] **Step 6:** `git commit -m "feat(work): agents on the Agent SDK: requests, answers, resume, merge"`

### Task 5: The service's API and event stream

**Files:**
- Modify: `apps/work/src/server.js`, `apps/work/bin/playpex-work.js` (calls `agents.recover()` before listening)
- Create: `apps/work/test/api.test.js` (the app with `fakeQuery`, on port 0)

**Interfaces:**
- Consumes: `createStore`, `git`, `createAgents`.
- Produces (all JSON, token required; errors `{error: {code, message}}`):

| Route | Body → answer | Errors |
|---|---|---|
| `GET /projects` | → `Project[]` | |
| `POST /projects` | `{path, name?}` → `Project` | 400 `NOT_A_REPO` (absolute path, `git.isRepo`) |
| `DELETE /projects/:id` | → `{ok: true}` | 409 `HAS_AGENTS` while it has agents not merged or discarded |
| `GET /agents` | → `Agent[]`, newest first | |
| `POST /agents` | `{projectId, prompt, model?, permissionMode?}` → `Agent` (201) | 404 `NOT_FOUND`, 400 `INVALID` (empty prompt; `permissionMode` ∉ `default`, `acceptEdits`, `plan`) |
| `GET /agents/:id` | → `Agent` | 404 |
| `GET /agents/:id/messages?after=N` | → `[{seq, at, message}]` | 404 |
| `POST /agents/:id/messages` | `{text}` → `Agent` | 409 `BUSY` |
| `POST /agents/:id/interrupt` | → `Agent` | |
| `POST /agents/:id/requests/:requestId` | `reply` → `Agent` | 409 `REQUEST_GONE`, 400 `INVALID` |
| `GET /agents/:id/diff` | → `{files, patch}` | |
| `POST /agents/:id/merge` | → `{ok, commit?, conflicts?, reason?}` | |
| `DELETE /agents/:id` | → `Agent` (discarded) | |
| `GET /events` | SSE: `event: agent` (Agent), `event: message` (`{agentId, seq, message}`); a `: ping` comment every 25 s | |

`bypassPermissions` is not accepted from the API (agents always ask).

- [ ] **Step 1: Write the failing tests**: one per row's main answer and each listed error, plus `the event stream sends agent changes` (open `/events`, `POST /agents`, read an `event: agent` frame with its id) and `closing an event stream removes its listener` (`agents.listenerCount('agent')` back to its value before the stream opened, after the client aborts).
- [ ] **Step 2:** `npm run test:work` → FAIL.
- [ ] **Step 3:** Implement the routes.
- [ ] **Step 4:** `npm run test:work` → PASS.
- [ ] **Step 5:** `git commit -m "feat(work): the playpex-work API and its event stream"`

### Task 6: The media server's `/api/v1/work` and the protocol

**Files:**
- Create: `apps/server/lib/routes/work.js`, `apps/server/test/work.test.js`
- Modify: `apps/server/lib/api.js:785` (mount `v1.use('/work', require('./routes/work'))` next to `/console`)
- Modify: `apps/server/lib/auth/http.js` (add `requireWork`, export it)
- Modify: `apps/server/lib/routes/console.js` (export `currentProfileId() → string | null` alongside the router: `module.exports = router; module.exports.currentProfileId = …`)
- Modify: `apps/server/lib/settings.js` (defaults: `work: { consoleProfileId: null, port: 28472 }`)
- Modify: `packages/protocol/openapi.yaml` (the server settings' `work` object; paths `/work/projects`, `/work/projects/{projectId}`, `/work/agents`, `/work/agents/{agentId}`, `…/messages`, `…/interrupt`, `…/requests/{requestId}`, `…/diff`, `…/merge`, `/work/events`; schemas `WorkProject`, `WorkAgent`, `WorkRequest`, `WorkReply`, `WorkDiff`, `WorkMergeResult`; error codes `WORK_UNAVAILABLE`, `REQUEST_GONE`, `BUSY`, `NOT_A_REPO`, `HAS_AGENTS` where the spec lists codes), then `npm run generate -w packages/protocol`

**Interfaces:**
- Consumes: the Task 5 routes, the token file (`paths.config/work.token`, read on each request so a reinstalled service's new token is picked up).
- Produces: `requireWork(req, res, next)`: the D8 rule (Global Constraints). Unknown → `ADMIN_REQUIRED`.
- Produces: `/api/v1/work/*` forwarded verbatim (method, path after `/work`, query, JSON body) to `127.0.0.1:<work.port>` with the token header added and the client's headers dropped; responses piped back, SSE included (no buffering, `res.flushHeaders()`); connection refused or 2 s connect timeout → 503 `WORK_UNAVAILABLE`.

- [ ] **Step 1: Write the failing tests** (the real server as in `test/remote.test.js`, with a stub playpex-work: an Express app on a port set through `work.port`, checking the token):
  - `the admin reaches the service` (cookie session → `GET /work/agents` 200, the stub saw the token and not the cookie).
  - `the console needs the owner's profile` (console headers, `consoleAdmin` on, `work.consoleProfileId` null → 401 `ADMIN_REQUIRED`; set it to the console's current profile → 200; another profile → 401).
  - `a device token is refused` (`ADMIN_REQUIRED`).
  - `503 when the service is down` (stub stopped → 503 `WORK_UNAVAILABLE` in under 2 s).
  - `events stream through` (stub writes one SSE frame; the client reads it before the stub ends the response).
  - `answers conform to the spec` (`conforms('WorkAgent', …)` for a stub agent).
- [ ] **Step 2:** `npm run test:server` → the new tests FAIL.
- [ ] **Step 3:** Implement `requireWork`, `currentProfileId`, `routes/work.js`, the settings default, the OpenAPI section; regenerate the protocol types.
- [ ] **Step 4:** `npm run test:server` → all PASS, `contract.test.js` included.
- [ ] **Step 5:** `git commit -m "feat(server): /api/v1/work, playpex-work behind the admin or the owner's console profile"`

### Task 7: Installing it as a service

**Files:**
- Create: `shell/server/playpex-work.service` (like `playpex-media-server.service`: `User=@USER@`, `WorkingDirectory=@REPO@`, `ExecStart=@NODE@ @REPO@/apps/work/bin/playpex-work.js`, `Environment=HOME=<owner home>` so the SDK finds the owner's Claude login, `Restart=on-failure`; `EnvironmentFile=-<owner config>/Playpex/work.env` for S1's API key case)
- Modify: `shell/server/install-server.sh` (substitute and install both units, `systemctl enable --now playpex-work`)
- Modify: `docs/work-plan.md` (W3 status line), `CLAUDE.md` (layout row for `apps/work`; commands `npm run work`, `npm run test:work`)

- [ ] **Step 1:** Write the unit and the install change.
- [ ] **Step 2:** `sudo shell/server/install-server.sh`, then `systemctl status playpex-work` → active; `curl -s -H "X-Playpex-Work-Token: $(cat ~/.config/Playpex/work.token)" 127.0.0.1:28472/health` → `{"ok":true,…}`; `curl -s 127.0.0.1:28472/health` → 401.
- [ ] **Step 3: End to end with the real SDK**: as the admin (`curl` with the dashboard's cookie, or the console with `work.consoleProfileId` set), `POST /api/v1/work/projects {path: <a throwaway repo>}`, `POST /api/v1/work/agents {prompt: "Create hello.txt saying hi, then ask me with AskUserQuestion whether to commit"}`; watch `/api/v1/work/events`; answer the tool request (allow) and the question; `GET …/diff` lists `hello.txt`; `POST …/merge` → `ok: true`; the repo has `hello.txt`. Then `sudo systemctl restart playpex-work` during a pending request → the agent is `interrupted`; `POST …/messages {text: 'continue'}` resumes it.
- [ ] **Step 4:** `git commit -m "feat(work): playpex-work installed as the owner's system service"`
