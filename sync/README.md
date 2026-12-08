# Daymark private sync

This Worker is independent of the public update mirror and the web widget bridge.
D1 stores revisions, device sessions, and compressed JPEG images. Images are served through
an authenticated account-scoped endpoint. The iOS app compresses only the cloud copy
to at most 512 KiB. The server allows 50 MiB of images per account and 200 MiB across
the service, measured before base64 storage overhead.

`python3 sync/manage.py deploy` provisions the resources and applies the schema.
Use an account-scoped Cloudflare token with Workers Scripts Edit and D1 Edit. Provide it as `DAYMARK_SYNC_CLOUDFLARE_TOKEN` in the
existing private credentials file or the process environment. The script can also
use the existing Cloudflare token if it has those permissions. It never prints credentials.
The iOS endpoint expects `daymark-sync.white-bright.workers.dev`.

For an already initialized D1 database, `deploy --existing-database UUID`
uses the existing Workers deployment credential and binding without needing D1
API write permission. Add `--invite-file` with a private path outside Git to
enable creating the first account in the app. The code expires seven days
after provisioning, and account creation closes the setup route even if the
code has not expired. In Daymark open **Data sync → Sign in → Set up the first
account**. Enter the code and choose a username and password. On later devices,
sign in directly with the same username and password.

`python3 sync/manage.py create USERNAME` creates a user. The password is entered
interactively without echo. The iOS app derives a login credential with PBKDF2-SHA256
(600,000 rounds) off its UI thread. The Worker stores only a separately salted
verifier of that credential. Send credentials only over HTTPS, and never log request bodies. `python3 sync/manage.py reset USERNAME` rotates the
password and revokes device sessions. Users can also revoke individual sessions
from Daymark’s data sync page.

If the deployment token cannot write to D1, `python3 sync/manage.py prepare-account USERNAME
--sql-file /path/outside/the/repository/account.sql` prompts for your password locally
and writes an owner-only SQL file with the salted verifier. Run that SQL in the
`daymark-sync` D1 dashboard console. Close or clear the console afterward and
remove the local SQL file. Never share it or add it to Git.

With the project's pinned Wrangler installation, run the integration test with:

```sh
NODE_PATH="$HOME/.local/share/daymark/publish-tools/node_modules" node --test sync/tests/api.test.mjs
```

Test two SideStore installations before formal publication. Confirm restoring
onto an empty device, merging two existing libraries, replay after a dropped
response, concurrent edits, deletion without resurrection, image transfer and
device revocation. Keep independent local backups during acceptance.
