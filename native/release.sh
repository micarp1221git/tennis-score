#!/bin/bash
# テニス得点板: www同期 → 署名ありアーカイブ → App Store Connect へアップロード
# 打つのはこれ1本:  bash ~/git/tennis-score/native/release.sh
# 版を上げるときは ios/App/App.xcodeproj/project.pbxproj の MARKETING_VERSION と CURRENT_PROJECT_VERSION を先に変える
set -u
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
KEYDIR="$HOME/.appstoreconnect/private_keys"; KEY="$(ls "$KEYDIR"/AuthKey_*.p8 | head -1)"; KID="$(basename "$KEY" .p8 | sed 's/AuthKey_//')"
ISS="$(grep -o 'authenticationKeyIssuerID [0-9a-f-]*' "$HOME/git/kondate-planner/native/README.md" | head -1 | awk '{print $2}')"
[ -f "$KEY" ] && [ -n "$ISS" ] || { echo "NG: 鍵かIssuerIDが見つからない"; exit 1; }
AUTH=(-allowProvisioningUpdates -authenticationKeyPath "$KEY" -authenticationKeyID "$KID" -authenticationKeyIssuerID "$ISS")
R="$(cd "$(dirname "$0")" && pwd)"; P="$R/ios/App"
LOG="$HOME/.mika-bin-logs/テニス得点板_ビルドログ.txt"; : > "$LOG"
( cd "$R" && ./copy-www.sh && npx cap sync ios ) >>"$LOG" 2>&1 || { echo "NG: sync失敗 → $LOG"; exit 1; }
rm -rf "$P/build-release"
echo "アーカイブ中..."
xcodebuild -project "$P/App.xcodeproj" -scheme App -configuration Release -destination "generic/platform=iOS" -archivePath "$P/build-release/App.xcarchive" archive "${AUTH[@]}" >>"$LOG" 2>&1 || { echo "NG: アーカイブ失敗 → $LOG"; exit 1; }
echo "アーカイブOK・アップロード中..."
xcodebuild -exportArchive -archivePath "$P/build-release/App.xcarchive" -exportPath "$P/build-release/upload" -exportOptionsPlist "$P/archive/uploadOptions.plist" "${AUTH[@]}" >>"$LOG" 2>&1 || { echo "NG: アップロード失敗 → $LOG"; exit 1; }
echo "OK: アップロード完了（Appleの処理待ち 10〜30分）"
