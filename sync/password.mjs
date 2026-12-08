const utf8 = new TextEncoder();

export function hex(bytes) {
  return Array.from(new Uint8Array(bytes), byte => byte.toString(16).padStart(2, '0')).join('');
}

export async function digest(text) {
  return hex(await crypto.subtle.digest('SHA-256', utf8.encode(text)));
}

export async function passwordHash(password, salt) {
  const key = await crypto.subtle.importKey('raw', utf8.encode(password), 'PBKDF2', false, ['deriveBits']);
  const saltBytes = Uint8Array.from(salt.match(/../g), byte => Number.parseInt(byte, 16));
  const bits = await crypto.subtle.deriveBits({
    name: 'PBKDF2', hash: 'SHA-256', salt: saltBytes, iterations: 600_000
  }, key, 256);
  return hex(bits);
}

export function equalHash(a, b) {
  if (a.length !== b.length) return false;
  let difference = 0;
  for (let i = 0; i < a.length; i++) difference |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return difference === 0;
}
