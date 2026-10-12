#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  macos/postbuild-local-trust.sh [options]

Options:
  --source-app <path>      Built Ghostty app to copy from.
  --target-app <path>      Stable install path (default: ~/Applications/GhosttyDev.app).
  --bundle-id <id>         Stable bundle identifier (default: com.prakulsingh.ghostty.dev).
  --sign-identity <id>     codesign identity (default: - for ad-hoc).
  --desktop-reason <text>  NSDesktopFolderUsageDescription value.
  --documents-reason <text>
                           NSDocumentsFolderUsageDescription value.
  --downloads-reason <text>
                           NSDownloadsFolderUsageDescription value.
  --runtime                Enable hardened runtime during codesign.
  --no-runtime             Disable hardened runtime during codesign.
  --no-reset-tcc           Do not run tccutil reset.
  -h, --help               Show this help message.

Examples:
  macos/postbuild-local-trust.sh
  macos/postbuild-local-trust.sh --source-app zig-out/Ghostty.app
  macos/postbuild-local-trust.sh --sign-identity "Apple Development: Your Name (TEAMID)"
EOF
}

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "${script_dir}/.." && pwd)"

source_app=""
target_app="${HOME}/Applications/GhosttyDev.app"
bundle_id="com.prakulsingh.ghostty.dev"
sign_identity="-"
reset_tcc=1
runtime_mode="auto"
desktop_reason="Ghostty needs access to your Desktop folder to read and write files from terminal sessions."
documents_reason="Ghostty needs access to your Documents folder to read and write files from terminal sessions."
downloads_reason="Ghostty needs access to your Downloads folder to read and write files from terminal sessions."

while (($# > 0)); do
  case "$1" in
    --source-app|--target-app|--bundle-id|--sign-identity|--desktop-reason|--documents-reason|--downloads-reason)
      if (($# < 2)) || [[ -z "$2" ]]; then
        echo "error: $1 requires a value" >&2
        exit 1
      fi
      case "$1" in
    --source-app)
      source_app="$2"
      shift 2
      ;;
    --target-app)
      target_app="$2"
      shift 2
      ;;
    --bundle-id)
      bundle_id="$2"
      shift 2
      ;;
    --sign-identity)
      sign_identity="$2"
      shift 2
      ;;
    --desktop-reason)
      desktop_reason="$2"
      shift 2
      ;;
    --documents-reason)
      documents_reason="$2"
      shift 2
      ;;
    --downloads-reason)
      downloads_reason="$2"
      shift 2
      ;;
      esac
      ;;
    --runtime)
      runtime_mode="on"
      shift
      ;;
    --no-runtime)
      runtime_mode="off"
      shift
      ;;
    --no-reset-tcc)
      reset_tcc=0
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

detect_source_app() {
  local best_path=""
  local best_mtime=0
  local path=""
  local mtime=0

  local candidates=(
    "${repo_root}/zig-out/Ghostty.app"
    "${repo_root}/macos/build/Debug/Ghostty.app"
    "${repo_root}/macos/build/ReleaseLocal/Ghostty.app"
    "${repo_root}/macos/build/Release/Ghostty.app"
  )

  for path in "${candidates[@]}"; do
    if [[ -d "${path}" ]]; then
      mtime="$(/usr/bin/stat -f '%m' "${path}" 2>/dev/null || echo 0)"
      if ((mtime >= best_mtime)); then
        best_mtime="${mtime}"
        best_path="${path}"
      fi
    fi
  done

  if [[ -z "${best_path}" ]]; then
    echo "error: could not find a built app. Build first with one of:" >&2
    echo "  zig build" >&2
    echo "  macos/build.nu --configuration Debug --action build" >&2
    exit 1
  fi

  source_app="${best_path}"
}

plist_set_string() {
  local plist="$1"
  local key="$2"
  local value="$3"

  if ! /usr/libexec/PlistBuddy -c "Set :${key} \"${value}\"" "${plist}" >/dev/null 2>&1; then
    /usr/libexec/PlistBuddy -c "Add :${key} string \"${value}\"" "${plist}" >/dev/null
  fi
}

if [[ -z "${source_app}" ]]; then
  detect_source_app
fi

if [[ ! -d "${source_app}" ]]; then
  echo "error: --source-app does not exist: ${source_app}" >&2
  exit 1
fi

if [[ "${target_app}" != *.app ]]; then
  echo "error: --target-app must end with .app: ${target_app}" >&2
  exit 1
fi

mkdir -p "$(dirname "${target_app}")"
source_app="$(cd "${source_app}" && pwd -P)"
target_app="$(cd "$(dirname "${target_app}")" && pwd -P)/$(basename "${target_app}")"
if [[ "${source_app}" == "${target_app}" || "${source_app}" == "${target_app}/"* ]]; then
  echo "error: target app must not contain the source app" >&2
  exit 1
fi
/bin/rm -rf "${target_app}"
/usr/bin/ditto "${source_app}" "${target_app}"

plist="${target_app}/Contents/Info.plist"
if [[ ! -f "${plist}" ]]; then
  echo "error: copied app is missing Info.plist: ${plist}" >&2
  exit 1
fi

plist_set_string "${plist}" "CFBundleIdentifier" "${bundle_id}"
plist_set_string "${plist}" "NSDesktopFolderUsageDescription" "${desktop_reason}"
plist_set_string "${plist}" "NSDocumentsFolderUsageDescription" "${documents_reason}"
plist_set_string "${plist}" "NSDownloadsFolderUsageDescription" "${downloads_reason}"

runtime_enabled=0
case "${runtime_mode}" in
  on)
    runtime_enabled=1
    ;;
  off)
    runtime_enabled=0
    ;;
  auto)
    # Ad-hoc signatures have no Team ID and can fail framework loading under
    # library validation. Default to no runtime for ad-hoc local builds.
    if [[ "${sign_identity}" != "-" ]]; then
      runtime_enabled=1
    fi
    ;;
  *)
    echo "error: invalid runtime mode: ${runtime_mode}" >&2
    exit 1
    ;;
esac

codesign_cmd=(/usr/bin/codesign --force --deep --sign "${sign_identity}")
if ((runtime_enabled == 1)); then
  codesign_cmd+=(--options runtime)
fi
codesign_cmd+=("${target_app}")
"${codesign_cmd[@]}"
/usr/bin/codesign --verify --deep --strict --verbose=2 "${target_app}"

actual_bundle_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "${plist}")"

if ((reset_tcc == 1)); then
  /usr/bin/tccutil reset SystemPolicyDesktopFolder "${actual_bundle_id}" || true
  /usr/bin/tccutil reset SystemPolicyDocumentsFolder "${actual_bundle_id}" || true
  /usr/bin/tccutil reset SystemPolicyDownloadsFolder "${actual_bundle_id}" || true
fi

echo "Installed: ${target_app}"
echo "Bundle ID: ${actual_bundle_id}"
echo "Sign ID:   ${sign_identity}"
if ((runtime_enabled == 1)); then
  echo "Runtime:   enabled"
else
  echo "Runtime:   disabled"
fi
echo
echo "Next steps:"
echo "1. Launch the app once."
echo "2. In System Settings -> Privacy & Security -> Files and Folders, enable Desktop/Documents/Downloads."
echo "3. Optionally add ${target_app} to Full Disk Access."
