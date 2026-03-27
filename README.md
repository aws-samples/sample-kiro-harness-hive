# Kiro Harness Hive — Multi-Agent Orchestration with Kiro CLI

Build custom AI agents that plan, execute, evaluate, and self-improve using Kiro CLI. This repository contains the **agent-harness skill** (a framework for multi-agent orchestration), two **ready-to-run example agents** (PPT Builder and Web App Dev), and documentation on how to build your own.

## Architecture

```
┌──────────────┐     ┌──────────────────────────────────────────┐
│  You (User)  │────▶│  Kiro CLI + Agent Configs + Skills        │
└──────────────┘     └──────────────────┬───────────────────────┘
                                        │
                     ┌──────────────────▼───────────────────────┐
                     │           ORCHESTRATOR                    │
                     │  Coordinates the loop:                   │
                     │                                          │
                     │  ┌────────┐  ┌────────┐  ┌───────────┐  │
                     │  │PLANNER │─▶│WORKER  │─▶│EVALUATOR  │  │
                     │  │        │  │        │  │           │  │
                     │  │Outline │  │Produce │  │Score 1-10 │  │
                     │  │+ Plan  │  │Output  │  │per rubric │  │
                     │  └────────┘  └────────┘  └─────┬─────┘  │
                     │                                │        │
                     │         ◀── FAIL? Loop ────────┘        │
                     │         ──▶ PASS? Evolve + Done         │
                     └─────────────────────────────────────────┘
```

The plan→execute→evaluate loop runs until the evaluator's score meets the threshold (or max iterations). After each task, the agent evolves — recording lessons that improve future runs.

## Prerequisites

- **Kiro CLI** installed: `curl -fsSL https://cli.kiro.dev/install | bash`
- **Node.js v18+** and **npm**: [nodejs.org](https://nodejs.org/) (required for `npx skills add`)
- **A Kiro account** — sign up at [kiro.dev](https://kiro.dev) (free tier available)

> **No AWS account or Amazon Bedrock access needed.** Kiro handles model inference through your Kiro subscription. See [kiro.dev/pricing](https://kiro.dev/pricing/) for plans and rates.

## Quickstart (~5 minutes)

### Step 1: Clone the repository

```bash
git clone https://github.com/aws-samples/sample-kiro-harness-hive.git
cd sample-kiro-harness-hive
```

### Step 2: Run setup

```bash
bash setup.sh
```

Expected output:

```
🐝 Setting up Kiro Harness Hive...

📦 Installing skills from registry (requires internet)...

✅ Setup complete!

Installed:
  Skills: agent-harness (local), pptx, webapp-testing, web-design-guidelines (registry)
  Agents: ppt-orchestrator, webapp-orchestrator (+ 6 subagents)

Try it now (~2 minutes):
  kiro-cli --agent ppt-orchestrator
```

> **WARNING**: If you see `ERROR: kiro-cli not found`, install it first with `curl -fsSL https://cli.kiro.dev/install | bash` and restart your terminal.

> **WARNING**: If you see `ERROR: Node.js and npm are required`, install Node.js v18+ from [nodejs.org](https://nodejs.org/).

> **NOTE**: The `.kiro/` directory contains runtime configs (agent configs, skills). Task outputs go to `ppt/` and `webapp/` in the working directory. Both are already in `.gitignore` — you don't need to commit them.

### Step 3: Launch the PPT Builder agent

```bash
kiro-cli --agent ppt-orchestrator
```

Expected output:

```
🐝 PPT Builder Orchestrator ready. Describe the presentation you want and
I'll coordinate the plan→execute→evaluate loop to build it.
```

### Step 4: Give it a task

Type this prompt:

> Create a 5-slide pitch deck about the benefits of cloud migration for a CTO audience.

### Step 5: Watch the plan→execute→evaluate loop

The orchestrator will:

1. Create a task directory and write `goal.md`
2. Spawn the **planner** — designs the slide outline → writes `plan.md`
3. Spawn the **worker** — generates slide content → writes to `work/`
4. Spawn the **evaluator** — scores quality against the rubric → writes `eval.md`
5. If the score is below 8/10, loop back to step 2 with feedback
6. Present the final slides when done

Expected result: a complete slide deck in `ppt/tasks/` with structured markdown slides.

🎉 **That's the aha moment.** You just ran a multi-agent system with automated quality evaluation.

### Step 6: Verify it works

```bash
ls ppt/tasks/
```

You should see a task directory (e.g., `cloud-migration-a1b2c3d4/`) containing `goal.md`, `plan.md`, `work/`, and `eval.md`.

## What Just Happened?

The orchestrator coordinated three specialized subagents through a structured loop:

- The **planner** designed the slide structure (it knows presentation best practices from the `pptx` skill, installed from the [skills.sh](https://skills.sh) registry)
- The **worker** generated the actual content (following the plan and the skill's formatting rules)
- The **evaluator** scored the output against a rubric and provided specific feedback
- If the score was below threshold, the loop ran again with the evaluator's feedback

Each agent has scoped permissions — the worker can only write files, the evaluator can only read and score, and the orchestrator has no domain tools (it can only coordinate). This is the **least privilege** principle in action.

For a deeper explanation of these concepts, see [docs/concepts.md](docs/concepts.md).

## Try the Web App Dev Agent

```bash
kiro-cli --agent webapp-orchestrator
```

Then type:

> Scaffold a todo list web app with add, complete, and delete functionality. Vanilla JS, responsive, accessible.

The webapp orchestrator uses the same plan→execute→evaluate pattern but with web development skills (`webapp-testing` and `web-design-guidelines` from the [skills.sh](https://skills.sh) registry). The evaluator checks HTML semantics, CSS responsiveness, JS quality, and WCAG accessibility.

## Examples

Both examples offer two paths:

- **Path A: Experience It Now** (~5 min) — Run the pre-built agent immediately, see results, then understand how it works
- **Path B: Build It Yourself** (~15 min) — Ask Kiro to scaffold the agent from scratch using the agent-harness skill

| Example | What it builds | Agent command |
|---------|---------------|---------------|
| [PPT Builder](examples/ppt-builder.md) | Presentation slide decks | `kiro-cli --agent ppt-orchestrator` |
| [Web App Dev](examples/web-app-dev.md) | HTML/CSS/JS web applications | `kiro-cli --agent webapp-orchestrator` |

## Build Your Own Agent

Apply the harness pattern to any domain — report generation, code review, data analysis, or anything with a plan→produce→review workflow.

→ [docs/create-your-own.md](docs/create-your-own.md)

## Documentation

| Document | What it covers |
|----------|---------------|
| [Concepts](docs/concepts.md) | Custom agents, skills, subagents, orchestrator pattern, evolution |
| [Architecture](docs/architecture.md) | Detailed diagrams of orchestrator flow, task lifecycle, evolution loop |
| [Create Your Own](docs/create-your-own.md) | Step-by-step guide to building a custom agent harness |

## How It Works

### The Agent Harness Skill

The skill (`skills/agent-harness/SKILL.md`) is a structured knowledge artifact that teaches Kiro CLI how to:
- Scaffold multi-agent systems with an orchestrator pattern
- Create task directories with goal, plan, work, and eval files
- Run plan→execute→evaluate loops with rubric-based scoring
- Evolve agents through experience logging and lesson curation

### What's in the Box

| Component | Location | Purpose |
|-----------|----------|---------|
| Agent-harness skill | `skills/agent-harness/` | Core framework — teaches Kiro how to build agents |
| PPTX skill | Installed via `npx skills add` | Presentation creation and editing (from [anthropics/skills](https://github.com/anthropics/skills)) |
| Webapp-testing skill | Installed via `npx skills add` | Browser testing and automation (from [anthropics/skills](https://github.com/anthropics/skills)) |
| Web-design-guidelines skill | Installed via `npx skills add` | UI design and accessibility audit (from [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills)) |
| Agent configs | `agents/` | 8 pre-built configs (2 orchestrators + 6 subagents) |
| Setup script | `setup.sh` | One-command install of all skills and agents |

## Clean Up

This sample runs locally via Kiro CLI. No AWS infrastructure is deployed.

1. **Stop Kiro CLI**: Type `/quit` or press `Ctrl+C`

2. **Remove generated data** (task outputs and agent configs):

   ```bash
   rm -rf .kiro/agents/ppt-*.json .kiro/agents/webapp-*.json
   rm -rf .kiro/skills/agent-harness .kiro/skills/pptx .kiro/skills/webapp-testing .kiro/skills/web-design-guidelines
   rm -rf ppt webapp
   ```

3. **Delete the cloned repository** (optional):

   ```bash
   cd ..
   rm -rf sample-kiro-harness-hive
   ```

## Troubleshooting

**`kiro-cli` not found**
Install it with `curl -fsSL https://cli.kiro.dev/install | bash` and restart your terminal.

**Agent fails to start / "agent not found"**
Run `bash setup.sh` first — it copies agent configs to `.kiro/agents/`. Verify with `kiro-cli agent list`.

**Loop hangs or produces errors**
Check your Kiro subscription has available credits at [kiro.dev](https://kiro.dev). If the agent times out mid-loop, re-run the same command — the orchestrator reads existing task state and resumes.

**Empty task directory after run**
The orchestrator creates task directories in `./{domain}/tasks/`. If the directory is empty, the planner subagent may have failed. Check the Kiro CLI output for error messages. Common cause: the skill files weren't installed (re-run `bash setup.sh`).

## Cost

- **Kiro CLI usage** consumes credits from your Kiro subscription
- See [kiro.dev/pricing](https://kiro.dev/pricing/) for current plans and rates
- **No AWS infrastructure deployed** — no additional AWS charges
- Estimated credit usage per example run: a few prompts (plan + execute + evaluate per iteration)

## Security

- No credentials are stored in this repository
- All example configs use placeholder values
- Agent file writes are scoped to the workdir via `toolsSettings`
- The orchestrator has no domain-specific tools (least privilege)
- The evaluator has no shell access (read/write only)
- See `skills/agent-harness/SKILL.md` § Subagent Design → Key Principles for the full security model

## License

This library is licensed under the MIT-0 License. See the [LICENSE](LICENSE) file.
