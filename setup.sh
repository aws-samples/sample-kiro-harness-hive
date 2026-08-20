#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🐝 Setting up Kiro Harness Hive..."
echo ""

# Verify prerequisites
if ! command -v kiro-cli &> /dev/null; then
  echo "ERROR: kiro-cli not found. Install it first:"
  echo "  curl -fsSL https://cli.kiro.dev/install | bash"
  exit 1
fi

if ! command -v node &> /dev/null || ! command -v npm &> /dev/null; then
  echo "ERROR: Node.js and npm are required (for npx skills add)."
  echo "  Install from https://nodejs.org/ (v18+ recommended)"
  exit 1
fi

# Create .kiro directories
mkdir -p .kiro/skills/agent-harness/references
mkdir -p .kiro/skills/sprites-harness
mkdir -p .kiro/agents
mkdir -p ppt/{tasks,evolution}
mkdir -p webapp/{tasks,evolution}
mkdir -p webapp-sprites/{tasks,evolution}

# Install core skill: agent-harness (ours — shipped in this repo)
cp "$SCRIPT_DIR/skills/agent-harness/SKILL.md" .kiro/skills/agent-harness/SKILL.md
cp "$SCRIPT_DIR/skills/agent-harness/references/agent-schema.md" .kiro/skills/agent-harness/references/agent-schema.md
cp "$SCRIPT_DIR/skills/agent-harness/references/evolution-patterns.md" .kiro/skills/agent-harness/references/evolution-patterns.md
cp "$SCRIPT_DIR/skills/sprites-harness/SKILL.md" .kiro/skills/sprites-harness/SKILL.md

# Install domain skills from the skills.sh registry
echo "📦 Installing skills from registry (requires internet)..."
npx skills add https://github.com/anthropics/skills --skill pptx --agent kiro-cli -y
npx skills add https://github.com/anthropics/skills --skill webapp-testing --agent kiro-cli -y
npx skills add https://github.com/vercel-labs/agent-skills --skill web-design-guidelines --agent kiro-cli -y

# Install pre-built agent configs
cp "$SCRIPT_DIR/agents/"*.json .kiro/agents/

# Seed evolution files once so repeated setup preserves accumulated experience.
for workdir in ppt webapp webapp-sprites; do
  if [[ ! -f "$workdir/evolution/experience-log.json" ]]; then
    echo '{"version":1,"entries":[]}' > "$workdir/evolution/experience-log.json"
  fi
  if [[ ! -f "$workdir/evolution/lessons.md" ]]; then
    echo '# Agent Lessons Learned' > "$workdir/evolution/lessons.md"
  fi
done

echo "✅ Setup complete!"
echo ""
echo "Installed:"
echo "  Skills: agent-harness, sprites-harness (local); pptx, webapp-testing, web-design-guidelines (registry)"
echo "  Agents: PPT, local web-app, and Sprites web-app harnesses"
echo ""
echo "Try it now (~2 minutes):"
echo "  kiro-cli --agent sprites-webapp-orchestrator"
