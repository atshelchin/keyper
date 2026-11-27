# Keyper

**A recovery phrase you keep in your head.** On an offline Android phone, Keyper turns your email and
a sentence only you know into a standard BIP39 recovery phrase. The same inputs always
give the same phrase, so you do not need to write it down. Keyper stores nothing you type.

Keyper is free. Download the signed APK from [GitHub Releases](https://github.com/atshelchin/keyper/releases) (see
[installing](#installing)), or build the same app from this repository. It is not in any app store.

[getkeyper.app](https://getkeyper.app) · English · [简体中文](README-zh.md)

<p align="center">
  <img src="docs/images/en-input.png" width="260" alt="Typing the sentence on Keyper's own keyboard">
  <img src="docs/images/en-result.png" width="260" alt="A 12-word recovery phrase">
  <img src="docs/images/en-offline.png" width="260" alt="The offline gate">
</p>

- **Standard output.** BIP39 phrases of 12 or 24 words, usable with any wallet.
- **Expensive to guess.** Every guess costs an Argon2id run over 1 GiB of memory, 128 passes:
  about a minute on a Snapdragon 870. Above about 48.4 bits of entropy in the sentence,
  the attacker's electricity bill alone passes US$100 million.
- **Its own keyboard.** Both fields are typed only on Keyper's keyboard. The system keyboard
  never connects, so it cannot learn, sync or upload what you type.
- **Offline gate.** You can only type and generate with airplane mode on and Wi-Fi and
  Bluetooth off. Going back online wipes the sentence and the phrase at once.
- **No permissions.** The app asks for no permission, never uses the network, and bundles no
  library beyond Android's own and the Kotlin standard library. The APK is about 95 KB.
- **Recovery drill.** Re-type both inputs from memory and check on the spot that they give the
  same phrase.
- **Open protocol.** [SPEC.md](SPEC.md) defines the derivation exactly (v1 is frozen), and an
  independent [Python implementation](reference/keyper.py) reproduces it.

Android 8.1 (API 27) or later, with 4 GB of RAM or more. English and Chinese.

### Why there is no iPhone version

Keyper belongs on a phone that stays offline, and that phone still needs updates. Android can
install a new version from an APK file with no network at all: copy it over USB or a memory card
and install it. An iPhone cannot: apps and updates come from the App Store, and even an app
installed from a Mac must be verified by Apple over the network before it opens. Updating Keyper
on an iPhone would mean taking the offline phone online, so Keyper does not support iOS. The iOS
port was never released; its code remains in this repository's git history.

## Installing

Keyper is published only as a signed APK on [GitHub Releases](https://github.com/atshelchin/keyper/releases).

1. On a computer, download `keyper-<version>.apk` from the latest release and check its SHA-256
   against the one in the release notes: `shasum -a 256 keyper-<version>.apk` (on Windows,
   `certutil -hashfile keyper-<version>.apk SHA256`).
2. To check who signed it, `apksigner verify --print-certs keyper-<version>.apk` (in the Android
   SDK's build-tools) must show this certificate SHA-256:
   `df7ce6f2dff0c2a87269d7c98a54538775c9390f5584e2cbcbfb5a1c7f4c8aa4`.
3. Copy the APK to the offline phone over USB or on a memory card, open it in the Files app and
   install it. Android asks once whether that app may install apps.
4. To update, do the same with the new APK; the phone never has to go online. Android installs an
   update only if it is signed with the same certificate, so a look-alike APK cannot replace
   Keyper.

## How it works

```
email ──── must be a valid address; lowercase A–Z ───────────────┐ salt
sentence ─ collapse extra spaces ─ HMAC-SHA256(domain) ─ Argon2id(1 GiB × 128) ─── K ─┬─ HMAC ─ 12 words
                                                                                      └─ HMAC ─ 24 words
```

- **The sentence uses 80 characters**: `A`–`Z`, `a`–`z`, `0`–`9` and 18 symbols
  `! @ # $ % ^ & * ( ) . , ? - _ + = /`. **Case, symbols and the spaces between words count**;
  extra spaces (runs of spaces, spaces at either end) do not. There are no quotes, `|`, `\`,
  `:` or `;`, which are easy to mistype or misread. Write other languages in Latin
  letters, for example Chinese in pinyin: `Wo de di yi zhi mao jiao MiMi!`
- **The email must be a valid address, and every character counts except case**:
  `Alice@Example.com` and `alice@example.com` are the same; `a.b@gmail.com` and `ab@gmail.com`
  are not. Phone numbers are not accepted. The exact rule is in [SPEC.md §2](SPEC.md#2-algorithm).
- **12 and 24 words are independent.** Knowing one tells nothing about the other.
- **The domain constant** is 32 random bytes in
  [`Domain.kt`](app-android/app/src/main/kotlin/app/getkeyper/Domain.kt). It makes the same
  sentence give different phrases in different deployments. It ships inside the app, so it
  is public.

The email-as-salt construction is the standard one (WarpWallet uses it too): the same sentence
gives unrelated phrases for different people, and an attacker has to attack one person at a
time. One email can go with several sentences, each giving its own phrase.

### The keyboard

```
letters                         digits and symbols
q w e r t y u i o p            1 2 3 4 5 6 7 8 9 0
 a s d f g h j k l             ! @ # $ % ^ & * ( )
⇧ z x c v b n m ⌫              . , ? - _ + = /  ⌫
123 [   space   ] Done          ABC [   space   ] Done
```

- Identical on every phone: fixed QWERTY, fixed sizes that ignore the system font scale, and a
  monospace face that tells `0`/`O` and `1`/`l`/`I` apart. The email gets `@` and `.` on the
  bottom row and a Next key.
- Touch works as on the iPhone. Every point belongs to its nearest key, so taps between keys
  still type. The key under your finger pops up magnified and types when you lift, so you can
  slide to the right key first. A second finger landing types the first one's key at once, so
  fast two-thumb typing keeps its order. ⇧, ⌫ and 123 act on touch-down.
- ⇧ once for one capital, twice for caps lock; hold ⌫ to keep deleting; Back closes the
  keyboard. Edge swipes over the keyboard are not taken as Back.
- The cursor is the system's own: tap to place it, drag it (or its handle) to move it, with the
  magnifier.
- The fields give the system keyboard no connection at all. Paste, the long-press menu,
  drag-and-drop, hardware keys and injected key events are all blocked.

## Security model

The code and the domain constant are public: assume every attacker has them.

| An attacker has… | What still protects the phrase |
|---|---|
| your email | how hard your sentence is to guess: every guess costs 1 GiB × 128 passes |
| your sentence | only your email, which is usually not a secret |
| your email and your sentence | nothing: together they are the phrase |

1. **Length does not make a sentence hard to guess.** Famous lines, lyrics, proverbs and templates like
   "my cat is called X" are an attacker's first guesses and fall for a few dollars of
   electricity. Use details only you know: names, years, places, numbers, a symbol or two.

   | Entropy of the sentence | 1000 top GPUs | Electricity alone |
   |---:|---:|---:|
   | 30 bits | 7.5 hours | US$300 |
   | 40 bits | 320 days | US$305,000 |
   | 50 bits | 890 years | US$313 million |
   | 60 bits | 910,000 years | US$320 billion |

   The app estimates this while you type, using assumptions that favour the attacker
   ([SPEC.md §4](SPEC.md#4-security-model)). Below US$100 million it warns you before
   generating, but it cannot recognise famous lines, so don't use one.
2. **Do the recovery drill before you use the phrase.** After generating, tap "First time? Do a
   recovery drill" and re-type both inputs from memory.
3. **If the domain constant is lost or changed, no phrase can ever be regenerated.** See
   [Building and maintaining](#building-and-maintaining).

Other protections: leaving the app wipes the sentence and the phrase, and autofill is excluded.
The QR code is the main way out; copying asks once per session whether to use it instead.
Screenshots and screen recording are blocked (the QR code screen too), the app is blank in
Recents, and on Android 14+ the sentence, the phrase and the keyboard are hidden from
accessibility services. The copied phrase is marked sensitive.

The **offline gate** checks every half second while the app is in front, without any
permission. It reads airplane mode, the Wi-Fi setting and the live Bluetooth adapter state, and
each unmet condition is a link to the matching settings screen. On **Xiaomi phones (HyperOS)**
the Control Center Bluetooth button only stops new connections and leaves the radio on: turn
Bluetooth off in Settings → Bluetooth.

### The clipboard

A copied phrase is meant to leave the clipboard after 60 seconds. Keyper never clears anything
but its own copy: a newer clip from another app always survives.

| | Android 10+ |
|---|---|
| Keyper open | cleared at 60 s by Keyper |
| Keyper in the background | cleared when you next open Keyper |
| Keyper closed, killed or force-stopped | cleared when you next open Keyper |

On Android 10 and later an app in the background cannot see the clipboard, so Keyper cannot tell
its copy from a newer one and does not touch it until it is in front again; if you never reopen Keyper, Android 13+ clears the clipboard after about an hour.
Android 8 and 9 still allow the check, so Keyper clears on time there. Test:
`app-android/backgroundtest`.

### What is wiped

Going online and leaving the app end everything derived from the sentence and keep only the email;
Clear all removes the email too. What that means in memory:

| Value | When | How |
|---|---|---|
| Key K, the drill fingerprint | going online, leaving, Clear all, a new derivation | overwritten through `Wipe` |
| P = HMAC(domain, sentence), the phrase's entropy, Argon2's scratch blocks | at the end of every derivation, also when cancelled | overwritten through `Wipe` |
| Argon2's 1 GiB working memory | the same | overwritten through `Wipe`, then unmapped |
| The sentence and the words as text | going online, leaving, Clear all | dropped, not overwritten |

- `Wipe` writes the zeros and reads them back into a volatile field so the stores are observable,
  but neither the JVM nor ART formally guarantees they survive every optimisation, and ART's
  moving garbage collector may already have copied a heap array where no code can reach it. The
  working memory is off-heap, so the collector never moves it, yet that alone does not make its
  erasure certain. Wiping is best-effort.
- Kotlin strings cannot be overwritten in place. The system reclaims them later.

The drill keeps no fast hash of the sentence: its fingerprint is HMAC-SHA256 keyed with K, over a
label and the length-prefixed normalised email and sentence, so it is useless without K, and lives
and dies with K. Tests: `Argon2idTest` (working memory zeroed on completion and on cancellation),
`KeyperTest` (the fingerprint's vectors, keying and encoding).

The pre-freeze audit of the protocol and the Android app, with the attack scenarios, is in
[docs/security-audit.md](docs/security-audit.md).
The release review dated 2026-11-02, including fixes and outstanding risks, is in
[docs/release-security-audit-2026-11-02.md](docs/release-security-audit-2026-11-02.md) (Chinese;
it also covers the iOS port, since dropped).
To report a vulnerability, see [SECURITY.md](SECURITY.md).

## Using Keyper

1. Turn on airplane mode, and turn off Wi-Fi and Bluetooth.
2. Type your email on Keyper's keyboard, tap Next, then type your sentence. Tap Show to check it.
3. Choose 12 or 24 words and tap Generate. It takes about a minute.
4. The first time you use a sentence, do the recovery drill.
5. Show the **QR code** to the wallet, or **Copy** the phrase into a wallet app on the same phone
   (see [the clipboard](#the-clipboard)).
6. The footer shows `Keyper v1 · <Git revision>`. A `-dirty` suffix means the build includes
   uncommitted changes. This identifies the source revision; it does not authenticate a build.
   Install only from this repository's GitHub Releases, after the checks in
   [installing](#installing), or build from source, and check your phrase once with the
   [recovery script](#recovering-without-the-app) before you use it.

## Building and maintaining

You need JDK 21 and the Android SDK (compileSdk 36).

```sh
cd app-android
./gradlew :core:test :app:testDebugUnitTest :app:lintDebug :app:assembleRelease
# app/build/outputs/apk/release/app-release.apk
```

Release signing reads `app-android/keystore.properties` (`storeFile`, `storePassword`,
`keyAlias`, `keyPassword`; git-ignored). Without it, release builds are left unsigned.

To publish a release, bump `versionCode` and `versionName` in `app-android/app/build.gradle.kts`,
add the version's section to [CHANGELOG.md](CHANGELOG.md), push, and run `scripts/release.sh` on
the machine that holds the keystore. It runs the tests, builds and signs the APK, refuses one
signed with any other certificate than the published one, then tags the commit and creates the
GitHub Release with the APK, its SHA-256 and the changelog section.

### Rules for maintainers

The core tests run the SPEC vectors with the full 1 GiB Argon2id and take a few minutes.

- **The protocol is frozen.** `KeyperTest.protocolV1IsFrozen` pins every protocol constant, and
  the SPEC vectors pin the outputs. A change that alters any v1 phrase
  fails the build. The core reads the fixtures in [`test-vectors/`](test-vectors).
- **Never change the domain constant**, in
  [`Domain.kt`](app-android/app/src/main/kotlin/app/getkeyper/Domain.kt) (domain ID
  `A248-7EAB`). Tests pin the ID. Keep offline copies of this repository and of every released
  app: they all contain the constant.
- **Deploying your own Keyper?** Replace the constant in `Domain.kt` with `openssl rand -hex 32`
  before anyone uses your build, and update the domain-ID tests. Phrases from different
  deployments are unrelated.
- Before distributing, sign with your own key and publish the SHA-256 of its certificate.
- A build that carries SPEC's test domain constant shows a red "Test build" banner.
- **The signing key is for good.** Android accepts an update only with the same key: if the
  keystore is lost, every user has to uninstall and reinstall; if it leaks, anyone can sign a
  Keyper "update". Keep it and a backup offline. The GitHub account that publishes releases is
  part of the trust chain too: protect it with two-factor authentication.

### Recovering without the app

You need a computer with Python 3.9 or later and a copy of this repository: the script reads the
domain constant from it, so keep a copy offline. It takes about 25 seconds on a laptop.

```sh
python3 -m venv keyper-env
keyper-env/bin/pip install --require-hashes -r reference/requirements-recovery.txt
# Disconnect the computer from the network, then:
keyper-env/bin/python reference/keyper.py --domain-file app-android/app/src/main/kotlin/app/getkeyper/Domain.kt --words 12
```

On Windows, use `keyper-env\Scripts\` instead of `keyper-env/bin/`. Before asking for anything, the
script prints `domain id A248-7EAB (official Keyper)`; if it shows anything else, stop. It asks for
the sentence twice and never shows it. `--self-test` checks the script against SPEC's vectors.

## Verification

| What | How | Result |
|---|---|---|
| Argon2id, BLAKE2b | RFC 9106 and RFC 7693 vectors; 48 random parameter sets against argon2-cffi (the RFC reference C code) | all equal |
| BIP39 | SHA-256 of the wordlist; Trezor's 24 official vectors | all equal |
| QR codes | module-by-module against segno for 40 versions × 8 masks; zxing-cpp decodes 42 real phrases and app screenshots | all equal, all decoded |
| Protocol | Kotlin against the Python reference (argon2-cffi + Trezor's mnemonic) on SPEC's 7 vectors; the app (emulator) against the Python reference with the real domain constant | equal |
| Email rule | 55 edge cases (`test-vectors/email.tsv`) in Kotlin and the Python reference | all equal |
| Freeze guards | protocol constants and the domain ID are pinned by tests | pass |
| The tests themselves | deliberately broken Argon2, QR masking and thread shutdown on cancel | each caught |
| Language switch | English and Chinese, after typing both inputs and generating | no restart; everything kept |
| Recovery drill | one wrong character, then the right input | mismatch reported; on a match the phrase is shown again |
| Large text | 24 words at 1.6× the system font size | every word shown in full |
| Keyboard | every character class typed on the app's keyboard in the emulator; taps in the gaps and along the edges; sliding; two-finger rollover with real multi-pointer events | as designed |
| Input isolation | system keyboard state while the fields have focus; text and key events injected over adb | the system keyboard never appears; injection blocked |
| Cancel and abort | Cancel, Home and turning Wi-Fi on during a derivation | CPU from 300%+ to 0 within 2 s, no crash |
| Offline gate | every switch, on emulators (API 36, 30) and a Redmi K40 (HyperOS) | input and generation only offline; Bluetooth "half-on" detected |
| Memory | 8 derivations in a row on an emulator with a 192 MB Java heap limit | memory released each time |
| Screenshots, permissions | `screencap` on the device; the merged manifest | black; 0 permissions |

Argon2id, 1 GiB × 128 passes, 4 lanes: Redmi K40 (Snapdragon 870) release build 64.6 s, with no
throttling over a minute of full load; desktop JVM (M2 Pro) about 22 s; argon2-cffi (reference C code, M2 Pro) about 25 s. Reproduce with
`./gradlew :core:test` and `./gradlew :core:bench`; on a phone, with a debug build:
`adb shell 'CLASSPATH=$(pm path app.getkeyper.private | cut -d: -f2) app_process / app.getkeyper.DeviceBenchKt'`.
`reference/make_fixtures.py` generates the test fixtures from the independent implementations
above.

## Known limitations

- The domain constant can be extracted from the app; it is not a secret.
- The strength estimate is a heuristic. It does not recognise famous lines or public facts.
- Spelling must stay consistent over the years (capitals, symbols, pinyin such as `zh`/`z` or
  `ü` as `v`/`u`). The drill catches mistakes today; it cannot catch memory drifting later.
- Clearing the clipboard is best-effort on Android: see [the clipboard](#the-clipboard). Keyboard
  apps and vendor clipboard histories may keep their own copy, which no app can erase: prefer the
  QR code.
- The offline gate prevents mistakes; it is not isolation. On Android it checks airplane mode,
  Wi-Fi and Bluetooth, not USB tethering, Ethernet adapters or NFC.
- Hiding content from accessibility services needs Android 14+. On older systems the offline
  phone itself must be clean.
- Wiping memory is best-effort and cannot reach strings: see
  [what is wiped](#what-is-wiped). Memory forensics is outside the threat model.
- 4 GB of RAM or more is needed. Not tested on 32-bit or low-end phones; phones slower than a
  K40 may take several minutes.
- targetSdk 36; behaviour changes in Android 17 (API 37) have not been evaluated yet.

## Repository layout

```
SPEC.md                     the protocol: v1, frozen; design decisions; test vectors
SECURITY.md                 how to report a vulnerability
docs/security-audit.md      pre-freeze security audit, attack scenarios, residual risks
reference/keyper.py         independent Python implementation (cross-checks, recovery without the app)
reference/requirements-recovery.txt  what recovery installs, pinned with hashes
reference/make_fixtures.py  regenerates the test fixtures from independent implementations
test-vectors/               fixtures the core is tested against
app-android/core/           pure Kotlin/JVM: protocol, Argon2id, BLAKE2b, BIP39, QR codes, strength estimate
app-android/app/            Android UI: keyboard, offline gate, recovery drill; platform views only
website/                    getkeyper.app: SvelteKit, prerendered, on Cloudflare
scripts/release.sh          builds, signs, checks and publishes a GitHub Release
```

## Contributing

Bug reports, translations and UI improvements are welcome. The protocol is frozen: no change
may alter a v1 phrase. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Copyright © 2026 [Shelchin](https://github.com/atshelchin). Keyper is open source under the [MIT License](LICENSE).
