#!/usr/bin/env bash
# Install Swift 6.3.2 + SQLite headers locally on Ubuntu 24.04 (x86_64 / aarch64)
# so `./scripts/check.sh` can run live `swift format lint --strict` and
# `swift test --package-path ios/LittleRhythmCore` locally at $0.00 CI cost.
set -euo pipefail

SWIFT_VERSION="${SWIFT_VERSION:-6.3.2}"
INSTALL_ROOT="${SWIFT_INSTALL_ROOT:-$HOME/.local/swift-${SWIFT_VERSION}}"
SWIFT_BIN_DIR="${INSTALL_ROOT}/usr/bin"

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "scripts/setup-linux-swift.sh is intended for Linux devboxes (macOS uses Xcode)."
  exit 0
fi

if [[ -x "${SWIFT_BIN_DIR}/swift" ]] && [[ -f /usr/include/sqlite3.h ]]; then
  echo "Swift ${SWIFT_VERSION} is already installed at ${INSTALL_ROOT}:"
  "${SWIFT_BIN_DIR}/swift" --version
  exit 0
fi

ARCH="$(uname -m)"
case "$ARCH" in
  x86_64)
    PLATFORM_SLUG="ubuntu2404"
    TARBALL_NAME="swift-${SWIFT_VERSION}-RELEASE-ubuntu24.04.tar.gz"
    ;;
  aarch64|arm64)
    PLATFORM_SLUG="ubuntu2404-aarch64"
    TARBALL_NAME="swift-${SWIFT_VERSION}-RELEASE-ubuntu24.04-aarch64.tar.gz"
    ;;
  *)
    echo "Unsupported Linux architecture: ${ARCH}" >&2
    exit 1
    ;;
esac

DOWNLOAD_URL="https://download.swift.org/swift-${SWIFT_VERSION}-release/${PLATFORM_SLUG}/swift-${SWIFT_VERSION}-RELEASE/${TARBALL_NAME}"

echo "==> Installing required Ubuntu 24.04 libraries (including libsqlite3-dev)"
sudo apt-get update -qq
sudo apt-get install -y -qq --no-install-recommends \
  binutils \
  curl \
  gnupg2 \
  libc6-dev \
  libcurl4-openssl-dev \
  libedit2 \
  libgcc-13-dev \
  libncurses6 \
  libpython3-dev \
  libsqlite3-dev \
  libstdc++-13-dev \
  libxml2-dev \
  libz3-dev \
  pkg-config \
  tzdata \
  unzip \
  zlib1g-dev

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "==> Downloading Swift ${SWIFT_VERSION} (${ARCH}) from download.swift.org"
curl -fL --retry 3 --retry-delay 2 -o "${TMP_DIR}/${TARBALL_NAME}" "${DOWNLOAD_URL}"

echo "==> Extracting Swift ${SWIFT_VERSION} into ${INSTALL_ROOT}"
mkdir -p "${INSTALL_ROOT}"
tar -xzf "${TMP_DIR}/${TARBALL_NAME}" --strip-components=1 -C "${INSTALL_ROOT}"

EXPORT_LINE="export PATH=\"${SWIFT_BIN_DIR}:\$PATH\""
if [[ -f "$HOME/.bashrc" ]] && ! grep -Fq "${SWIFT_BIN_DIR}" "$HOME/.bashrc"; then
  printf '\n%s\n' "${EXPORT_LINE}" >> "$HOME/.bashrc"
fi

echo "==> Installed Swift toolchain:"
"${SWIFT_BIN_DIR}/swift" --version
echo "==> Add to current shell if needed: ${EXPORT_LINE}"
