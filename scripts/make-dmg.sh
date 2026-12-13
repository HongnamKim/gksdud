#!/bin/bash
# 릴리스용 DMG를 만들어 서명하고 공증한다: build/gksdud-<버전>.dmg (앱 + 응용 프로그램 폴더 바로가기)
# 공증 자격 증명은 처음 한 번 키체인에 저장해 둔다(앱 암호를 물어본다):
#   xcrun notarytool store-credentials notarytool --apple-id <Apple ID> --team-id <팀 ID>
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' App/Info.plist)
STAGE=build/dmg
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R build/gksdud.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
DMG="build/gksdud-$VERSION.dmg"
hdiutil create -volname "gksdud $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
codesign --force --timestamp --sign "${GKSDUD_SIGN_IDENTITY:-Developer ID Application}" "$DMG"
xcrun notarytool submit "$DMG" --keychain-profile "${GKSDUD_NOTARY_PROFILE:-notarytool}" --wait
xcrun stapler staple "$DMG"
