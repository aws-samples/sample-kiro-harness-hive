#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

SPRITE_NAME=""
SPRITES_ORG=""
REMOTE_DIR="/workspace/kiro-harness-hive"
AGENT="webapp-orchestrator"
LAUNCH=true

usage() {
  cat <<'EOF'
Provision Kiro Harness Hive inside a Sprite and optionally launch it.

Usage:
  scripts/kiro-in-sprite.sh --sprite NAME [options]

Options:
  --sprite NAME       Exact Sprite name to create or reuse (required)
  --org ORG           Sprites organization for CLI/keyring authentication
  --remote-dir PATH   Remote checkout path (default: /workspace/kiro-harness-hive)
  --agent NAME        Kiro agent to launch (default: webapp-orchestrator)
  --no-launch         Provision and validate without starting interactive Kiro
  -h, --help          Show this help

Authentication:
  Sign in with `sprite login`, or set SPRITE_TOKEN. Because the Sprite CLI cannot
  create with SPRITE_TOKEN, this script uses the REST API for that one operation.
EOF
}

require_value() {
  local option="$1"
  local value="${2:-}"
  if [[ -z "$value" || "$value" == --* ]]; then
    echo "ERROR: $option requires a value" >&2
    exit 2
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sprite)
      require_value "$1" "${2:-}"
      SPRITE_NAME="$2"
      shift 2
      ;;
    --org)
      require_value "$1" "${2:-}"
      SPRITES_ORG="$2"
      shift 2
      ;;
    --remote-dir)
      require_value "$1" "${2:-}"
      REMOTE_DIR="$2"
      shift 2
      ;;
    --agent)
      require_value "$1" "${2:-}"
      AGENT="$2"
      shift 2
      ;;
    --no-launch)
      LAUNCH=false
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$SPRITE_NAME" ]]; then
  echo "ERROR: --sprite is required" >&2
  usage >&2
  exit 2
fi

if [[ ! "$SPRITE_NAME" =~ ^[a-z0-9][a-z0-9-]{0,62}$ ]]; then
  echo "ERROR: Sprite name must be 1-63 lowercase letters, digits, or hyphens" >&2
  exit 2
fi

if [[ ! "$REMOTE_DIR" =~ ^/[A-Za-z0-9._/-]+$ || "$REMOTE_DIR" == *".."* ]]; then
  echo "ERROR: --remote-dir must be a simple absolute path without '..'" >&2
  exit 2
fi

for command in sprite jq; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "ERROR: $command is required" >&2
    exit 1
  fi
done

sprite_command() {
  if [[ -n "$SPRITES_ORG" ]]; then
    sprite --org "$SPRITES_ORG" "$@"
  else
    sprite "$@"
  fi
}

if [[ -n "${SPRITE_TOKEN:-}" ]]; then
  if ! command -v curl >/dev/null 2>&1; then
    echo "ERROR: curl is required when using SPRITE_TOKEN" >&2
    exit 1
  fi
  SPRITES_JSON="$(curl -fsS \
    -H "Authorization: Bearer $SPRITE_TOKEN" \
    "https://api.sprites.dev/v1/sprites?prefix=$SPRITE_NAME")"
else
  SPRITES_JSON="$(sprite_command api "/v1/sprites?prefix=$SPRITE_NAME" -- -fsS)"
fi

if ! jq -e '.sprites | type == "array"' >/dev/null <<<"$SPRITES_JSON"; then
  echo "ERROR: Sprites list response did not contain a sprites array; refusing to create" >&2
  exit 1
fi

if jq -e --arg name "$SPRITE_NAME" '.sprites[]? | select(.name == $name)' >/dev/null <<<"$SPRITES_JSON"; then
  echo "Reusing Sprite: $SPRITE_NAME"
else
  echo "Creating Sprite: $SPRITE_NAME"
  if [[ -n "${SPRITE_TOKEN:-}" ]]; then
    curl -fsS -X POST \
      -H "Authorization: Bearer $SPRITE_TOKEN" \
      -H "Content-Type: application/json" \
      --data "{\"name\":\"$SPRITE_NAME\"}" \
      https://api.sprites.dev/v1/sprites >/dev/null
  else
    sprite_command create "$SPRITE_NAME"
  fi
fi

echo "Uploading Harness Hive to $SPRITE_NAME:$REMOTE_DIR"
sprite_command file push \
  --sprite "$SPRITE_NAME" \
  --recursive \
  --parents \
  "$REPO_ROOT/agents" \
  "$REPO_ROOT/docs" \
  "$REPO_ROOT/examples" \
  "$REPO_ROOT/scripts" \
  "$REPO_ROOT/skills" \
  "$REPO_ROOT/.gitignore" \
  "$REPO_ROOT/LICENSE" \
  "$REPO_ROOT/NOTICE" \
  "$REPO_ROOT/README.md" \
  "$REPO_ROOT/THIRD-PARTY-LICENSES" \
  "$REPO_ROOT/setup.sh" \
  "$REMOTE_DIR/"

echo "Installing Kiro CLI and Harness Hive dependencies inside the Sprite"
sprite_command exec \
  --sprite "$SPRITE_NAME" \
  --dir "$REMOTE_DIR" \
  -- bash scripts/bootstrap-kiro-in-sprite.sh

echo "Kiro Harness Hive is ready in Sprite $SPRITE_NAME"
echo "Remote directory: $REMOTE_DIR"

if [[ "$LAUNCH" == false ]]; then
  echo "Launch it with:"
  printf '  sprite'
  if [[ -n "$SPRITES_ORG" ]]; then
    printf ' --org %q' "$SPRITES_ORG"
  fi
  printf ' exec --sprite %q --tty --dir %q -- kiro-cli --agent %q\n' "$SPRITE_NAME" "$REMOTE_DIR" "$AGENT"
  exit 0
fi

echo "Launching interactive Kiro. Complete device-flow login if prompted."
if [[ -n "$SPRITES_ORG" ]]; then
  exec sprite --org "$SPRITES_ORG" exec \
    --sprite "$SPRITE_NAME" \
    --tty \
    --dir "$REMOTE_DIR" \
    -- kiro-cli --agent "$AGENT"
else
  exec sprite exec \
    --sprite "$SPRITE_NAME" \
    --tty \
    --dir "$REMOTE_DIR" \
    -- kiro-cli --agent "$AGENT"
fi
