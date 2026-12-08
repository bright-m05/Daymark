# Daymark private sync

This Worker is independent of the public update mirror and the web widget bridge.
D1 is the source of cloud revisions and device sessions. R2 is private and images
are always served through an authenticated, account-scoped endpoint.

`python3 sync/manage.py deploy` provisions the resources and applies the schema.
Use an account-scoped Cloudflare token with Workers Scripts Edit, D1 Edit and
Workers R2 Storage Edit. Provide it as `DAYMARK_SYNC_CLOUDFLARE_TOKEN` in the
existing private credentials file or the process environment. The script can also
use the existing Cloudflare token if it has those permissions. It never prints credentials.
The iOS endpoint expects `daymark-sync.white-bright.workers.dev`.

`python3 sync/manage.py create USERNAME` creates a user. The password is entered
interactively without echo. `python3 sync/manage.py reset USERNAME` rotates the
password and revokes device sessions. Users can also revoke individual sessions
from Daymark’s data sync page.

With the project's pinned Wrangler installation, run the integration test with:

```sh
NODE_PATH="$HOME/.local/share/daymark/publish-tools/node_modules" node --test sync/tests/api.test.mjs
```

Test two SideStore installations before formal publication. Confirm restoring
onto an empty device, merging two existing libraries, replay after a dropped
response, concurrent edits, deletion without resurrection, image transfer and
device revocation. Keep independent local backups during acceptance.
