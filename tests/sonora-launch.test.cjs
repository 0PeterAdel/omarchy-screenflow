const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const net = require('node:net');
const { spawnSync } = require('node:child_process');

const launcher = path.resolve(__dirname, '../sonora-engine');

async function fixture(t) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sf-launch-'));
  const bin = path.join(dir, 'bin');
  const config = path.join(dir, 'config', 'screenflow');
  fs.mkdirSync(bin);
  fs.mkdirSync(config, { recursive: true });
  const socket = path.join(dir, 'wayland-test');
  const server = net.createServer();
  await new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(socket, resolve);
  });
  t.after(async () => {
    await new Promise(resolve => server.close(resolve));
    fs.rmSync(dir, { recursive: true, force: true });
  });
  const script = (name, body) => fs.writeFileSync(path.join(bin, name),
    '#!/bin/bash\n' + body, { mode: 0o755 });
  script('sonora', 'printf "%s|%s|%s\\n" "${WAYLAND_DISPLAY:-}" "${DISPLAY:-}" "$*"\n');
  script('sleep', 'exit 0\n');
  script('systemctl', [
    'printf x >> "$TEST_CALLS"',
    'if [[ "${TEST_DELAY:-0}" = 1 && $(wc -c < "$TEST_CALLS") -eq 1 ]]; then exit 0; fi',
    'printf "%s\\n" "${TEST_MANAGER_ENV:-}"'
  ].join('\n') + '\n');
  fs.writeFileSync(path.join(config, 'sonora-path'), path.join(bin, 'sonora') + '\n');
  const calls = path.join(dir, 'calls');
  const env = { PATH: bin + ':/usr/bin:/bin', HOME: dir,
    XDG_CONFIG_HOME: path.join(dir, 'config'), XDG_RUNTIME_DIR: dir, TEST_CALLS: calls };
  const run = (args = [], extra = {}) => spawnSync('/bin/bash', [launcher, ...args], {
    env: { ...env, ...extra }, encoding: 'utf8', timeout: 5000
  });
  return { run, calls, socket, dir, config };
}

test('GUI launch uses an inherited live Wayland socket without querying systemd', async t => {
  const f = await fixture(t);
  const r = f.run([], { WAYLAND_DISPLAY: 'wayland-test', DISPLAY: ':7' });
  assert.equal(r.status, 0);
  assert.equal(r.stdout.trim(), 'wayland-test|:7|');
  assert.equal(fs.existsSync(f.calls), false);
});

test('GUI launch also accepts an absolute Wayland socket path', async t => {
  const f = await fixture(t);
  const r = f.run([], { WAYLAND_DISPLAY: f.socket });
  assert.equal(r.status, 0);
  assert.equal(r.stdout.trim(), f.socket + '||');
});

test('early user service waits for graphical environment to become available', async t => {
  const f = await fixture(t);
  const r = f.run([], { TEST_DELAY: '1', TEST_MANAGER_ENV: 'WAYLAND_DISPLAY=wayland-test\nDISPLAY=:4' });
  assert.equal(r.status, 0);
  assert.equal(r.stdout.trim(), 'wayland-test|:4|');
  assert.equal(fs.readFileSync(f.calls, 'utf8'), 'xx');
});

test('stale inherited display is replaced by a live manager display', async t => {
  const f = await fixture(t);
  const r = f.run([], { WAYLAND_DISPLAY: 'missing', TEST_MANAGER_ENV: 'WAYLAND_DISPLAY=wayland-test' });
  assert.equal(r.status, 0);
  assert.equal(r.stdout.trim(), 'wayland-test||');
});

test('GUI launch fails rather than creating a headless instance without a live socket', async t => {
  const f = await fixture(t);
  fs.writeFileSync(path.join(f.dir, 'not-a-socket'), '');
  const r = f.run([], { TEST_MANAGER_ENV: 'WAYLAND_DISPLAY=not-a-socket' });
  assert.equal(r.status, 1);
  assert.match(r.stderr, /Wayland session not ready/);
  assert.equal(r.stdout, '');
  assert.equal(fs.readFileSync(f.calls, 'utf8').length, 30);
});

test('CLI queries and availability remain independent of the graphical session', async t => {
  const f = await fixture(t);
  const available = f.run(['--available']);
  assert.equal(available.status, 0);
  assert.equal(available.stdout.trim(), 'true');
  const r = f.run(['--json', 'current']);
  assert.equal(r.status, 0);
  assert.equal(r.stdout.trim(), '||--json current');
  assert.equal(fs.existsSync(f.calls), false);
});

test('missing engine retains optional providers and queue responses', async t => {
  const f = await fixture(t);
  fs.writeFileSync(path.join(f.config, 'sonora-path'), '/nonexistent/sonora\n');
  assert.equal(f.run(['--available']).stdout.trim(), 'false');
  assert.deepEqual(JSON.parse(f.run(['--json', 'providers']).stdout), []);
  assert.deepEqual(JSON.parse(f.run(['--json', 'queue']).stdout), {current:null, upcoming:[]});
  assert.equal(f.run().status, 1);
  assert.equal(fs.existsSync(f.calls), false);
});
