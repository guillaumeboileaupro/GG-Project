#!/usr/bin/env bash

set -euo pipefail

apk_path="${1:-}"
adb_bin="${2:-adb}"

if [ -z "${apk_path}" ]; then
  echo "Missing APK path argument."
  exit 1
fi

if [ ! -f "${apk_path}" ]; then
  echo "Missing ${apk_path}"
  exit 1
fi

if ! command -v "${adb_bin}" >/dev/null 2>&1; then
  echo "adb not found: ${adb_bin}"
  echo "Install Android platform-tools and ensure adb is in PATH."
  exit 1
fi

"${adb_bin}" start-server >/dev/null 2>&1 || true

devices_output="$("${adb_bin}" devices 2>/dev/null || true)"
connected_count="$(printf '%s\n' "${devices_output}" | awk 'NR > 1 && $2 == "device" { count++ } END { print count + 0 }')"
unauthorized_count="$(printf '%s\n' "${devices_output}" | awk 'NR > 1 && $2 == "unauthorized" { count++ } END { print count + 0 }')"

if [ "${connected_count}" -eq 0 ]; then
  echo "No adb device detected."
  if [ "${unauthorized_count}" -gt 0 ]; then
    echo "Device detected but unauthorized. Accept the USB debugging prompt on your phone, then retry."
  else
    echo "Check:"
    echo "1) USB cable supports data (not charge-only)"
    echo "2) Developer options and USB debugging are enabled on phone"
    echo "3) Phone USB mode is File transfer (MTP)"
    echo "4) Linux udev rules are installed: sudo apt install -y android-sdk-platform-tools-common"
    echo "5) Retry: adb kill-server && adb start-server && adb devices"
  fi
  exit 1
fi

"${adb_bin}" install -r "${apk_path}"
