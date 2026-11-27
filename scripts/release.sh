#!/usr/bin/env bash
# Builds, signs, checks and publishes a Keyper release on GitHub Releases.
#
#   scripts/release.sh
#
# Run it on the machine that holds the release keystore (app-android/keystore.properties); the key
# never leaves it. The version comes from app-android/app/build.gradle.kts (versionName), the notes
# from the matching "## [x.y.z]" section of CHANGELOG.md. Needs JDK 21, the Android SDK, git and an
# authenticated gh.
set -euo pipefail

# The SHA-256 of the release signing certificate, as published in the README. Android installs an
# update only if it is signed with the same key, so a release signed with any other key is refused.
CERT_SHA256=df7ce6f2dff0c2a87269d7c98a54538775c9390f5584e2cbcbfb5a1c7f4c8aa4

cd "$(dirname "$0")/.."
root=$(pwd)

die() { echo "release: $*" >&2; exit 1; }

[ -z "$(git status --porcelain --untracked-files=normal)" ] ||
  die "the working tree has changes; commit or stash them (the app's footer would say -dirty)"
[ "$(git rev-parse --abbrev-ref HEAD)" = main ] || die "release from main"
git fetch -q origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || die "main is not the same as origin/main; push or pull first"
[ -f app-android/keystore.properties ] || die "app-android/keystore.properties is missing: release builds would be unsigned"
command -v gh >/dev/null || die "gh is not installed"

gradle=app-android/app/build.gradle.kts
version=$(sed -n 's/^ *versionName = "\(.*\)"$/\1/p' "$gradle")
[ -n "$version" ] || die "no versionName in $gradle"
tag="v$version"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null && die "tag $tag already exists; bump versionName and versionCode"

# The CHANGELOG section for this version, without its heading, up to the next version.
notes=$(awk -v v="$version" '
  index($0, "## [" v "]") == 1 { on = 1; next }
  on && /^## \[/ { exit }
  on { print }
' CHANGELOG.md)
[ -n "$(echo "$notes" | tr -d '[:space:]')" ] || die "CHANGELOG.md has no \"## [$version]\" section"

sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
if [ -z "$sdk" ] && [ -f app-android/local.properties ]; then
  sdk=$(sed -n 's/^sdk\.dir=//p' app-android/local.properties)
fi
[ -n "$sdk" ] || sdk="$HOME/Library/Android/sdk"
apksigner=$(ls -d "$sdk"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -1)
[ -x "$apksigner" ] || die "apksigner not found under $sdk/build-tools"

if command -v sha256sum >/dev/null; then sha256() { sha256sum "$1" | cut -d' ' -f1; }
else sha256() { shasum -a 256 "$1" | cut -d' ' -f1; }; fi

echo "Building and testing Keyper $version (this runs SPEC's 1 GiB vectors: several minutes)"
(cd app-android && ./gradlew :core:test :app:testDebugUnitTest :app:lintDebug :app:assembleRelease)

apk=app-android/app/build/outputs/apk/release/app-release.apk
"$apksigner" verify "$apk" || die "the APK's signature does not verify"
cert=$("$apksigner" verify --print-certs "$apk" | sed -n 's/^Signer #1 certificate SHA-256 digest: //p; s/^V2 Signer: certificate SHA-256 digest: //p' | head -1)
[ "$cert" = "$CERT_SHA256" ] || die "signed with certificate $cert, not the published $CERT_SHA256"

out="$root/app-android/app/build/release"
rm -rf "$out" && mkdir -p "$out"
name="keyper-$version.apk"
cp "$apk" "$out/$name"
apk_sha=$(sha256 "$out/$name")
echo "$apk_sha  $name" > "$out/$name.sha256"
commit=$(git rev-parse HEAD)

cat > "$out/notes.md" <<EOF
$notes

## Install

Download \`$name\` on a computer and check it before copying it to the offline phone:

| | SHA-256 |
|---|---|
| \`$name\` | \`$apk_sha\` |
| Signing certificate | \`$CERT_SHA256\` |

Built from commit \`$commit\`; the app's footer shows \`Keyper v1 · ${commit:0:12}\`. See the
README's [Installing](https://github.com/atshelchin/keyper#installing) for the steps.
EOF

echo
cat "$out/notes.md"
echo
read -r -p "Tag $tag at ${commit:0:12} and publish this release? [y/N] " answer
[ "$answer" = y ] || die "nothing published; the APK is in $out"

git tag -a "$tag" -m "Keyper $version"
git push origin "$tag"
gh release create "$tag" "$out/$name" "$out/$name.sha256" --verify-tag --title "Keyper $version" --notes-file "$out/notes.md"
echo "Published $tag. If this is the first release, set releases in website/src/lib/site.ts."
