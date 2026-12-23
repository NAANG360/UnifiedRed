#!/bin/bash
#
#  Fetches the build dependencies into the project root (macOS or Linux):
#    - Lilu.kext (debug build, provides the plugin SDK headers + plugin_start.cpp)
#    - MacKernelSDK
#
#  Re-run with --force to replace existing copies.
#

set -euo pipefail

cd "$(dirname "$0")/.."

if [ "${1:-}" = "--force" ]; then
  rm -rf Lilu.kext MacKernelSDK
fi

if [ ! -d Lilu.kext ]; then
  if [ "$(uname -s)" = "Darwin" ]; then
    # Lilu's own bootstrap builds a debug Lilu.kext into the current directory. Run it in a
    # separate shell: it reads unset variables (TRAVIS_TAG, BUILD_MODE), which `set -u` rejects.
    src=$(/usr/bin/curl -Lfs https://raw.githubusercontent.com/acidanthera/Lilu/master/Lilu/Scripts/bootstrap.sh)
    /bin/bash -c "$src"
  else
    # On Linux, download the official prebuilt Lilu DEBUG release (contains plugin SDK headers + plugin_start.cpp).
    lilu_url=$(curl -fsSL https://api.github.com/repos/acidanthera/Lilu/releases/latest 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); print(next((a['browser_download_url'] for a in d.get('assets',[]) if a['name'].endswith('-DEBUG.zip')), ''))" || true)
    if [ -z "$lilu_url" ]; then
      lilu_url="https://github.com/acidanthera/Lilu/releases/download/1.7.2/Lilu-1.7.2-DEBUG.zip"
    fi
    tmp_dir=$(mktemp -d)
    trap 'rm -rf "$tmp_dir"' EXIT
    echo "Downloading $lilu_url"
    curl -fsSL "$lilu_url" -o "$tmp_dir/lilu.zip"
    unzip -q "$tmp_dir/lilu.zip" -d "$tmp_dir/out"
    cp -R "$tmp_dir/out/Lilu.kext" ./Lilu.kext
  fi
fi

if [ ! -d MacKernelSDK ]; then
  git clone --depth 1 https://github.com/acidanthera/MacKernelSDK.git
fi

echo "Dependencies ready. Run 'make' or 'make DEBUG=1'."
