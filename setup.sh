#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🐝 Setting up Kiro Harness Hive..."
echo ""

# Verify kiro-cli is installed
if ! command -v kiro-cli &> /dev/null; then
  echo "ERROR: kiro-cli not found. Install it first:"
  echo "  curl -fsSL https://cli.kiro.dev/install | bash"
  exit 1
fi

# Create .kiro directories
mkdir -p .kiro/skills/agent-harness/references
mkdir -p .kiro/skills/pptx-building
mkdir -p .kiro/skills/web-testing
mkdir -p .kiro/agents
mkdir -p .kiro/data/ppt-builder/{tasks,evolution}
mkdir -p .kiro/data/webapp-dev/{tasks,evolution}

# Install core skill: agent-harness
cp "$SCRIPT_DIR/skill/SKILL.md" .kiro/skills/agent-harness/SKILL.md
cp "$SCRIPT_DIR/skill/references/agent-schema.md" .kiro/skills/agent-harness/references/agent-schema.md
cp "$SCRIPT_DIR/skill/references/evolution-patterns.md" .kiro/skills/agent-harness/references/evolution-patterns.md

# Install domain skills
cp "$SCRIPT_DIR/skills/pptx-building/SKILL.md" .kiro/skills/pptx-building/SKILL.md
cp "$SCRIPT_DIR/skills/web-testing/SKILL.md" .kiro/skills/web-testing/SKILL.md

# Install pre-built agent configs
cp "$SCRIPT_DIR/agents/"*.json .kiro/agents/

# Seed evolution files so agents can append from round 1
echo '{"version":1,"entries":[]}' > .kiro/data/ppt-builder/evolution/experience-log.json
echo '# Agent Lessons Learned' > .kiro/data/ppt-builder/evolution/lessons.md
echo '{"version":1,"entries":[]}' > .kiro/data/webapp-dev/evolution/experience-log.json
echo '# Agent Lessons Learned' > .kiro/data/webapp-dev/evolution/lessons.md

echo "✅ Setup complete!"
echo ""
echo "Installed:"
echo "  Skills: agent-harness, pptx-building, web-testing"
echo "  Agents: ppt-orchestrator, webapp-orchestrator (+ 6 subagents)"
echo ""
echo "Try it now (~2 minutes):"
echo "  kiro-cli --agent ppt-orchestrator"
echo ""
echo "Then type a task like:"
echo '  "Create a 5-slide pitch deck about cloud migration benefits"'
