## 2026-12-12 - CrazyGames: saves in their Data module, their mute obeyed, the SDK started

- On the CrazyGames build the records are saved to CrazyGames' Data module
  (kept with the player's account) as well as the browser, and read from it
  first. If the SDK comes up after the title, its records are taken unless
  this session has already saved.
- CrazyGames' mute setting mutes the game over its own volume, and follows
  it when changed. An ad mutes the game only once it starts.
- The SDK's init waited for nothing: called from the page head, before the
  body existed, it threw and the SDK never started, so no gameplay event
  reached CrazyGames. It now waits for the page.
- No change on itch, the Store or desktop.
- `tests/test_portal_sdk.gd`: the Data module round trip and limit, which
  save wins, late records, and every way the game is muted.
