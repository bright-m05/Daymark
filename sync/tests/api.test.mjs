import assert from 'node:assert/strict';
import { test } from 'node:test';
import { randomUUID, pbkdf2Sync } from 'node:crypto';
import { createRequire } from 'node:module';
const { Miniflare } = createRequire(import.meta.url)('miniflare');
import { readFile } from 'node:fs/promises';
import { passwordHash, digest } from '../password.mjs';

test('authenticated incremental sync, conflicts, replay, deletion and isolation', async t => {
  const modules = Object.fromEntries(await Promise.all(['worker.mjs', 'password.mjs'].map(async file => [
    file, { type: 'esm', contents: await readFile(new URL('../' + file, import.meta.url), 'utf8') }
  ])));
  const invite = 'a'.repeat(32);
  const mf = new Miniflare({ workers: [{ config: {
    name: 'sync', compatibilityDate: '2026-11-01', manifest: { mainModule: 'worker.mjs', modules },
    env: { DB: { type: 'd1', id: 'test-db' }, OWNER_INVITE_HASH: { type: 'text', value: await digest(invite) }, OWNER_INVITE_EXPIRES: { type: 'text', value: String(Math.floor(Date.now()/1000) + 300) } }
  } }] });
  t.after(() => mf.dispose());
  const db = await mf.getD1Database('DB');
  const schema = await readFile(new URL('../schema.sql', import.meta.url), 'utf8');
  await db.batch(schema.split(';').filter(s => s.trim()).map(s => db.prepare(s)));
  const salt = '00'.repeat(16);
  const proof = (username, password) => pbkdf2Sync(password, 'daymark-login-v1:' + username, 600_000, 32, 'sha256').toString('hex');
  const call = (path, { method = 'GET', body, token } = {}) => mf.dispatchFetch('https://sync.test/v1/' + path, {
    method, headers: { ...(token ? { Authorization: 'Bearer ' + token } : {}), ...(body ? { 'Content-Type': 'application/json' } : {}) },
    body: body && JSON.stringify(body)
  });
  const login = async (username, password = 'correct password') => call('login', { method: 'POST', body: { username, proof: proof(username, password), device: 'iPhone' } });
  const setup = (username, code) => call('setup', { method: 'POST', body: {
    username, proof: proof(username, 'correct password'), device: 'iPhone', invite: code
  } });
  assert.equal((await setup('alice', 'b'.repeat(32))).status, 401);
  const inspectSetup = () => call('setup', { method: 'POST', body: {
    username: 'alice', proof: proof('alice', 'correct password'), device: 'iPhone', invite, check: true
  } });
  assert.equal((await inspectSetup()).status, 200);
  assert.deepEqual((await Promise.all([setup('alice', invite), setup('owner-race', invite)])).map(r => r.status).sort(), [201, 409]);
  assert.equal((await inspectSetup()).status, 409);
  // Use whichever concurrent request won as the owner, then create the independent isolation fixture.
  const owner = (await db.prepare('SELECT username FROM accounts').first()).username;
  await db.prepare('INSERT INTO accounts VALUES (?, ?, ?)').bind('bob', salt, await passwordHash(proof('bob', 'correct password'), salt)).run();
  assert.equal((await login(owner, 'wrong')).status, 401);
  const a = await (await login(owner)).json();
  const b = await (await login(owner)).json();
  const c = await (await login('bob')).json();
  assert.equal((await call('changes')).status, 401);
  const id = randomUUID();
  const push = async (token, key, base, value, op = randomUUID()) => {
    const res = await call('changes', { token, method: 'POST', body: { key, base, value, op } });
    return [res.status, await res.json()];
  };
  const op = randomUUID();
  const value = { id, name: 'First' };
  const [, first] = await push(a.token, id, 0, value, op);
  assert.equal(first.value.name, 'First');
  assert.deepEqual((await push(a.token, id, 0, value, op))[1], first);
  const reordered = { name: 'First', id };
  assert.deepEqual(await push(a.token, id, 0, reordered, op), [200, first]);
  assert.equal((await push(b.token, id, 0, { id, name: 'Offline edit' }))[0], 409);
  const [status, deletion] = await push(b.token, id, first.version, null);
  assert.equal(status, 200);
  assert.equal(deletion.value, null);
  assert.equal((await push(a.token, id, first.version, value))[0], 409);
  assert.deepEqual((await (await call('changes?after=' + first.version, { token: a.token })).json()).changes, [deletion]);
  assert.deepEqual((await (await call('changes', { token: c.token })).json()).changes, []);
  const longName = '👨‍👩‍👧‍👦'.repeat(20);
  assert.equal((await push(a.token, 'profile', 0, { name: longName }))[0], 200);
  const picture = 'cover.jpg';
  assert.equal((await push(a.token, id, deletion.version, { id, appearance: { photo: picture } }))[0], 422);
  const upload = await mf.dispatchFetch('https://sync.test/v1/images/' + picture, {
    method: 'PUT', headers: { Authorization: 'Bearer ' + a.token }, body: new Uint8Array([255, 216, 255, 217])
  });
  assert.equal(upload.status, 204);
  const downloaded = await call('images/' + picture, { token: b.token });
  assert.equal(downloaded.status, 200);
  assert.deepEqual(new Uint8Array(await downloaded.arrayBuffer()), new Uint8Array([255, 216, 255, 217]));
  assert.equal((await call('images/' + picture, { token: c.token })).status, 404);
  const uploadImage = (name, body) => mf.dispatchFetch('https://sync.test/v1/images/' + name, {
    method: 'PUT', headers: { Authorization: 'Bearer ' + a.token }, body
  });
  assert.equal((await uploadImage(picture, new Uint8Array([255, 216, 255, 217]))).status, 204);
  assert.equal((await uploadImage(picture, new Uint8Array([255, 216, 255, 218]))).status, 409);
  assert.equal((await uploadImage('too-large.jpg', new Uint8Array(512 * 1024 + 1))).status, 413);
  assert.equal((await push(a.token, id, deletion.version, { id, appearance: { photo: picture } }))[0], 200);
  assert.equal((await call('devices/' + b.deviceID, { method: 'DELETE', token: a.token })).status, 204);
  assert.equal((await call('changes', { token: b.token })).status, 401);
  assert.equal((await call('devices', { token: a.token })).status, 200);
  await db.prepare('UPDATE accounts SET password_hash = ? WHERE username = ?').bind('new hash', owner).run();
  assert.equal((await call('changes', { token: a.token })).status, 401);
  assert.equal((await call('changes', { token: c.token })).status, 200);
});
