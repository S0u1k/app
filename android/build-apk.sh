#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ANDROID_DIR="$ROOT_DIR/android"
SDK_DIR="${ANDROID_SDK_ROOT:-/opt/android-sdk}"
BUILD_TOOLS="$SDK_DIR/build-tools/35.0.0"
ANDROID_JAR="$SDK_DIR/platforms/android-35/android.jar"
OUT_DIR="$ANDROID_DIR/build"
APK_NAME="FuelFlow-Glass.apk"

echo "1/7 Building production web bundle..."
(cd "$ROOT_DIR" && npm run build)

echo "2/7 Staging web assets and launcher icons..."
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR/compiled" "$OUT_DIR/gen" "$OUT_DIR/classes" "$OUT_DIR/dex" "$OUT_DIR/assets/www"
cp -r "$ROOT_DIR/dist/." "$OUT_DIR/assets/www/"
rm -rf "$OUT_DIR/assets/www/downloads"
mkdir -p "$ANDROID_DIR/res/mipmap-xxhdpi" "$ANDROID_DIR/res/mipmap-xxxhdpi"
cp "$ROOT_DIR/public/icon-192.png" "$ANDROID_DIR/res/mipmap-xxhdpi/ic_launcher.png"
cp "$ROOT_DIR/public/icon-512.png" "$ANDROID_DIR/res/mipmap-xxxhdpi/ic_launcher.png"

echo "3/7 Compiling Android resources with aapt2..."
"$BUILD_TOOLS/aapt2" compile --dir "$ANDROID_DIR/res" -o "$OUT_DIR/compiled.zip"
"$BUILD_TOOLS/aapt2" link \
  -I "$ANDROID_JAR" \
  --manifest "$ANDROID_DIR/AndroidManifest.xml" \
  -A "$OUT_DIR/assets" \
  --java "$OUT_DIR/gen" \
  --auto-add-overlay \
  -o "$OUT_DIR/unaligned.apk" \
  "$OUT_DIR/compiled.zip"

echo "4/7 Compiling Java sources..."
javac -source 1.8 -target 1.8 -bootclasspath "$ANDROID_JAR:$BUILD_TOOLS/core-lambda-stubs.jar" \
  -classpath "$ANDROID_JAR" \
  -d "$OUT_DIR/classes" \
  "$ANDROID_DIR/src/com/fuelflow/glass/MainActivity.java" \
  "$OUT_DIR/gen/com/fuelflow/glass/R.java"

echo "5/7 Converting bytecode to DEX with d8..."
"$BUILD_TOOLS/d8" --lib "$ANDROID_JAR" --min-api 24 --output "$OUT_DIR/dex" \
  $(find "$OUT_DIR/classes" -name '*.class')

echo "6/7 Packaging and aligning APK..."
(cd "$OUT_DIR/dex" && zip -q -u "$OUT_DIR/unaligned.apk" classes.dex)
"$BUILD_TOOLS/zipalign" -f -p 4 "$OUT_DIR/unaligned.apk" "$OUT_DIR/aligned.apk"

echo "7/7 Signing APK with debug keystore..."
KEYSTORE="$ANDROID_DIR/debug.keystore"
if [ ! -f "$KEYSTORE" ]; then
  keytool -genkeypair -v \
    -keystore "$KEYSTORE" \
    -storepass android \
    -keypass android \
    -alias androiddebugkey \
    -keyalg RSA \
    -keysize 2048 \
    -validity 10000 \
    -dname "CN=FuelFlow Glass,O=S0u1k,C=IN" >/dev/null 2>&1
fi
"$BUILD_TOOLS/apksigner" sign \
  --ks "$KEYSTORE" \
  --ks-pass pass:android \
  --key-pass pass:android \
  --ks-key-alias androiddebugkey \
  --out "$OUT_DIR/$APK_NAME" \
  "$OUT_DIR/aligned.apk"

"$BUILD_TOOLS/apksigner" verify --print-certs "$OUT_DIR/$APK_NAME" | head -n 5
ls -lh "$OUT_DIR/$APK_NAME"
echo "Done! Signed Android APK ready at: $OUT_DIR/$APK_NAME"
