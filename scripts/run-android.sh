#!/bin/sh

set -eu

PROJECT_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
FLUTTER_APP_DIR="$PROJECT_ROOT/apps/flutter_app"
AVD_NAME=${ANDROID_AVD_NAME:-Pixel_8}
MOCK_SERVER="$PROJECT_ROOT/services/mock-server/server.mjs"
DEFAULT_PRODUCTION_API_BASE_URL=https://readline-api.readline.workers.dev
DEFAULT_PRODUCTION_API_TOKEN_FILE="$PROJECT_ROOT/secrets/app-api-token.txt"

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter が見つかりません。flutter を PATH に追加してください。" >&2
  exit 1
fi

if ! command -v adb >/dev/null 2>&1; then
  echo "adb が見つかりません。Android SDK platform-tools を PATH に追加してください。" >&2
  exit 1
fi

ANDROID_DEVICE=$(adb devices | awk 'NR > 1 && $1 !~ /^emulator-/ && $2 == "device" { print $1; exit }')
IS_PHYSICAL_DEVICE=0

if [ -n "$ANDROID_DEVICE" ]; then
  IS_PHYSICAL_DEVICE=1
  echo "接続中のAndroid実機 $ANDROID_DEVICE を使用します。"
else
  ANDROID_DEVICE=$(adb devices | awk 'NR > 1 && $1 ~ /^emulator-/ && $2 == "device" { print $1; exit }')
fi

if [ -z "$ANDROID_DEVICE" ]; then
  echo "Android エミュレータ $AVD_NAME を起動しています…"
  flutter emulators --launch "$AVD_NAME"

  ATTEMPT=0
  while [ "$ATTEMPT" -lt 120 ]; do
    ANDROID_DEVICE=$(adb devices | awk 'NR > 1 && $1 ~ /^emulator-/ && $2 == "device" { print $1; exit }')
    if [ -n "$ANDROID_DEVICE" ] && [ "$(adb -s "$ANDROID_DEVICE" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; then
      break
    fi
    ATTEMPT=$((ATTEMPT + 1))
    sleep 1
  done
fi

if [ -z "$ANDROID_DEVICE" ]; then
  echo "Android端末またはエミュレータの起動を確認できませんでした。" >&2
  exit 1
fi

echo "Flutterアプリを $ANDROID_DEVICE で起動します。"
cd "$FLUTTER_APP_DIR"

if [ "$IS_PHYSICAL_DEVICE" -eq 1 ]; then
  API_BASE_URL=${PRODUCTION_API_BASE_URL:-$DEFAULT_PRODUCTION_API_BASE_URL}

  if [ -n "${PRODUCTION_API_TOKEN:-}" ]; then
    API_TOKEN=$PRODUCTION_API_TOKEN
  else
    API_TOKEN_FILE=${PRODUCTION_API_TOKEN_FILE:-$DEFAULT_PRODUCTION_API_TOKEN_FILE}
    if [ ! -r "$API_TOKEN_FILE" ]; then
      echo "実機用API Tokenが見つかりません: $API_TOKEN_FILE" >&2
      echo "PRODUCTION_API_TOKEN または PRODUCTION_API_TOKEN_FILE を設定してください。" >&2
      exit 1
    fi
    API_TOKEN=$(tr -d '\r\n' < "$API_TOKEN_FILE")
  fi

  if [ -z "$API_TOKEN" ]; then
    echo "実機用API Tokenが空です。" >&2
    exit 1
  fi

  echo "本番環境 $API_BASE_URL に接続します。"
else
  if curl --silent --fail http://127.0.0.1:8787/health | grep --quiet '"mode":"mock"'; then
    echo "既存のモックサーバーを使用します。"
    MOCK_PID=''
  else
    echo "ローカルのモックサーバーを起動しています…"
    node "$MOCK_SERVER" &
    MOCK_PID=$!
    trap '[ -z "$MOCK_PID" ] || kill "$MOCK_PID" 2>/dev/null || true' EXIT INT TERM

    ATTEMPT=0
    while [ "$ATTEMPT" -lt 30 ]; do
      if curl --silent --fail http://127.0.0.1:8787/health | grep --quiet '"mode":"mock"'; then
        break
      fi
      if ! kill -0 "$MOCK_PID" 2>/dev/null; then
        echo "モックサーバーを起動できませんでした。ポート8787を確認してください。" >&2
        exit 1
      fi
      ATTEMPT=$((ATTEMPT + 1))
      sleep 1
    done

    if ! curl --silent --fail http://127.0.0.1:8787/health | grep --quiet '"mode":"mock"'; then
      echo "モックサーバーの応答を確認できませんでした。" >&2
      exit 1
    fi
  fi

  API_BASE_URL=http://10.0.2.2:8787
  API_TOKEN=development-token
fi

exec flutter run -d "$ANDROID_DEVICE" \
  --dart-define=API_BASE_URL="$API_BASE_URL" \
  --dart-define=API_TOKEN="$API_TOKEN"
