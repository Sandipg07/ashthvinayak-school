#!/usr/bin/env bash
set -euo pipefail

FLUTTER_VERSION="3.47.8"
FLUTTER_DIR="${RUNNER_TEMP:-/tmp}/flutter-sdk-${FLUTTER_VERSION}"

if [[ ! -x "${FLUTTER_DIR}/bin/flutter" ]]; then
  git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi

export PATH="${FLUTTER_DIR}/bin:${PATH}"
flutter config --enable-web
flutter pub get
flutter build web --release
