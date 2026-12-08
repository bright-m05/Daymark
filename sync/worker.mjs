import { digest, equalHash, hex, passwordHash } from './password.mjs';

const uuid = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/i;
const accountName = /^[a-z0-9_-]{3,40}$/;
const imageName = /^[a-zA-Z0-9_-][a-zA-Z0-9_.-]{0,99}$/;
const json = (value, status = 200) => Response.json(value, { status, headers: { 'Cache-Control': 'no-store' } });
const failure = (status, error) => json({ error }, status);
const empty = () => new Response(null, { status: 204, headers: { 'Cache-Control': 'no-store' } });
const imageLimit = 512 * 1024;
const imageQuota = 50 * 1024 * 1024;
const totalImageQuota = 200 * 1024 * 1024;
const safeImage = name => typeof name === 'string' && imageName.test(name) && !name.includes('..');

class InvalidRequest extends Error {}
class PayloadTooLarge extends Error {}

async function read(req, max) {
  const reader = req.body?.getReader();
  if (!reader) throw new InvalidRequest();
  const chunks = [];
  let size = 0;
  while (true) {
    const part = await reader.read();
    if (part.done) break;
    size += part.value.byteLength;
    if (size > max) {
      await reader.cancel();
      throw new PayloadTooLarge();
    }
    chunks.push(part.value);
  }
  return new Blob(chunks);
}

async function body(req, max) {
  try {
    const value = JSON.parse(await (await read(req, max)).text());
    if (value && typeof value === 'object' && !Array.isArray(value)) return value;
  } catch (error) {
    if (!(error instanceof SyntaxError || error instanceof InvalidRequest)) throw error;
  }
  throw new InvalidRequest();
}

async function allowLogin(db, names, now) {
  const expires = now + 900;
  const statements = names.map(name => db.prepare(`
    INSERT INTO login_limits VALUES (?, ?, 1)
    ON CONFLICT(bucket) DO UPDATE SET
      attempts = CASE WHEN expires <= ? THEN 1 ELSE attempts + 1 END,
      expires = CASE WHEN expires <= ? THEN excluded.expires ELSE expires END
    RETURNING attempts
  `).bind(name, expires, now, now));
  statements.push(db.prepare('DELETE FROM login_limits WHERE expires <= ?').bind(now));
  const [ip, account] = await db.batch(statements);
  return ip.results[0].attempts <= 30 && account.results[0].attempts <= 12;
}

function loginFields(data) {
  const username = typeof data.username === 'string' ? data.username.trim().toLowerCase() : '';
  if (!accountName.test(username) || typeof data.proof !== 'string' || !/^[a-f0-9]{64}$/.test(data.proof) ||
      typeof data.device !== 'string' || !data.device.trim() || data.device.length > 80) return null;
  return { username, proof: data.proof, device: data.device };
}

async function setup(req, env) {
  const data = await body(req, 4096);
  const fields = loginFields(data);
  if (!fields || typeof data.invite !== 'string' || !/^[A-Za-z0-9_-]{32}$/.test(data.invite)) {
    return failure(400, 'setup_fields');
  }
  if (!/^[a-f0-9]{64}$/.test(env.OWNER_INVITE_HASH ?? '') ||
      !(Number(env.OWNER_INVITE_EXPIRES) > Date.now() / 1000) ||
      !equalHash(await digest(data.invite), env.OWNER_INVITE_HASH)) return failure(401, 'setup_code');
  if (data.check === true) {
    const alreadyCreated = await env.DB.prepare('SELECT 1 FROM accounts LIMIT 1').first();
    return alreadyCreated ? failure(409, 'setup_closed') : json({ setupAvailable: true });
  }
  const salt = hex(crypto.getRandomValues(new Uint8Array(16)));
  const hash = await passwordHash(fields.proof, salt);
  const result = await env.DB.prepare(`
    INSERT INTO accounts(username, salt, password_hash)
    SELECT ?, ?, ? WHERE NOT EXISTS(SELECT 1 FROM accounts LIMIT 1)
  `).bind(fields.username, salt, hash).run();
  return result.meta.changes ? json({ created: true }, 201) : failure(409, 'setup_closed');
}

async function login(req, db) {
  const fields = loginFields(await body(req, 4096));
  if (!fields) return failure(400, 'credentials');
  const { username, proof, device } = fields;
  const now = Math.floor(Date.now() / 1000);
  const ip = req.headers.get('CF-Connecting-IP') ?? 'local';
  if (!await allowLogin(db, ['ip:' + ip, 'account:' + username], now)) return failure(429, 'rate_limited');
  const account = await db.prepare('SELECT salt, password_hash FROM accounts WHERE username = ?').bind(username).first();
  const hash = await passwordHash(proof, account?.salt ?? '00'.repeat(16));
  if (!equalHash(hash, account?.password_hash ?? '00'.repeat(32)) || !account) return failure(401, 'credentials');
  const token = hex(crypto.getRandomValues(new Uint8Array(32)));
  const deviceID = crypto.randomUUID();
  const [, inserted] = await db.batch([
    db.prepare('DELETE FROM sessions WHERE expires <= ?').bind(now),
    db.prepare(`INSERT INTO sessions
      SELECT ?, ?, ?, ?, ?, ? WHERE EXISTS(SELECT 1 FROM accounts WHERE username = ? AND password_hash = ?)`)
      .bind(await digest(token), deviceID, username, device, hash, now + 30 * 86400, username, hash)
  ]);
  if (!inserted.meta.changes) return failure(401, 'credentials');
  return json({ username, deviceID, token });
}

async function authenticate(req, db) {
  const auth = req.headers.get('Authorization') ?? '';
  if (!/^Bearer [a-f0-9]{64}$/.test(auth)) return null;
  return db.prepare(`
    SELECT sessions.username, device_id FROM sessions JOIN accounts USING(username)
    WHERE token_hash = ? AND expires > ? AND credential_hash = password_hash
  `)
    .bind(await digest(auth.slice(7)), Math.floor(Date.now() / 1000)).first();
}

const graphemes = new Intl.Segmenter('und', { granularity: 'grapheme' });

function canonicalJSON(value) {
  return JSON.stringify(value, (_, item) => {
    if (item && typeof item === 'object' && !Array.isArray(item)) {
      return Object.fromEntries(Object.keys(item).sort().map(key => [key, item[key]]));
    }
    return item;
  });
}

function change(row) {
  return { key: row.key, version: row.version, value: JSON.parse(row.payload) };
}

async function pull(db, user, url) {
  const after = Number(url.searchParams.get('after') ?? '0');
  if (!Number.isSafeInteger(after) || after < 0) return failure(400, 'cursor');
  const { results } = await db.prepare(`
    SELECT c.key, c.version, c.payload FROM changes c
    WHERE c.username = ? AND c.version > ?
      AND c.version = (SELECT MAX(version) FROM changes WHERE username = c.username AND key = c.key)
    ORDER BY c.version LIMIT 21
  `).bind(user, after).all();
  return json({ changes: results.slice(0, 20).map(change), more: results.length > 20 });
}

async function push(req, env, user) {
  const { key, base, op, value } = await body(req, 256 * 1024);
  if (typeof key !== 'string' || !(uuid.test(key) || key === 'profile' || key === 'order') ||
      typeof op !== 'string' || !uuid.test(op) || !Number.isSafeInteger(base) || base < 0 ||
      (value === null ? !uuid.test(key) : !value || typeof value !== 'object' || Array.isArray(value))) return failure(400, 'change');
  if (uuid.test(key) && value && (typeof value.id !== 'string' || value.id.toLowerCase() !== key.toLowerCase())) return failure(400, 'record_id');
  if (key === 'profile' && (typeof value.name !== 'string' || !value.name.trim() || [...graphemes.segment(value.name)].length > 60))
    return failure(400, 'profile');
  if (key === 'order' && (!Array.isArray(value.ids) || value.ids.length > 5000 ||
      !value.ids.every(id => typeof id === 'string' && uuid.test(id)) ||
      new Set(value.ids.map(id => id.toLowerCase())).size !== value.ids.length ||
      (value.defaultDayID != null && !value.ids.includes(value.defaultDayID))))
    return failure(400, 'order');
  const image = key === 'profile' ? value?.avatar : value?.appearance?.photo;
  if (image != null && (!safeImage(image) || !await env.DB.prepare(
    'SELECT 1 FROM images WHERE username = ? AND name = ?'
  ).bind(user, image).first())) return failure(422, 'missing_image');
  const payload = JSON.stringify(value);
  const existing = env.DB.prepare('SELECT key, version, payload FROM changes WHERE username = ? AND operation = ?').bind(user, op);
  const latest = env.DB.prepare('SELECT key, version, payload FROM changes WHERE username = ? AND key = ? ORDER BY version DESC LIMIT 1').bind(user, key);
  const [, prior, current] = await env.DB.batch([
    env.DB.prepare(`
      INSERT INTO changes(username, key, operation, payload)
      SELECT ?, ?, ?, ? WHERE COALESCE(
        (SELECT MAX(version) FROM changes WHERE username = ? AND key = ?), 0
      ) = ?
      ON CONFLICT(username, operation) DO NOTHING
    `).bind(user, key, op, payload, user, key, base),
    existing, latest
  ]);
  if (prior.results.length) {
    const row = prior.results[0];
    return row.key === key && (row.payload === payload || canonicalJSON(JSON.parse(row.payload)) === canonicalJSON(value)) ? json(change(row)) : failure(400, 'operation_reused');
  }
  return current.results.length ? json(change(current.results[0]), 409) : failure(400, 'base');
}

async function image(req, db, user, name) {
  if (!safeImage(name)) return failure(400, 'image_name');
  if (req.method === 'GET') {
    const item = await db.prepare('SELECT jpeg_base64 FROM images WHERE username = ? AND name = ?').bind(user, name).first();
    return item ? new Response(Uint8Array.fromBase64(item.jpeg_base64), {
      headers: { 'Content-Type': 'image/jpeg', 'Cache-Control': 'no-store' }
    }) : failure(404, 'image');
  }
  if (req.method !== 'PUT') return failure(405, 'method');
  const bytes = new Uint8Array(await (await read(req, imageLimit)).arrayBuffer());
  if (bytes[0] !== 255 || bytes[1] !== 216 || bytes[2] !== 255) return failure(422, 'image_format');
  const sha = hex(await crypto.subtle.digest('SHA-256', bytes));
  const [, lookup] = await db.batch([
    db.prepare(`
      INSERT INTO images(username, name, sha, byte_count, jpeg_base64)
      SELECT ?, ?, ?, ?, ?
      WHERE COALESCE((SELECT SUM(byte_count) FROM images WHERE username = ?), 0) + ? <= ?
        AND COALESCE((SELECT SUM(byte_count) FROM images), 0) + ? <= ?
      ON CONFLICT(username, name) DO NOTHING
    `).bind(user, name, sha, bytes.byteLength, bytes.toBase64(),
      user, bytes.byteLength, imageQuota, bytes.byteLength, totalImageQuota),
    db.prepare('SELECT sha FROM images WHERE username = ? AND name = ?').bind(user, name)
  ]);
  const stored = lookup.results[0];
  if (!stored) return failure(413, 'image_quota');
  return stored.sha === sha ? empty() : failure(409, 'image_collision');
}

export default {
  async fetch(req, env) {
    try {
      const url = new URL(req.url);
      const path = url.pathname;
      if (path === '/health' && req.method === 'GET') {
        await env.DB.prepare('SELECT 1 FROM accounts LIMIT 1').first();
        return json({ ok: true, protocol: 1 });
      }
      if (path === '/v1/setup' && req.method === 'POST') return await setup(req, env);
      if (path === '/v1/login' && req.method === 'POST') return await login(req, env.DB);
      const session = await authenticate(req, env.DB);
      if (!session) return failure(401, 'session');
      const user = session.username;
      if (path === '/v1/changes') {
        if (req.method === 'GET') return await pull(env.DB, user, url);
        if (req.method === 'POST') return await push(req, env, user);
      }
      if (path.startsWith('/v1/images/')) return await image(req, env.DB, user, path.slice(11));
      if (path === '/v1/devices' && req.method === 'GET') {
        const data = await env.DB.prepare(`
          SELECT device_id AS id, device AS name FROM sessions JOIN accounts USING(username)
          WHERE sessions.username = ? AND expires > ? AND credential_hash = password_hash ORDER BY sessions.rowid DESC
        `)
          .bind(user, Math.floor(Date.now() / 1000)).all();
        return json(data.results);
      }
      if (path.startsWith('/v1/devices/') && req.method === 'DELETE') {
        await env.DB.prepare('DELETE FROM sessions WHERE username = ? AND device_id = ?').bind(user, path.slice(12)).run();
        return empty();
      }
      return failure(404, 'route');
    } catch (error) {
      if (error instanceof PayloadTooLarge) return failure(413, 'payload_size');
      if (error instanceof InvalidRequest) return failure(400, 'body');
      return failure(503, 'unavailable');
    }
  }
};
