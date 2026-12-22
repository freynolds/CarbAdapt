# apps/ios

SwiftUI app for iOS 26. Not an npm workspace member. The root `workspaces` array does not include this folder.

The app calls the same HTTP API as `apps/web` (`http://127.0.0.1:4050` by default). It does not own fueling rules, a second backend, APNs, Sign in with Apple, or label OCR. Login, connections, and subscription stay at the same mock/preview level as the web app.

iOS pull requests target the `ios` branch, not `main`.

## What goes here

The iOS client: screens, session, and the Swift HTTP client. Visible sentences come from `packages/i18n`. API error sentences come from `packages/contracts`. Run `node apps/ios/scripts/generate-copy.mjs` after those catalogs change so `CarbAdapt/Resources/*.json` stay in sync.

## What must NOT go here

- A second backend or a private copy of the fueling rules.
- Garmin pairing UI that belongs with the device protocol (the pairing screen can live here; the device API lives on the server).
- An npm `package.json` that would pull this folder into the workspace.

## Open, build, and run

Requires a Mac with Xcode that includes an iOS 26 SDK (Xcode 26.6 on this machine; Xcode 27 can also target deployment target 26.0). Start MySQL, migrate, seed, and the API the same way the root README describes:

```bash
cp .env.example .env
npm install
npm run db:migrate
npm run db:seed
npm run dev:api
```

`npm run db:reset` also works on a local database. Then:

1. Open `apps/ios/CarbAdapt.xcodeproj` in Xcode.
2. Choose an iPhone simulator running iOS 26 or newer.
3. Run the CarbAdapt scheme.

From the command line, with the iOS 26 SDK:

```bash
export DEVELOPER_DIR=/Applications/Xcode-26.6.app/Contents/Developer
xcodebuild -project apps/ios/CarbAdapt.xcodeproj -scheme CarbAdapt \
  -destination 'platform=iOS Simulator,name=iPhone 26.5,OS=26.5' \
  -configuration Debug build
```

The simulator reaches the mock API at `http://127.0.0.1:4050`. Sign in with the demo athlete picker, or use Login / Sign up, which call `POST /dev/login-as` the same way the web app does. Signed-out launch shows the welcome screen with no tab bar. The callback screen opens from `carbadapt://auth/callback/garmin` (and the same path for `strava` or `trainingpeaks`).

## Milestone

M5. Native SwiftUI client for the routes listed in `apps/web/README.md`.
