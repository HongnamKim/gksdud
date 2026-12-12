#!/bin/bash
# 릴리스용 DMG를 만든다: build/gksdud-<버전>.dmg (앱 + 응용 프로그램 폴더 바로가기)
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' App/Info.plist)
STAGE=build/dmg
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R build/gksdud.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "gksdud $VERSION" -srcfolder "$STAGE" -ov -format UDZO "build/gksdud-$VERSION.dmg"
