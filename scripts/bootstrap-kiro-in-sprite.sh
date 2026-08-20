#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="$HOME/.local/bin:$PATH"

for command in curl node npm; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "ERROR: $command is required inside the Sprite" >&2
    exit 1
  fi
done

if ! command -v kiro-cli >/dev/null 2>&1; then
  KIRO_DOWNLOAD_DIR="$(mktemp -d)"
  cleanup() {
    rm -rf -- "$KIRO_DOWNLOAD_DIR"
  }
  trap cleanup EXIT

  echo "Installing Kiro CLI from the official installer"
  curl --proto '=https' --tlsv1.2 -fsSL \
    https://cli.kiro.dev/install \
    -o "$KIRO_DOWNLOAD_DIR/install.sh"
  bash "$KIRO_DOWNLOAD_DIR/install.sh"
fi

echo "Kiro CLI: $(kiro-cli --version)"
echo "Node.js: $(node --version)"

cd "$REPO_ROOT"
bash setup.sh

for config in agents/*.json; do
  node -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))' "$config"
done

echo "Verified all bundled agent configurations are valid JSON"
if kiro-cli whoami >/dev/null 2>&1; then
  for config in agents/*.json; do
    kiro-cli agent validate --path "$config"
  done
  echo "Validated all bundled Kiro agent configurations"
else
  echo "Kiro CLI is not logged in inside this Sprite; authenticated agent validation is deferred."
  echo "Run 'kiro-cli login', then rerun this bootstrap or launch your agent."
fi
