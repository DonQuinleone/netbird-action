#!/usr/bin/env bash
set -euo pipefail

readonly DEFAULT_VERSION=0.86.0
readonly DEFAULT_SHA256_AMD64=16cfa7c0c96c376abb4cc797ce9975ee0699320709b5e2244ab08203fcf93332
readonly DEFAULT_SHA256_ARM64=2b441827708e7714050695b5c1050a8e26eb15793933e9e9d9fc93335aba3a76

fail() {
  echo "::error::$1" >&2
  exit 1
}

version=${NB_VERSION:-$DEFAULT_VERSION}

case ${RUNNER_ARCH:-} in
  X64) arch=amd64 default_sha=$DEFAULT_SHA256_AMD64 ;;
  ARM64) arch=arm64 default_sha=$DEFAULT_SHA256_ARM64 ;;
  *) fail "Runner architecture '${RUNNER_ARCH:-unknown}' is not supported. Use an X64 or ARM64 Linux runner." ;;
esac

if [ -n "${NB_CHECKSUM:-}" ]; then
  expected=$NB_CHECKSUM
elif [ "$version" = "$DEFAULT_VERSION" ]; then
  expected=$default_sha
else
  fail "NetBird $version has no pinned checksum. Pass the tarball's SHA-256 as the checksum input."
fi

tarball="netbird_${version}_linux_${arch}.tar.gz"
url="https://github.com/netbirdio/netbird/releases/download/v${version}/${tarball}"
dir=$(mktemp -d "${RUNNER_TEMP:-/tmp}/netbird.XXXXXX")

curl --fail --silent --show-error --location --retry 3 --output "$dir/$tarball" "$url"

if ! echo "$expected  $dir/$tarball" | sha256sum --check --status; then
  fail "$tarball does not match the expected SHA-256 $expected."
fi

tar -xzf "$dir/$tarball" -C "$dir" netbird
sudo install -m 0755 "$dir/netbird" /usr/local/bin/netbird
echo "Installed NetBird $version ($arch)"
