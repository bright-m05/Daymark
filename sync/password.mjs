const utf8 = new TextEncoder();

export function hex(bytes) {
  return Array.from(new Uint8Array(bytes), byte => byte.toString(16).padStart(2, '0')).join('');
}

export async function digest(text) {
  return hex(await crypto.subtle.digest('SHA-256', utf8.encode(text)));
}

export function passwordHash(proof, salt) {
  return digest('daymark-verifier-v1:' + salt + ':' + proof);
}

export function equalHash(a, b) {
  if (a.length !== b.length) return false;
  let difference = 0;
  for (let i = 0; i < a.length; i++) difference |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return difference === 0;
}
