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
import time
import uuid
import urllib.error
import urllib.request

ROOT = Path(__file__).resolve().parent
KEYS = Path('/home/bright/bright_workspace/Daymark/All_Token.txt')
NAME = 'daymark-sync'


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


def account_credentials(username):
    password = getpass.getpass('Password: ')
    if not 12 <= len(password) <= 256 or password != getpass.getpass('Confirm password: '):
        raise SystemExit('Passwords must match and contain 12–256 characters')
    salt = secrets.token_hex(16)
    proof = hashlib.pbkdf2_hmac('sha256', password.encode(), f'daymark-login-v1:{username}'.encode(), 600_000).hex()
    verifier = hashlib.sha256(f'daymark-verifier-v1:{salt}:{proof}'.encode()).hexdigest()
    return salt, verifier


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('action', choices=['deploy', 'create', 'reset', 'prepare-account'])
    parser.add_argument('username', nargs='?')
    parser.add_argument('--sql-file', type=Path)
    parser.add_argument('--existing-database', type=uuid.UUID, help='Deploy against an initialized D1 database')
    parser.add_argument('--invite-file', type=Path, help='Store the first-account setup code in a private file')
    args = parser.parse_args()
    if args.action != 'deploy' and (args.existing_database or args.invite_file):
        parser.error('Database and invite options are only for deploy')
    username = (args.username or '').strip().lower()
    if args.action != 'deploy' and not re.fullmatch('[a-z0-9_-]{3,40}', username):
        parser.error('Enter a username with 3–40 letters, numbers, underscores or hyphens')
    if args.action == 'prepare-account':
        if args.sql_file is None:
            parser.error('Use --sql-file to choose a new local file')
        salt, verifier = account_credentials(username)
        with os.fdopen(os.open(args.sql_file, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), 'w') as file:
            file.write(f"INSERT INTO accounts VALUES ('{username}', '{salt}', '{verifier}');\n")
        print('Account SQL saved to the private file. Execute it in the Daymark D1 console.')
        return
    if KEYS.stat().st_mode & 0o077:
        raise SystemExit('Credential file must be private (0600)')
    keys = json.loads(KEYS.read_text())
    account = keys['CLOUDFLARE_ACCOUNT_ID']
    token = os.environ.get('DAYMARK_SYNC_CLOUDFLARE_TOKEN') or keys.get('DAYMARK_SYNC_CLOUDFLARE_TOKEN') or keys['CLOUDFLARE_API_TOKEN']

    def cf(path, method='GET', payload=None):
        return request(account, token, path, method, payload)

    initialize = args.existing_database is None
    if initialize:
        databases = cf('d1/database?name=' + NAME)
        database = next((db for db in databases if db['name'] == NAME), None)
        if args.action == 'deploy' and not database:
            database = cf('d1/database', 'POST', {'name': NAME})
        if not database:
            raise SystemExit('Deploy the sync service first')
        database_id = database['uuid']
    else:
        database_id = str(args.existing_database)

    def sql(statement, params=None):
        values = cf(f'd1/database/{database_id}/query', 'POST', {'sql': statement, 'params': params or []})
        if not all(item.get('success') for item in values):
            raise SystemExit('Database query failed')
        return values

    if args.action == 'deploy':
        if initialize:
            for statement in (ROOT / 'schema.sql').read_text().split(';'):
                if statement.strip():
                    sql(statement)
        config = {
            'name': NAME, 'main': str(ROOT / 'worker.mjs'), 'compatibility_date': '2026-11-01',
            'workers_dev': True, 'preview_urls': False, 'observability': {'enabled': False},
            'd1_databases': [{'binding': 'DB', 'database_name': NAME, 'database_id': database_id}],
        }
        if args.invite_file:
            if not args.invite_file.exists():
                with os.fdopen(os.open(args.invite_file, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), 'w') as file:
                    file.write(secrets.token_urlsafe(24) + '\n')
            if args.invite_file.is_symlink() or args.invite_file.stat().st_mode & 0o077:
                raise SystemExit('Setup code file must be private (0600)')
            code = args.invite_file.read_text().strip()
            if not re.fullmatch('[A-Za-z0-9_-]{32}', code):
                raise SystemExit('Invalid setup code file')
            config['vars'] = {
                'OWNER_INVITE_HASH': hashlib.sha256(code.encode()).hexdigest(),
                'OWNER_INVITE_EXPIRES': str(int(time.time()) + 7 * 86400),
            }
            print('First-account setup code is in the private file; it is valid for seven days or until the account is created.', flush=True)
        executable = Path.home() / '.local/share/daymark/publish-tools/node_modules/.bin/wrangler'
        env = dict(os.environ, CLOUDFLARE_API_TOKEN=token, CLOUDFLARE_ACCOUNT_ID=account,
                   WRANGLER_SEND_METRICS='false')
        with tempfile.TemporaryDirectory(prefix='daymark-sync-') as folder:
            path = Path(folder) / 'wrangler.json'
            path.write_text(json.dumps(config))
            result = subprocess.run([str(executable), 'deploy', '--config', str(path)], env=env,
                                    capture_output=True, text=True, timeout=180)
            if result.returncode:
                raise SystemExit('Wrangler deployment failed; output omitted to protect credentials')
            print(f'Deployed {NAME}.')
        return

    present = bool(sql('SELECT username FROM accounts WHERE username = ?', [username])[0]['results'])
    if present != (args.action == 'reset'):
        raise SystemExit('Account already exists' if present else 'Account does not exist')
    salt, hashed = account_credentials(username)
    if args.action == 'create':
        sql('INSERT INTO accounts VALUES (?, ?, ?)', [username, salt, hashed])
    else:
        # The session credential hash is checked on every request. Rotation invalidates old sessions immediately.
        sql('UPDATE accounts SET salt = ?, password_hash = ? WHERE username = ?', [salt, hashed, username])
    print(f'Account {args.action} complete.')


if __name__ == '__main__':
    main()
