#!/bin/bash
# Builds the Mac installer people download: dist/Instalar Olympus (Mac).zip, holding
# "Instalar Olympus.app" signed with a Developer ID, notarized by Apple and stapled, so it opens
# with a double click. A .command cannot be notarized or stapled, so the app is an AppleScript
# applet (osacompile) that runs the same .command, with template/, from inside the app.
#
# Needs macOS with Xcode's command line tools, and two names whose secrets stay in the keychain:
#   OLYMPUS_SIGN_IDENTITY   the certificate, "Developer ID Application: <Team> (<TEAMID>)"
#   OLYMPUS_NOTARY_PROFILE  the notarytool profile, saved once with `xcrun notarytool store-credentials`
# It builds only what is committed, and refuses to run without either.
set -euo pipefail
cd "$(dirname "$0")/.."

die() { echo "build-mac: $1" >&2; exit 1; }

[ "$(uname -s)" = Darwin ] || die "runs on macOS only."
identity=${OLYMPUS_SIGN_IDENTITY:-}
notary=${OLYMPUS_NOTARY_PROFILE:-}
[ -n "$identity" ] && [ -n "$notary" ] || die "set OLYMPUS_SIGN_IDENTITY and OLYMPUS_NOTARY_PROFILE (README, \"Build and sign the installers\")."
case "$identity" in "Developer ID Application: "*) ;; *) die "OLYMPUS_SIGN_IDENTITY must be a \"Developer ID Application: ...\" certificate." ;; esac
case "$(security find-identity -v -p codesigning)" in *"\"$identity\""*) ;; *) die "no valid \"$identity\" in the keychain." ;; esac
xcrun notarytool history --keychain-profile "$notary" >/dev/null 2>&1 || die "the notarytool profile \"$notary\" is missing or its credentials fail."
[ -z "$(git status --porcelain)" ] || die "commit or stash first: the signed app is built from what is committed."

out=dist
app="$out/Instalar Olympus.app"
rm -rf "$out" && mkdir -p "$out"

# The applet runs the .command with --gui, as it has no terminal; the .command shows its own errors.
osacompile -o "$app" \
  -e 'try' \
  -e 'do shell script (quoted form of (POSIX path of (path to resource "instalar-olympus.command"))) & " --gui"' \
  -e 'end try'
# Only what is committed: git archive leaves out ignored files (settings.local.json, *.env).
git archive HEAD "Instalar Olympus (Mac).command" template | tar -x -C "$app/Contents/Resources"
mv "$app/Contents/Resources/Instalar Olympus (Mac).command" "$app/Contents/Resources/instalar-olympus.command"
plutil -replace CFBundleIdentifier -string xyz.olympus-ai.setup "$app/Contents/Info.plist"
plutil -replace CFBundleName -string "Instalar Olympus" "$app/Contents/Info.plist"
xattr -cr "$app"

codesign --force --options runtime --timestamp --sign "$identity" "$app"
codesign --verify --strict --deep --verbose=2 "$app"

ditto -c -k --keepParent "$app" "$out/notarize.zip"
status=$(xcrun notarytool submit "$out/notarize.zip" --keychain-profile "$notary" --wait --output-format json | jq -r .status)
rm -f "$out/notarize.zip"
[ "$status" = Accepted ] || die "notarization ended $status: see \`xcrun notarytool log <id> --keychain-profile $notary\`."
xcrun stapler staple "$app"
spctl --assess --type execute --verbose=2 "$app"

ditto -c -k --keepParent "$app" "$out/Instalar Olympus (Mac).zip"
echo "build-mac: $out/Instalar Olympus (Mac).zip"
