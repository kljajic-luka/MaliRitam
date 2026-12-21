#!/usr/bin/env bash
# Mac gate runner: install, inspect or remove the GitHub Actions self-hosted runner that runs the
# required "Mac gate" check on the Product Owner's Mac at $0 (Fast lane plan D1, amends FD #20 / ADR-035).
#
# Usage:
#   scripts/ci/mac-runner.sh install   # download (checksum verified), register, start at login
#   scripts/ci/mac-runner.sh status    # local service state + what GitHub sees
#   scripts/ci/mac-runner.sh remove    # stop the service, unregister, delete the runner folder
#
# What `install` puts on the Mac:
#   $MAC_RUNNER_DIR (default ~/actions-runner-maliritam)   runner, hooks and its _work checkouts
#   ~/Library/LaunchAgents/actions.runner.<repo>.<name>.plist   starts the runner at login (no sudo)
# The runner keeps the Mac awake only while a job runs: a job-started hook starts `caffeinate`,
# a job-completed hook stops it, and a 30 min cap is the backstop.
set -euo pipefail

REPO="${MAC_RUNNER_REPO:-kljajic-luka/MaliRitam}"
# Bootstrap version only: the runner updates itself afterwards (GitHub retires old versions).
RUNNER_VERSION="2.339.1"
RUNNER_SHA256="7858ee3f0b31047857e4d2a5ab1858ac57dc585152033cc3c806434376826962"
RUNNER_DIR="${MAC_RUNNER_DIR:-$HOME/actions-runner-maliritam}"
RUNNER_NAME="${MAC_RUNNER_NAME:-$(scutil --get LocalHostName 2>/dev/null | tr '[:upper:]' '[:lower:]' || echo mac)}"
RUNNER_LABELS="maliritam" # `self-hosted`, `macOS` and `ARM64` are added by the runner itself
AWAKE_CAP_SECONDS=1800
RUNNER_PATH="/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

die() {
  echo "ERROR: $*" >&2
  exit 1
}

preflight() {
  [[ "$(uname -s)" == "Darwin" && "$(uname -m)" == "arm64" ]] || die "this script supports Apple silicon macOS only."
  command -v gh >/dev/null 2>&1 || die "GitHub CLI (gh) is required."
  [[ -n "$RUNNER_DIR" && "$RUNNER_DIR" != "/" && "$RUNNER_DIR" != "$HOME" ]] || die "refusing runner dir '$RUNNER_DIR'."
}

runner_token() { # $1 = registration-token | remove-token; the token is never printed
  gh api -X POST "repos/$REPO/actions/runners/$1" --jq .token
}

write_runner_env() {
  mkdir -p "$RUNNER_DIR/hooks"
  cat > "$RUNNER_DIR/hooks/job-started.sh" <<EOF
#!/usr/bin/env bash
# Keep the Mac awake while a job runs. A hook must never fail the job, so every path exits 0.
PID_FILE="\$(dirname "\$0")/caffeinate.pid"
OLD="\$(cat "\$PID_FILE" 2>/dev/null || true)"
if [[ -n "\$OLD" && "\$(ps -p "\$OLD" -o comm= 2>/dev/null)" == *caffeinate* ]]; then kill "\$OLD" 2>/dev/null; fi
nohup /usr/bin/caffeinate -i -t $AWAKE_CAP_SECONDS >/dev/null 2>&1 &
echo \$! > "\$PID_FILE"
exit 0
EOF
  cat > "$RUNNER_DIR/hooks/job-completed.sh" <<'EOF'
#!/usr/bin/env bash
# Let the Mac sleep again once the job ends.
PID_FILE="$(dirname "$0")/caffeinate.pid"
OLD="$(cat "$PID_FILE" 2>/dev/null || true)"
if [[ -n "$OLD" && "$(ps -p "$OLD" -o comm= 2>/dev/null)" == *caffeinate* ]]; then kill "$OLD" 2>/dev/null; fi
rm -f "$PID_FILE"
exit 0
EOF
  chmod 755 "$RUNNER_DIR/hooks/job-started.sh" "$RUNNER_DIR/hooks/job-completed.sh"
  touch "$RUNNER_DIR/.env"
  local line key
  for line in \
    "ACTIONS_RUNNER_HOOK_JOB_STARTED=$RUNNER_DIR/hooks/job-started.sh" \
    "ACTIONS_RUNNER_HOOK_JOB_COMPLETED=$RUNNER_DIR/hooks/job-completed.sh"; do
    key="${line%%=*}"
    grep -v "^${key}=" "$RUNNER_DIR/.env" > "$RUNNER_DIR/.env.tmp" || true
    echo "$line" >> "$RUNNER_DIR/.env.tmp"
    mv "$RUNNER_DIR/.env.tmp" "$RUNNER_DIR/.env"
  done
  # Jobs get this fixed PATH (the runner's `.path` file), never the PATH of whoever ran the install.
  echo "$RUNNER_PATH" > "$RUNNER_DIR/.path"
}

cmd_install() {
  preflight
  export PATH="$RUNNER_PATH"
  local tool
  for tool in xcodebuild swift xcodegen swiftlint; do
    command -v "$tool" >/dev/null 2>&1 || echo "WARN: '$tool' is not installed yet; the Mac gate needs it." >&2
  done

  if [[ ! -x "$RUNNER_DIR/config.sh" ]]; then
    local tarball url
    tarball="$(mktemp -d)/actions-runner.tar.gz"
    url="https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/actions-runner-osx-arm64-${RUNNER_VERSION}.tar.gz"
    echo "==> Downloading GitHub Actions runner v${RUNNER_VERSION}..."
    curl --fail --silent --show-error --location --output "$tarball" "$url"
    echo "${RUNNER_SHA256}  ${tarball}" | shasum -a 256 --check --status || die "runner download failed its SHA-256 check."
    mkdir -p "$RUNNER_DIR"
    tar -xzf "$tarball" -C "$RUNNER_DIR"
    rm -rf "$(dirname "$tarball")"
  fi

  cd "$RUNNER_DIR"
  if [[ ! -f .runner ]]; then
    echo "==> Registering runner '$RUNNER_NAME' for $REPO..."
    ./config.sh --unattended --url "https://github.com/$REPO" --token "$(runner_token registration-token)" \
      --name "$RUNNER_NAME" --labels "$RUNNER_LABELS" --work _work --replace
  fi
  write_runner_env

  # Restart so a changed .env is picked up; `svc.sh install` writes the LaunchAgent (RunAtLoad).
  ./svc.sh stop >/dev/null 2>&1 || true
  ./svc.sh uninstall >/dev/null 2>&1 || true
  ./svc.sh install
  ./svc.sh start
  cmd_status
}

cmd_status() {
  preflight
  if [[ -x "$RUNNER_DIR/svc.sh" ]]; then
    (cd "$RUNNER_DIR" && ./svc.sh status) || true
  else
    echo "No runner installed at $RUNNER_DIR."
  fi
  echo "==> Runners GitHub sees for $REPO:"
  gh api "repos/$REPO/actions/runners" \
    --jq '.runners[] | "  \(.name): \(.status), busy=\(.busy), labels=\([.labels[].name] | join(","))"'
}

cmd_remove() {
  preflight
  [[ -x "$RUNNER_DIR/config.sh" ]] || die "no runner installed at $RUNNER_DIR."
  cd "$RUNNER_DIR"
  ./svc.sh stop >/dev/null 2>&1 || true
  ./svc.sh uninstall || true
  ./config.sh remove --token "$(runner_token remove-token)"
  cd "$HOME"
  rm -rf "$RUNNER_DIR"
  echo "Removed the runner service, its GitHub registration and $RUNNER_DIR."
}

case "${1:-}" in
  install) cmd_install ;;
  status) cmd_status ;;
  remove) cmd_remove ;;
  *)
    echo "Usage: $0 install | status | remove" >&2
    exit 2
    ;;
esac
