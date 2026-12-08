#!/usr/bin/env python3
"""Provision the Daymark sync service and manage its accounts without exposing secrets."""
import argparse
import getpass
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import subprocess
import tempfile
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parent
KEYS = Path('/home/bright/bright_workspace/Daymark/All_Token.txt')
NAME = 'daymark-sync'
BUCKET = 'daymark-sync-private-images'


def request(account, token, path, method='GET', payload=None):
    url = f'https://api.cloudflare.com/client/v4/accounts/{account}/{path}'
    data = json.dumps(payload).encode() if payload is not None else None
    req = urllib.request.Request(url, method=method, data=data, headers={
        'Authorization': 'Bearer ' + token, 'Content-Type': 'application/json',
        'User-Agent': 'Daymark-Sync-Admin',
    })
    try:
        with urllib.request.urlopen(req, timeout=20) as response:
            value = json.load(response)
    except urllib.error.HTTPError as error:
        codes = [item.get('code') for item in json.load(error).get('errors', [])]
        raise SystemExit(f'{method} {path}: HTTP {error.code}, Cloudflare codes {codes}') from None
    if not value.get('success'):
        raise SystemExit(f'{method} {path}: Cloudflare request failed')
    return value.get('result')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('action', choices=['deploy', 'create', 'reset'])
    parser.add_argument('username', nargs='?')
    args = parser.parse_args()
    if KEYS.stat().st_mode & 0o077:
        raise SystemExit('Credential file must be private (0600)')
    keys = json.loads(KEYS.read_text())
    account = keys['CLOUDFLARE_ACCOUNT_ID']
    token = os.environ.get('DAYMARK_SYNC_CLOUDFLARE_TOKEN') or keys.get('DAYMARK_SYNC_CLOUDFLARE_TOKEN') or keys['CLOUDFLARE_API_TOKEN']

    def cf(path, method='GET', payload=None):
        return request(account, token, path, method, payload)

    databases = cf('d1/database?name=' + NAME)
    database = next((db for db in databases if db['name'] == NAME), None)
    if args.action == 'deploy':
        buckets = cf('r2/buckets')['buckets']
        if not database:
            database = cf('d1/database', 'POST', {'name': NAME})
        if not any(bucket['name'] == BUCKET for bucket in buckets):
            cf('r2/buckets', 'POST', {'name': BUCKET})
    if not database:
        raise SystemExit('Deploy the sync service first')
    database_id = database['uuid']

    def sql(statement, params=None):
        values = cf(f'd1/database/{database_id}/query', 'POST', {'sql': statement, 'params': params or []})
        if not all(item.get('success') for item in values):
            raise SystemExit('Database query failed')
        return values

    if args.action == 'deploy':
        for statement in (ROOT / 'schema.sql').read_text().split(';'):
            if statement.strip():
                sql(statement)
        config = {
            'name': NAME, 'main': str(ROOT / 'worker.mjs'), 'compatibility_date': '2026-11-01',
            'workers_dev': True, 'preview_urls': False, 'observability': {'enabled': False},
            'd1_databases': [{'binding': 'DB', 'database_name': NAME, 'database_id': database_id}],
            'r2_buckets': [{'binding': 'IMAGES', 'bucket_name': BUCKET}],
        }
        executable = Path.home() / '.local/share/daymark/publish-tools/node_modules/.bin/wrangler'
        env = dict(os.environ, CLOUDFLARE_API_TOKEN=token, CLOUDFLARE_ACCOUNT_ID=account,
                   WRANGLER_SEND_METRICS='false')
        with tempfile.TemporaryDirectory(prefix='daymark-sync-') as folder:
            path = Path(folder) / 'wrangler.json'
            path.write_text(json.dumps(config))
            subprocess.run([str(executable), 'deploy', '--config', str(path)], env=env, check=True)
        return

    username = (args.username or '').strip().lower()
    if not re.fullmatch('[a-z0-9_-]{3,40}', username):
        raise SystemExit('Enter a username with 3–40 letters, numbers, underscores or hyphens')
    present = bool(sql('SELECT username FROM accounts WHERE username = ?', [username])[0]['results'])
    if present != (args.action == 'reset'):
        raise SystemExit('Account already exists' if present else 'Account does not exist')
    password = getpass.getpass('Password: ')
    if not 12 <= len(password) <= 256 or password != getpass.getpass('Confirm password: '):
        raise SystemExit('Passwords must match and contain 12–256 characters')
    salt = secrets.token_bytes(16)
    hashed = hashlib.pbkdf2_hmac('sha256', password.encode(), salt, 600_000).hex()
    if args.action == 'create':
        sql('INSERT INTO accounts VALUES (?, ?, ?)', [username, salt.hex(), hashed])
    else:
        # The session credential hash is checked on every request. Rotation invalidates old sessions immediately.
        sql('UPDATE accounts SET salt = ?, password_hash = ? WHERE username = ?', [salt.hex(), hashed, username])
    print(f'Account {args.action} complete.')


if __name__ == '__main__':
    main()
