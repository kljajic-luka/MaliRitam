#!/usr/bin/env bash
# Repeatable, idempotent $0 Linux Swift 6.3.2 + libsqlite3-dev installer for Mali Ritam.
# Enables live `swift format lint --strict` and `swift test --package-path ios/LittleRhythmCore --parallel`
# directly inside Ubuntu 24.04 x86_64/aarch64 devboxes without spending GitHub Actions minutes.
set -euo pipefail

SWIFT_VERSION="6.3.2"
INSTALL_ROOT="${HOME}/.local/swift"
TOOLCHAIN_DIR="${INSTALL_ROOT}/swift-${SWIFT_VERSION}"
CURRENT_LINK="${INSTALL_ROOT}/current"
PATH_LINE='export PATH="${HOME}/.local/swift/current/usr/bin:${PATH}"'

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "INFO [setup-linux-swift]: Non-Linux host ($(uname -s)); skipping Linux Swift installer."
  exit 0
fi

ARCH="$(uname -m)"
case "$ARCH" in
  x86_64|amd64)
    PLATFORM_DIR="ubuntu2404"
    TARBALL="swift-${SWIFT_VERSION}-RELEASE-ubuntu24.04.tar.gz"
    ;;
  aarch64|arm64)
    PLATFORM_DIR="ubuntu2404-aarch64"
    TARBALL="swift-${SWIFT_VERSION}-RELEASE-ubuntu24.04-aarch64.tar.gz"
    ;;
  *)
    echo "FAIL [setup-linux-swift]: Unsupported Linux architecture: $ARCH" >&2
    exit 1
    ;;
esac

# 1. Ensure SQLite headers and Swift runtime dependencies on Ubuntu/Debian.
REQUIRED_PKGS=(
  binutils
  curl
  gnupg2
  libc6-dev
  libcurl4-openssl-dev
  libedit2
  libgcc-13-dev
  libpython3-dev
  libsqlite3-0
  libsqlite3-dev
  libstdc++-13-dev
  libxml2-dev
  libz3-dev
  pkg-config
  tar
  tzdata
  unzip
  zlib1g-dev
)

MISSING_PKGS=()
for pkg in "${REQUIRED_PKGS[@]}"; do
  if ! dpkg -s "$pkg" >/dev/null 2>&1; then
    MISSING_PKGS+=("$pkg")
  fi
done

if [[ ${#MISSING_PKGS[@]} -gt 0 ]]; then
  echo "==> Installing missing apt packages: ${MISSING_PKGS[*]}"
  export DEBIAN_FRONTEND=noninteractive
  sudo apt-get update -qq
  sudo apt-get install -y -qq --no-install-recommends "${MISSING_PKGS[@]}"
else
  echo "PASS [apt]: All required Swift + libsqlite3-dev packages already installed."
fi

# 2. Install Swift 6.3.2 into ~/.local/swift (persists across /home-backed VM restarts).
if [[ -x "${TOOLCHAIN_DIR}/usr/bin/swift" ]] && "${TOOLCHAIN_DIR}/usr/bin/swift" --version 2>/dev/null | grep -q "Swift version ${SWIFT_VERSION}"; then
  echo "PASS [swift]: Swift ${SWIFT_VERSION} already installed at ${TOOLCHAIN_DIR}."
else
  URL="https://download.swift.org/swift-${SWIFT_VERSION}-release/${PLATFORM_DIR}/swift-${SWIFT_VERSION}-RELEASE/${TARBALL}"
  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT

  echo "==> Downloading Swift ${SWIFT_VERSION} (${ARCH}) from ${URL}..."
  curl -fsSL "$URL" -o "${TMP_DIR}/${TARBALL}"

  echo "==> Extracting Swift ${SWIFT_VERSION} to ${TOOLCHAIN_DIR}..."
  mkdir -p "$INSTALL_ROOT"
  tar -xzf "${TMP_DIR}/${TARBALL}" -C "$TMP_DIR"
  EXTRACTED_DIR="${TMP_DIR}/${TARBALL%.tar.gz}"
  if [[ ! -x "${EXTRACTED_DIR}/usr/bin/swift" ]]; then
    echo "FAIL [setup-linux-swift]: Expected swift binary missing in ${EXTRACTED_DIR}" >&2
    exit 1
  fi
  rm -rf "$TOOLCHAIN_DIR"
  mv "$EXTRACTED_DIR" "$TOOLCHAIN_DIR"
fi

mkdir -p "$INSTALL_ROOT"
ln -sfn "$TOOLCHAIN_DIR" "$CURRENT_LINK"

# 3. Persist PATH idempotently in ~/.bashrc (removing non-interactive early-return guard).
if [[ -f "${HOME}/.bashrc" ]]; then
  sed -i '/case \$- in/,/esac/d' "${HOME}/.bashrc" 2>/dev/null || true
fi
touch "${HOME}/.bashrc"
grep -qxF "$PATH_LINE" "${HOME}/.bashrc" || printf '\n%s\n' "$PATH_LINE" >> "${HOME}/.bashrc"

export PATH="${CURRENT_LINK}/usr/bin:${PATH}"

# 4. Verify live toolchain + SQLite headers.
test -f /usr/include/sqlite3.h
swift --version
swift format --version >/dev/null
echo "PASS [setup-linux-swift]: Swift ${SWIFT_VERSION}, swift-format, and /usr/include/sqlite3.h ready."
