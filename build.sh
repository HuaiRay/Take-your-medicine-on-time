#!/usr/bin/env bash
# 药准时 · 无 Gradle 手动打包脚本（云端/本地 Linux 均可）
# 依赖：JDK 8+（javac/keytool）、Android build-tools 34、platform android-34
set -euo pipefail

# 若存在便携版 JDK 则优先使用
[ -d "$HOME/jdk17/bin" ] && export PATH="$HOME/jdk17/bin:$PATH"

SRC="$(cd "$(dirname "$0")" && pwd)"
SDK="${ANDROID_SDK:-$HOME/android-sdk}"
BT="$SDK/build-tools/34"
JAR="$SDK/platforms/android-34/android.jar"
OUT="$SRC/build"
APK_NAME="药准时_v1.0.apk"

[ -x "$BT/aapt2" ] || { echo "缺少 build-tools: $BT"; exit 1; }
[ -f "$JAR" ] || { echo "缺少 android.jar: $JAR"; exit 1; }

rm -rf "$OUT"
mkdir -p "$OUT/gen" "$OUT/classes"

echo "== 1/6 编译资源 =="
"$BT/aapt2" compile --dir "$SRC/res" -o "$OUT/res.zip"
"$BT/aapt2" link -o "$OUT/base.apk" -I "$JAR" \
  --manifest "$SRC/AndroidManifest.xml" --java "$OUT/gen" \
  --auto-add-overlay "$OUT/res.zip"

echo "== 2/6 编译 Java =="
find "$SRC/src" -name '*.java' > "$OUT/sources.txt"
find "$OUT/gen" -name '*.java' >> "$OUT/sources.txt"
# android.jar 走 classpath：lambda 所需的 LambdaMetafactory 由 JDK 提供（运行时由 ART 提供）
if ! javac -encoding UTF-8 -source 1.8 -target 1.8 \
  -cp "$JAR" -d "$OUT/classes" @"$OUT/sources.txt" 2> "$OUT/javac.log"; then
  cat "$OUT/javac.log"
  exit 1
fi
grep -v -e 'bootstrap class path' -e 'source value 8' -e 'target value 8' -e 'deprecat' "$OUT/javac.log" || true

echo "== 3/6 转 DEX =="
find "$OUT/classes" -name '*.class' > "$OUT/classes.txt"
"$BT/d8" --release --min-api 26 --lib "$JAR" --output "$OUT" $(cat "$OUT/classes.txt")

echo "== 4/6 打包（resources.arsc  uncompressed）=="
python3 - "$OUT/base.apk" "$OUT/classes.dex" <<'PYEOF'
import zipfile, sys, os
apk, dex = sys.argv[1], sys.argv[2]
tmp = apk + ".tmp"
with zipfile.ZipFile(apk) as zin, zipfile.ZipFile(tmp, "w") as zout:
    for item in zin.infolist():
        data = zin.read(item.filename)
        if item.filename == "resources.arsc":
            zout.writestr(zipfile.ZipInfo("resources.arsc"), data, compress_type=zipfile.ZIP_STORED)
        else:
            zout.writestr(item, data)
    zout.write(dex, "classes.dex", compress_type=zipfile.ZIP_DEFLATED)
os.replace(tmp, apk)
PYEOF
"$BT/zipalign" -f -p 4 "$OUT/base.apk" "$OUT/aligned.apk"

echo "== 5/6 签名 =="
KS="$OUT/release.keystore"
if [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -storepass android -keypass android \
    -alias medkey -keyalg RSA -keysize 2048 -validity 10950 \
    -dname "CN=DHR, OU=Personal, O=DHR, C=CN"
fi
"$BT/apksigner" sign --ks "$KS" --ks-pass pass:android --key-pass pass:android \
  --out "$SRC/../$APK_NAME" "$OUT/aligned.apk"

echo "== 6/6 校验 =="
"$BT/apksigner" verify --print-certs "$SRC/../$APK_NAME" | head -5
"$BT/aapt" dump badging "$SRC/../$APK_NAME" | head -4
echo "完成: $SRC/../$APK_NAME"