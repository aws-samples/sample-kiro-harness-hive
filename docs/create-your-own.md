# Create Your Own Agent

A step-by-step guide to building a custom agent harness for any domain. This guide walks you through the prompts to give Kiro CLI — the agent-harness skill handles the rest.

For the full framework reference, see [skills/agent-harness/SKILL.md](../skills/agent-harness/SKILL.md). For terminology, see [concepts.md](concepts.md).

## Prerequisites

- Kiro CLI installed and `setup.sh` run (see main [README](../README.md))
- ~15 minutes

## Step 1: Choose Your Domain

Pick a task that has these characteristics:
- Multiple distinct phases (research/plan, produce, review)
- Clear quality criteria you can score
- You'll run it more than once (so evolution adds value)

Good candidates: report generation, code scaffolding, data analysis, content creation, document review.

## Step 2: Prompt Kiro to Scaffold

Start Kiro CLI and use this template prompt (customize the bracketed parts):

> I want to build a [DOMAIN] agent using the agent-harness skill. The agent should [WHAT IT DOES] from [INPUT TYPE]. The planner [PLANNER'S JOB], the worker [WORKER'S JOB], and the evaluator [EVALUATOR'S JOB — what it scores]. Scaffold the full agent harness for me.

**Example prompts:**

- "I want to build a **code review** agent. The planner identifies files to review and creates a checklist, the worker annotates code with findings, and the evaluator scores coverage and accuracy of findings."
- "I want to build a **data analysis** agent. The planner designs the analysis approach and identifies data sources, the worker runs queries and produces charts, and the evaluator checks statistical validity and completeness."

## Step 3: What to Expect

Kiro will generate:
1. An orchestrator agent config (`.kiro/agents/{domain}-orchestrator.json`)
2. Three subagent configs (planner, worker, evaluator)
3. A domain skill (`.kiro/skills/{domain}/SKILL.md`) with best practices for your domain
4. A workdir structure (`./{domain}/`) with `tasks/` and `evolution/` directories

> **TIP**: The pre-built agents in this repo use domain skills from the [skills.sh](https://skills.sh) registry (`pptx` and `webapp-testing` from [anthropics/skills](https://github.com/anthropics/skills), `web-design-guidelines` from [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills)). Browse the registry for skills relevant to your domain, or write your own.

## Step 4: Customize the Generated Configs

### How Skills Get Wired to Roles

When the harness generator creates subagents, it maps domain skills to the right roles:

| Role | Gets skills for... | Example (Web App Dev) |
|------|--------------------|----------------------|
| Worker | Production/creation | web-design-guidelines (UI style) |
| Evaluator | Testing/validation | webapp-testing (quality checks) |
| Planner | Both (needs full picture) | Both skills |

This ensures each subagent has the domain knowledge it needs — and only what it needs. The worker knows how to build well; the evaluator knows how to test well; the planner sees both perspectives.

After Kiro scaffolds, review and tweak:

- **Orchestrator prompt**: Adjust `pass_threshold` and `max_iterations` defaults. Higher threshold = more iterations but better quality.
- **Domain skill**: Add domain-specific rules, templates, or checklists that the worker should follow.
- **Planner tools**: If your planner needs API access (database, external service), add the MCP server config to the planner's `mcpServers` field.
- **Evaluation rubric**: The orchestrator writes a default rubric per task. You can customize the default dimensions in the orchestrator prompt.

## Step 5: Install Your Agent

You can install your custom agent the same way `setup.sh` installs the example agents:

```bash
# Copy your domain skill
cp your-skill/SKILL.md .kiro/skills/your-domain/SKILL.md

# Copy agent configs
cp your-agents/*.json .kiro/agents/

# Create workdir
mkdir -p your-domain/{tasks,evolution}

# Seed evolution
echo '{"version":1,"entries":[]}' > your-domain/evolution/experience-log.json
echo '# Agent Lessons Learned' > your-domain/evolution/lessons.md
```

Or create your own `setup.sh` modeled after the one in this repo.

## Step 6: Write Your First Task Goal

Launch your orchestrator and describe what you want:

```bash
kiro-cli --agent your-domain-orchestrator
```

> [Describe the specific task you want the agent to complete. Be specific about the expected output format and quality criteria.]

The orchestrator will create a task directory, write `goal.md` with acceptance criteria and a rubric, and start the plan→execute→evaluate loop.

## Step 7: Run and Iterate

Watch the loop run. After each iteration:
- Check `eval.md` to see scores and feedback
- The orchestrator automatically loops if the score is below threshold
- Send follow-up messages to refine the output ("make the intro more concise", "add error handling to the API calls")

## Step 8: How Evolution Works

After each task completes, the orchestrator:
1. Appends to `evolution/experience-log.json` — raw history of what happened
2. Curates `evolution/lessons.md` — actionable lessons in "Do X when Y" format

On future tasks, the planner reads `lessons.md` before planning. Over time:
- First-pass quality improves (fewer iterations needed)
- Common mistakes are avoided automatically
- If the same skill gap appears 3+ times, Kiro proposes a skill update

You don't need to manage evolution manually — it happens automatically at the end of each task.
