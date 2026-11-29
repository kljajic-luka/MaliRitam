#!/usr/bin/env bash
# Install Swift 6.3.2 + SQLite headers locally on Ubuntu 24.04 (x86_64 / aarch64)
# so `./scripts/check.sh` can run live `swift format lint --strict` and
# `swift test --package-path ios/LittleRhythmCore` locally at $0.00 CI cost.
set -euo pipefail

SWIFT_VERSION="${SWIFT_VERSION:-6.3.2}"
SWIFTLINT_VERSION="${SWIFTLINT_VERSION:-0.65.1}"
INSTALL_ROOT="${SWIFT_INSTALL_ROOT:-$HOME/.local/swift-${SWIFT_VERSION}}"
SWIFT_BIN_DIR="${INSTALL_ROOT}/usr/bin"
LOCAL_BIN_DIR="${HOME}/.local/bin"

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "scripts/setup-linux-swift.sh is intended for Linux devboxes (macOS uses Xcode)."
  exit 0
fi

ARCH="$(uname -m)"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

configure_git_hooks() {
  if command -v git >/dev/null 2>&1 && git -C "${REPO_ROOT}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "${REPO_ROOT}" config core.hooksPath .githooks
    echo "==> Configured git core.hooksPath -> .githooks"
  fi
}

install_swiftlint() {
  local swiftlint_bin="${LOCAL_BIN_DIR}/swiftlint"
  if [[ -x "${swiftlint_bin}" ]]; then
    echo "SwiftLint is already installed at ${swiftlint_bin}:"
    LD_LIBRARY_PATH="${INSTALL_ROOT}/usr/lib:${LD_LIBRARY_PATH:-}" "${swiftlint_bin}" version || true
    return 0
  fi

  local zip_name=""
  case "$ARCH" in
    x86_64|amd64) zip_name="swiftlint_linux_amd64.zip" ;;
    aarch64|arm64) zip_name="swiftlint_linux_arm64.zip" ;;
    *)
      echo "WARN: SwiftLint Linux binary unavailable for architecture '${ARCH}'; skipping SwiftLint." >&2
      return 0
      ;;
  esac

  local sl_url="https://github.com/realm/SwiftLint/releases/download/${SWIFTLINT_VERSION}/${zip_name}"
  local sl_tmp
  sl_tmp="$(mktemp -d)"
  echo "==> Downloading SwiftLint ${SWIFTLINT_VERSION} (${ARCH}) into ${LOCAL_BIN_DIR}"
  if curl -fL --retry 3 --retry-delay 2 -o "${sl_tmp}/${zip_name}" "${sl_url}" \
    && unzip -qo "${sl_tmp}/${zip_name}" -d "${sl_tmp}/out" \
    && [[ -f "${sl_tmp}/out/swiftlint" ]]; then
    mkdir -p "${LOCAL_BIN_DIR}"
    install -m 0755 "${sl_tmp}/out/swiftlint" "${swiftlint_bin}"
    if [[ -f "$HOME/.bashrc" ]] && ! grep -Fq "${LOCAL_BIN_DIR}" "$HOME/.bashrc"; then
      printf '\nexport PATH="%s:$PATH"\n' "${LOCAL_BIN_DIR}" >> "$HOME/.bashrc"
    fi
    if [[ -f "$HOME/.bashrc" ]] && [[ -f "${INSTALL_ROOT}/usr/lib/libsourcekitdInProc.so" ]] \
      && ! grep -Fq "${INSTALL_ROOT}/usr/lib" "$HOME/.bashrc"; then
      printf '\nexport LD_LIBRARY_PATH="%s/usr/lib:${LD_LIBRARY_PATH:-}"\n' "${INSTALL_ROOT}" >> "$HOME/.bashrc"
    fi
    echo "==> Installed SwiftLint:"
    LD_LIBRARY_PATH="${INSTALL_ROOT}/usr/lib:${LD_LIBRARY_PATH:-}" "${swiftlint_bin}" version || true
  else
    echo "WARN: Could not download/install SwiftLint ${SWIFTLINT_VERSION} (network or unzip unavailable); continuing without Linux SwiftLint." >&2
  fi
  rm -rf "${sl_tmp}"
}

if [[ -x "${SWIFT_BIN_DIR}/swift" ]] && [[ -f /usr/include/sqlite3.h ]]; then
  echo "Swift ${SWIFT_VERSION} is already installed at ${INSTALL_ROOT}:"
  "${SWIFT_BIN_DIR}/swift" --version
  install_swiftlint
  configure_git_hooks
  exit 0
fi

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
install_swiftlint
configure_git_hooks
echo "==> Add to current shell if needed: ${EXPORT_LINE}"
