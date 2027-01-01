# Building and releasing

## Set up

You need macOS 14 or later and Apple's command line tools. Xcode is not required.

```bash
xcode-select --install
```

There are no packages to download.

## Everyday commands

| Command | Does |
|---|---|
| `bash run-pyro.sh` | Release build, put into `.build/Pyro.app`, then opened |
| `swift build` | Fast debug build |
| `swift test` | Runs the tests |
| `scripts/snapshots.sh <folder> [pages]` | Draws pages to pictures with made-up data |
| `scripts/package.sh` | Makes the disk image |

Quit Pyro before rebuilding. Use the bundled app and not `swift run` when working on permissions or notifications: those need a real app bundle.

## The app bundle

Swift Package Manager produces a program, not an app. `scripts/bundle.sh` makes the rest:

```
Pyro.app/Contents/
  Info.plist           name, version, permission texts
  MacOS/Pyro           the program
  Resources/Art/       dragon pictures
  Resources/Pyro.icns  icon in every size, made from Resources/AppIcon.png
  Resources/LICENSE.txt
```

It then signs the bundle and checks the signature.

## The disk image

`scripts/package.sh` builds for both processor types, joins them with `lipo` into one **universal** program, bundles it, and creates:

```
.build/dist/Pyro-<version>.dmg
.build/dist/Pyro-<version>.dmg.sha256
```

The image holds Pyro, a shortcut to Applications and, when it is not notarized, a note about the first launch. The `.sha256` file lets someone check their download:

```bash
shasum -a 256 -c Pyro-2.0.0.dmg.sha256
```

## Signing and notarizing

**Released builds are not signed with a Developer ID and not notarized.** That needs an [Apple Developer Program](https://developer.apple.com/programs/) membership, which costs 99 US dollars a year. Until then:

- The app is signed **ad hoc**. This lets it run on Apple silicon and shows whether its files were changed, but says nothing about who made it.
- macOS blocks the first launch until the user allows it. The [user guide](../user-guide.md#macos-will-warn-you-the-first-time) explains how.
- Permissions may need to be given again after an update.

Do not tell users to switch Gatekeeper off or to run commands that remove the quarantine mark.

With a membership, no code has to change. To sign on your own Mac:

1. Create a **Developer ID Application** certificate and install it in your keychain.
2. Store your notary details once. This asks for your details and keeps them in the keychain:

   ```bash
   xcrun notarytool store-credentials pyro
   ```

3. Package with both names set:

   ```bash
   PYRO_SIGN_ID="Developer ID Application: Your Name (TEAMID)" PYRO_NOTARY_PROFILE=pyro scripts/package.sh
   ```

The script turns on the hardened runtime, signs, submits to Apple, waits, and attaches the result to the image. This path has not been run, because the project has no certificate. Test it on a second Mac before relying on it, and check keyboard cleaning, pasting and window moving in particular.

To sign in GitHub Actions, add these repository secrets:

| Secret | Value |
|---|---|
| `DEVELOPER_ID_P12` | The certificate exported as `.p12`, in Base64 |
| `DEVELOPER_ID_P12_PASSWORD` | Its password |
| `DEVELOPER_ID_NAME` | The full name, as in step 3 |
| `NOTARY_API_KEY` | The text of an App Store Connect API key (`.p8`) |
| `NOTARY_KEY_ID` | The key's id |
| `NOTARY_ISSUER_ID` | The issuer id |

Without them the workflow makes an ad hoc build.

## Workflows

| File | Runs on | Does |
|---|---|---|
| `.github/workflows/test.yml` | Pull requests, and pushes to `main` | Builds and tests |
| `.github/workflows/release.yml` | A tag starting with `v` | Tests, packages and publishes a release |

## Making a release

1. Change `CFBundleShortVersionString` in `Info.plist`, for example to `2.1.0`, and raise `CFBundleVersion`.
2. Write `docs/releases/2.1.0.md`. It becomes the release text. The workflow fails without it.
3. Run the tests and try the packaged app. See [Testing](testing-and-troubleshooting.md).
4. Merge to `main`.
5. Tag and push:

   ```bash
   git tag v2.1.0 && git push origin v2.1.0
   ```

The workflow stops if the tag and `Info.plist` disagree. Once the release is public, the website finds it by itself: `site/api/release.mjs` looks up the latest release and the page fills in the version and size. Downloads go through `/install/`, which `site/vercel.json` passes on to GitHub, so the page itself never links there. Nothing on the site needs editing.

To withdraw a release, delete it on GitHub. The site then shows the one before.

## The website

`site/` is plain HTML, CSS and JavaScript with no build step. To see it locally:

```bash
python3 -m http.server 4178 --directory site
```

It is hosted on Vercel, with `site` as the project's root folder.
