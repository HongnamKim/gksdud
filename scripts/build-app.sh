#!/bin/bash
# 앱 번들을 만들고 Developer ID 인증서로 서명한다(공증에 필요한 hardened runtime과 타임스탬프 포함).
# --install이면 ~/Applications에 설치한다(켜져 있던 gksdud는 끈다).
# 같은 인증서로 서명해야 다시 빌드해도 권한(입력 모니터링, 손쉬운 사용)이 유지된다. 다른 인증서는 GKSDUD_SIGN_IDENTITY로 고른다.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product gksdud
BIN="$(swift build -c release --product gksdud --show-bin-path)/gksdud"
APP=build/gksdud.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp App/Info.plist "$APP/Contents/Info.plist"
cp "$BIN" "$APP/Contents/MacOS/gksdud"
codesign --force --options runtime --timestamp --sign "${GKSDUD_SIGN_IDENTITY:-Developer ID Application}" "$APP"

if [[ "${1:-}" == "--install" ]]; then
    pkill -x gksdud || true
    mkdir -p ~/Applications
    rm -rf ~/Applications/gksdud.app
    cp -R "$APP" ~/Applications/gksdud.app
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f ~/Applications/gksdud.app
fi
