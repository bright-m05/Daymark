# Temporary native preview

This is an app-only interactive XCTest session on a GitHub-hosted macOS runner, intended for one developer testing Daymark. It is not a hosted desktop. Each session ends after 30 minutes of app interaction, and the job has an overall 60-minute limit.

1. Generate a random token of at least 32 characters and store it as repository secret `DAYMARK_PREVIEW_TOKEN`. Keep a local copy outside this repository with file mode 0600.
2. Run `Interactive Daymark Simulator` on the development branch. The endpoint artifact becomes available after build and simulator startup, while the session is still running.
3. Download `Daymark-Interactive-Endpoint`. Create a private local JSON file with `endpoint` and `token` keys. Never commit this file.
4. Run `python3 tools/remote-preview/local.py --config /absolute/path/to/private.json` on Ubuntu.
5. Open `http://127.0.0.1:8789`. Click the simulator image, or drag and release to execute a native gesture. Focus an app text field before using the text controls.
6. Use **结束会话** to finish early, or cancel the Actions run. The tunnel closes at the end of the test. Stop the local relay when finished.

The browser receives screenshots, not a live video stream. A drag executes after release, so this interface can test screen flows and controls but cannot assess native frame rate or finger tracking. Simulator data is ephemeral and is not imported from the user's phone. Do not enter real passwords or personal data during public repository CI testing.

The remote bridge requires a bearer token for every request and accepts only a fixed app-input command list. The token stays in the Ubuntu relay, never in browser URLs or the endpoint artifact. The relay binds to loopback and validates Host and POST Origin. No runner shell, arbitrary file access, or desktop control is provided.
