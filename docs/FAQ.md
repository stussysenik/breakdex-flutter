# Breakdex FAQ — how your data works

Plain-language answers. Tags say what is real today:

- **[shipped]** — in the code and covered by tests
- **[code only]** — written and tested, but not proven against a live service
- **[owner-gated]** — needs console provisioning, credentials, or a device pass

## Where do my videos live?

- **[shipped]** Your device is the source of truth. The app keeps its library in Drift/SQLite on the phone.
- **[shipped]** The cloud is a shadow copy of your notes, not the boss copy. Nothing in sync deletes or rewrites a local row behind your back.
- **[shipped]** With Google Drive connected, a second copy goes to *your* Drive quota under `Breakdex/<fingerprint>.mp4`. The same clip always has the same name, so copies line up across clouds.
- **[code only]** iCloud and S3-compatible storage (R2, B2, MinIO) are also wired as sinks. R2 has no bucket, no key and no live proof, so it is not selectable yet.

## Who holds the video bytes?

- **[shipped]** You do, on your own Drive or iCloud. The operator's cloud holds the label and a pointer, never the video.
- **[shipped]** A record carries `videoPath` and a content fingerprint only. There is no video data in the metadata backend.
- **[shipped]** That is the cost posture: storage grows on the user's existing quota, so operator storage cost stays near zero.

## What does the cloud actually keep?

- **[shipped]** Move names, combo steps, review history, decks, notes, and when you should next practise.
- **[shipped]** A pointer to each video plus a fingerprint used to check the copy has not changed.
- **[shipped]** Deletes travel as tombstones, so a removal is recoverable rather than instant erasure.

## Is my data private?

- **[shipped]** Every backend row is locked to the signed-in user. There is no cross-user sharing.
- **[shipped]** Drive uses file-level access, not full Drive access.
- **[shipped]** The diagnostic log redacts secrets, tokens and email local parts before export.
- **[shipped]** This is **not literal end-to-end encryption**. The backend derives review scheduling from readable text, and the web studio reads the same metadata, so encrypting every field would break those features. The posture is transport encryption plus per-user row isolation, with video bytes never touching the operator's storage.
- **[owner-gated]** Literal field-level E2EE is an architectural change, not a settings toggle. It needs an owner decision because it changes FSRS derivation, web playback and search.

## Do I need an account?

- **[shipped]** No. Guest mode is a real, fully working local-only mode. There is no login wall.
- **[shipped]** Signing in is what switches on sync and identity. Existing local-only users are untouched.
- **[shipped]** The logged-in truth is derived from the Appwrite session; a missing session means local-only, not an error.
- **[owner-gated]** The Appwrite `profiles` table with owner-only row permissions is not provisioned yet (task 8.3). The local profile table and DAO already exist.

## How do copies and deletion work?

- **[shipped]** The engine keeps a minimum of two copies. Any asset below that minimum is pushed to every enabled sink.
- **[shipped]** A delete is a soft hide first: the row disappears from feeds but the bytes stay.
- **[shipped]** Physical cleanup waits a 30-day grace period, and the cleaner refuses to touch an asset whose status says it is not deleted.
- **[code only]** If a copy is deleted outside the app, a HEAD check reports it missing and the next sync cycle re-copies from the device. This has not been proven against a live Drive account yet.

## What if I accidentally delete something in Google Drive?

- Your local library is unaffected — Drive was only a copy.
- Other enabled sinks keep their copies.
- **[code only]** The missing copy is detected by verification and re-uploaded on a later cycle. Do not rely on this until the live Drive pass confirms it.

## Can I change cloud provider later?

- **[shipped]** Yes, and no metadata is rewritten. The record plane never learns which sink holds the bytes.
- **[shipped]** Every S3-compatible sink uses the same object key, so moving is: enable the new sink, wait for copies to land, then disable the old one.
- **[shipped]** The locality badge is derived from the manifest, so it stays truthful through a switch.

## Why can't I see the videos in the Files app?

- **[shipped]** Videos are written under `<Documents>/.breakdex-master/videos/`. The folder name starts with a dot.
- iOS Files hides dot-prefixed folders by default. The app does expose its Documents folder (`UIFileSharingEnabled` and `UISupportsDocumentBrowser` are both on in `ios/Runner/Info.plist`).
- This is the leading hypothesis, **not a confirmed fix**. Renaming the folder is a migration for existing installs, so it is on hold until the exact surface is confirmed.
- Workaround today: open a move and use the share sheet to hand the clip to another app.

## Can this handle 100,000 users?

- **[design]** Video bytes stay on user quota, so storage does not grow on the operator.
- **[design]** What grows is metadata rows and Function executions. Cloud Start is budgeted at $10/mo through 100K MAU in the backend decision record; the Free tier was rejected because it allows only 2 Functions against the repo's 3.
- **[design]** Idempotent pushes (`clientOpId`), per-entity cursors, and server-side LWW keep concurrent writes bounded. There is no CRDT, no E2EE, and no durable-workflow engine by ruling.
- **[not proven]** No load test or 100K soak has been run. This is design reasoning, not a measured result.

## What is actually proven?

- 1,487 automated tests pass, analyzer reports 0 issues.
- The live on-device pass has **not** happened. Do not promise a working cloud copy on a real phone until it does.
- The Appwrite budget cap, profiles table, Google OAuth origins, and Phase M device proof are all owner-gated.
- Phase 6 web re-platform is open; Phase 7 sinks stay blocked until it ships.
