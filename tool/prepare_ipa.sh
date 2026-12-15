#!/usr/bin/env bash
set -euo pipefail

# Menyiapkan build/ios/ipa/AkarSaku.ipa dari artifact GitHub Actions
# (akarsaku-ios-ipa.zip atau AkarSaku.ipa) dan menyuntikkan
# ios/Runner/GoogleService-Info.plist lokal agar Firebase langsung aktif
# sebelum di-sign & install lewat Sideloadly / AltStore.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLIST_SRC="$ROOT_DIR/ios/Runner/GoogleService-Info.plist"
OUT_DIR="$ROOT_DIR/build/ios/ipa"
OUT_IPA="$OUT_DIR/AkarSaku.ipa"

INPUT="${1:-}"
if [[ -z "$INPUT" ]]; then
  for candidate in \
    "$HOME/Downloads/akarsaku-ios-ipa.zip" \
    "$HOME/Downloads/AkarSaku.ipa" \
    "$HOME/Downloads/akarsaku-ios-ipa/AkarSaku.ipa"; do
    if [[ -f "$candidate" ]]; then
      INPUT="$candidate"
      break
    fi
  done
fi

if [[ -z "$INPUT" || ! -f "$INPUT" ]]; then
  echo "File artifact belum ditemukan."
  echo "Pemakaian: ./tool/prepare_ipa.sh ~/Downloads/akarsaku-ios-ipa.zip"
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Membaca artifact: $INPUT"
unzip -q "$INPUT" -d "$TMP_DIR/step1"

if [[ -f "$TMP_DIR/step1/AkarSaku.ipa" ]]; then
  unzip -q "$TMP_DIR/step1/AkarSaku.ipa" -d "$TMP_DIR/ipa"
elif [[ -d "$TMP_DIR/step1/Payload/Runner.app" ]]; then
  mkdir -p "$TMP_DIR/ipa"
  mv "$TMP_DIR/step1/Payload" "$TMP_DIR/ipa/Payload"
else
  echo "Format file tidak dikenali (Payload/Runner.app tidak ditemukan)."
  exit 1
fi

APP_DIR="$TMP_DIR/ipa/Payload/Runner.app"
PB=/usr/libexec/PlistBuddy

if [[ -f "$PLIST_SRC" ]] && $PB -c "Print :GOOGLE_APP_ID" "$PLIST_SRC" >/dev/null 2>&1; then
  cp "$PLIST_SRC" "$APP_DIR/GoogleService-Info.plist"
  echo "✓ GoogleService-Info.plist lokal berhasil disuntikkan ke Runner.app"

  # Google Sign-In iOS wajib punya GIDClientID + URL scheme REVERSED_CLIENT_ID
  # di Info.plist agar login Google berjalan mulus tanpa crash.
  CLIENT_ID="$($PB -c "Print :CLIENT_ID" "$PLIST_SRC" 2>/dev/null || true)"
  REVERSED="$($PB -c "Print :REVERSED_CLIENT_ID" "$PLIST_SRC" 2>/dev/null || true)"
  INFO="$APP_DIR/Info.plist"
  if [[ -n "$CLIENT_ID" ]]; then
    $PB -c "Delete :GIDClientID" "$INFO" 2>/dev/null || true
    $PB -c "Add :GIDClientID string $CLIENT_ID" "$INFO"
    echo "✓ GIDClientID ditambahkan ke Info.plist"
  fi
  if [[ -n "$REVERSED" ]] && ! $PB -c "Print :CFBundleURLTypes" "$INFO" 2>/dev/null | grep -q "$REVERSED"; then
    COUNT=$($PB -c "Print :CFBundleURLTypes" "$INFO" 2>/dev/null | grep -c "CFBundleURLSchemes" || true)
    $PB -c "Add :CFBundleURLTypes:$COUNT dict" "$INFO"
    $PB -c "Add :CFBundleURLTypes:$COUNT:CFBundleURLSchemes array" "$INFO"
    $PB -c "Add :CFBundleURLTypes:$COUNT:CFBundleURLSchemes:0 string $REVERSED" "$INFO"
    echo "✓ URL scheme Google Sign-In ditambahkan ke Info.plist"
  fi
else
  # Plist kosong/placeholder membuat FirebaseApp.configure() crash saat launch.
  # Lebih aman dihapus: app tetap jalan (mode lokal) tanpa Firebase.
  rm -f "$APP_DIR/GoogleService-Info.plist"
  echo "! ios/Runner/GoogleService-Info.plist asli tidak ditemukan — plist placeholder dihapus agar app tidak crash (mode lokal, tanpa sinkron cloud)."
fi

mkdir -p "$OUT_DIR"
rm -f "$OUT_IPA"
(
  cd "$TMP_DIR/ipa"
  zip -qry "$OUT_IPA" Payload
)

echo "✓ Siap di-sideload ke iPhone: $OUT_IPA"
