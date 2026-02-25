#!/usr/bin/env bash

set -euo pipefail

front_dir="${1:-personal-cloud-front}"
gradle_home="${2:-}"
gradle_task="${3:-assembleDebug}"
android_dir="${front_dir}/android"
capacitor_build_gradle="${android_dir}/app/capacitor.build.gradle"

if [ ! -d "${android_dir}" ]; then
  echo "Android project not found at '${android_dir}'. Run 'make apk-init' first."
  exit 1
fi

java_major() {
  local version_line
  version_line="$(javac -version 2>&1 || true)"
  # Supports: "javac 17.0.18", "javac 21", etc.
  echo "${version_line}" | sed -E 's/.* ([0-9]+)(\..*)?$/\1/'
}

required_java=17
if [ -f "${capacitor_build_gradle}" ] && grep -q "VERSION_21" "${capacitor_build_gradle}"; then
  required_java=21
fi

current_java="$(java_major)"
if [ -z "${current_java}" ]; then
  echo "JDK not found. Install a JDK (required version: ${required_java})."
  exit 1
fi

if [ "${current_java}" -lt "${required_java}" ]; then
  if [ "${required_java}" -eq 21 ]; then
    for jdk_candidate in \
      "/usr/lib/jvm/java-21-openjdk-amd64" \
      "/usr/lib/jvm/java-21-openjdk" \
      "${HOME}/.jdks/temurin-21" \
      "/snap/android-studio/current/android-studio/jbr"; do
      if [ -x "${jdk_candidate}/bin/javac" ]; then
        export JAVA_HOME="${jdk_candidate}"
        export PATH="${JAVA_HOME}/bin:${PATH}"
        break
      fi
    done
  fi
  current_java="$(java_major)"
fi

if [ -z "${current_java}" ] || [ "${current_java}" -lt "${required_java}" ]; then
  echo "JDK ${required_java}+ required, found: ${current_java:-none}."
  if [ "${required_java}" -eq 21 ]; then
    echo "Install with: sudo apt update && sudo apt install -y openjdk-21-jdk"
    echo "Then export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64"
  fi
  exit 1
fi

sdk_dir="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
if [ -z "${sdk_dir}" ]; then
  for candidate in \
    "${HOME}/Android/Sdk" \
    "${HOME}/Android/sdk" \
    "/opt/android-sdk" \
    "/usr/lib/android-sdk"; do
    if [ -d "${candidate}" ]; then
      sdk_dir="${candidate}"
      break
    fi
  done
fi

if [ -z "${sdk_dir}" ]; then
  echo "Android SDK not found."
  echo "Set ANDROID_SDK_ROOT (or ANDROID_HOME), or install Android SDK (expected: ${HOME}/Android/Sdk)."
  exit 1
fi

# Gradle local.properties requires escaped separators/spaces.
escaped_sdk_dir="$(printf '%s' "${sdk_dir}" | sed 's/\\/\\\\/g; s/ /\\ /g')"
printf 'sdk.dir=%s\n' "${escaped_sdk_dir}" > "${android_dir}/local.properties"

if [ -n "${gradle_home}" ]; then
  mkdir -p "${gradle_home}"
  export GRADLE_USER_HOME="${gradle_home}"
fi

cd "${android_dir}"
./gradlew "${gradle_task}"
