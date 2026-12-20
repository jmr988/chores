#!/usr/bin/env bash
# Builds ChoreBoard.apk (a WebView wrapper around https://jmr988.github.io/chores/).
# Needs: Ubuntu/Debian packages android-sdk-platform-23 aapt apksigner dalvik-exchange zipalign, plus a JDK.
# Signing: set KEYSTORE (path to the .jks) and KS_PASS. Updates MUST use the same keystore or Android refuses to upgrade.
set -euo pipefail
cd "$(dirname "$0")"
JAR=${ANDROID_JAR:-/usr/lib/android-sdk/platforms/android-23/android.jar}
: "${KEYSTORE:?set KEYSTORE to the signing .jks}"; : "${KS_PASS:?set KS_PASS}"
rm -rf gen obj bin; mkdir -p gen obj bin
aapt package -f -m -J gen -M AndroidManifest.xml -S res -I "$JAR"
javac -source 8 -target 8 -bootclasspath "$JAR" -d obj src/com/jmr988/chores/*.java gen/com/jmr988/chores/R.java
dalvik-exchange --dex --min-sdk-version=19 --output=bin/classes.dex obj
aapt package -f -M AndroidManifest.xml -S res -I "$JAR" -F bin/unsigned.apk bin
zipalign -f 4 bin/unsigned.apk bin/aligned.apk
apksigner sign --ks "$KEYSTORE" --ks-pass "pass:$KS_PASS" --out ../ChoreBoard.apk bin/aligned.apk
apksigner verify ../ChoreBoard.apk && echo "Built ../ChoreBoard.apk"
