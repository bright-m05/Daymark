CREATE TABLE IF NOT EXISTS accounts (
  username TEXT PRIMARY KEY,
  salt TEXT NOT NULL,
  password_hash TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS sessions (
  token_hash TEXT PRIMARY KEY,
  device_id TEXT NOT NULL UNIQUE,
  username TEXT NOT NULL REFERENCES accounts(username),
  device TEXT NOT NULL,
  credential_hash TEXT NOT NULL,
  expires INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS sessions_account ON sessions(username);
CREATE TABLE IF NOT EXISTS login_limits (
  bucket TEXT PRIMARY KEY,
  expires INTEGER NOT NULL,
  attempts INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS changes (
  version INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT NOT NULL REFERENCES accounts(username),
  key TEXT NOT NULL,
  operation TEXT NOT NULL,
  payload TEXT NOT NULL,
  UNIQUE(username, operation)
);
CREATE INDEX IF NOT EXISTS changes_pull ON changes(username, version);
CREATE INDEX IF NOT EXISTS changes_latest ON changes(username, key, version DESC);
CREATE TABLE IF NOT EXISTS images (
  username TEXT NOT NULL REFERENCES accounts(username),
  name TEXT NOT NULL,
  sha TEXT NOT NULL,
  byte_count INTEGER NOT NULL CHECK (byte_count BETWEEN 1 AND 524288),
  jpeg_base64 TEXT NOT NULL,
  PRIMARY KEY(username, name)
);
