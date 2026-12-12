#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Avoid inherited Snap GTK schemas crashing the system Chrome browser.
exec env -u GTK_PATH -u GTK_EXE_PREFIX -u GIO_MODULE_DIR \
  GSETTINGS_SCHEMA_DIR=/usr/share/glib-2.0/schemas \
  XDG_DATA_DIRS=/usr/local/share:/usr/share \
  flutter run -d chrome --web-port 8080 --no-web-resources-cdn "$@"
