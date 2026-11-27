# Changelog

All notable changes to Keyper are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and app versions follow
[Semantic Versioning](https://semver.org/). The derivation protocol is versioned separately in
[SPEC.md](SPEC.md): v1 is frozen, and no app release will ever change a v1 phrase.

## [1.0.0] - Unreleased

First release, with protocol v1.

### Protocol v1 (frozen)

- Email and a remembered sentence → standard BIP39 phrase of 12 or 24 words.
- Sentence: 80 ASCII characters (letters, digits, `!@#$%^&*().,?-_+=/`) and spaces; runs of
  spaces count as one, spaces at either end are dropped; at least 12 characters.
- Email: must be a valid address (SPEC.md §2); NFKC, spaces at either end dropped and A–Z
  lowercased, every other character kept, as the salt.
- HMAC-SHA256 with the deployment's 32-byte domain constant, then Argon2id with 1 GiB, 128
  passes and 4 lanes; independent HMAC-derived entropy for 12 and 24 words.
- Seven test vectors and 55 email cases (`test-vectors/email.tsv`), reproduced by the Kotlin core
  and by the independent Python reference.

### Android app

- Keyper's own keyboard for both fields, with no connection to the system keyboard: fixed
  layout, monospace keys, iPhone-style touch (nearest key, magnified preview, type on lift,
  slide to correct, two-finger rollover), and Android's own cursor, handle and magnifier.
- Offline gate: airplane mode on, Wi-Fi and Bluetooth off; going online wipes everything.
- Strength estimate with crack time and electricity cost for 1000 GPUs; a warning below
  US$100 million.
- Progress and cancel for the minute-long derivation, off-heap working memory.
- Copy, cleared from the clipboard after 60 seconds or when the phone goes online; QR code;
  recovery drill.
- No screenshots, nothing stored, no permissions; English and Chinese.

### Distribution

- Free. A signed APK on GitHub Releases, with its SHA-256 and the signing certificate's in the
  notes; no app store. Updates install from a file, so the offline phone never goes online.

### Dropped: iOS

- No iOS version. Keyper belongs on a phone that stays offline, and an iPhone cannot install an
  update without going online: apps come from the App Store, and even one installed from a Mac
  must be verified by Apple over the network before it opens. Android installs an APK from USB or
  a memory card with no network. The iOS port was never released; its code is in the git history.
