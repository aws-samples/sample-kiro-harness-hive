# Concepts

Key terminology and patterns used in the Kiro Harness Hive. Read this before diving into the examples if you're new to Kiro's agent system.

## Harness Generation

The core value of this repository is the **agent-harness skill** — a structured
knowledge artifact that teaches Kiro CLI how to generate multi-agent harnesses
for any domain. When you describe your use case to Kiro, the skill guides it to:

1. Create an orchestrator with the plan→execute→evaluate loop
2. Create dedicated subagents (planner, worker, evaluator) with scoped permissions
3. Wire domain-specific skills to the right subagent roles
4. Set up task directories, evolution, and rubric-based evaluation

The PPT Builder and Web App Dev in this repo are examples of what the skill generates.

## Custom Agents

A custom agent is a Kiro CLI agent with its own configuration file (`.kiro/agents/{name}.json`). Unlike the default agent, a custom agent has:

- A **focused system prompt** that defines its role and rules
- **Scoped tool access** — only the tools it needs
- **Skill references** — domain knowledge loaded automatically
- **Tool settings** — file write paths, shell restrictions, trusted subagents

You launch a custom agent with:

```bash
kiro-cli --agent agent-name
```

Agent configs are JSON files. See `skills/agent-harness/references/agent-schema.md` for the full schema.

## Skills

A skill is a markdown file at `.kiro/skills/{name}/SKILL.md` that teaches an agent domain-specific knowledge. Skills are:

- **Loaded automatically** when referenced in an agent's `resources` field
- **Declarative** — they describe rules and patterns, not executable code
- **Composable** — an agent can reference multiple skills

Example: the `pptx` skill (from [anthropics/skills](https://github.com/anthropics/skills)) teaches agents how to structure slides, use the What/So What/Now What framework, and enforce a 50-word-per-slide limit.

Skills are installed by placing files in `.kiro/skills/`. There is no `kiro skill install` command — it's file-based.

## Subagents

A subagent is a custom agent spawned by another agent (the orchestrator) to perform a specific task. Subagents:

- Have their own config, prompt, and tool access
- Run in isolation — they can only read/write to their scoped paths
- Communicate through files (not inline in prompts)
- Are listed in the orchestrator's `trustedAgents` setting

The orchestrator spawns subagents using the `subagent` tool and passes them a task description that includes the file paths to read and write.

## The Orchestrator Pattern

The orchestrator is the "major agent" that coordinates work without doing domain work itself. Key rules:

- **No domain tools**: The orchestrator has `subagent`, `fs_read`, `fs_write`, `fs_list`, and `shell` — but NOT the domain-specific tools (no API access, no code generation)
- **Hard prohibitions**: The prompt explicitly says "You MUST delegate ALL research to {planner}. NEVER write to plan.md yourself."
- **Verify before chain**: After each subagent completes, the orchestrator checks that the expected output file exists before spawning the next subagent

This separation prevents the orchestrator from bypassing subagents and doing everything itself.

## Plan → Execute → Evaluate Loop

The core execution pattern:

```
1. PLAN    — Planner subagent reads the goal, writes plan.md
2. EXECUTE — Worker subagent reads the plan, produces artifacts in work/
3. EVALUATE — Evaluator subagent scores output against the rubric, writes eval.md
4. LOOP    — If score < threshold: feed eval back, re-plan. If pass: done.
```

Each iteration is archived in `history/round-{N}/` so you can see what changed between rounds. The evaluator scores each rubric dimension 1-10 and computes a weighted average.

## Plan Adherence & Regression Detection

The evaluator performs three checks beyond dimension scoring:

1. **Plan Adherence** — reads plan.md, extracts every numbered step, and verifies corresponding output exists in work/. Missing steps with no documented skip reason are flagged.
2. **Verification Checklist** — on rounds > 1, the planner includes a checklist of prior-round fixes in plan.md. The evaluator evaluates every checklist item and reports pass/fail per item.
3. **Regression Detection** — on rounds > 1, the evaluator scans history/round-{1..N-1}/eval.md and changelog.md to build a cumulative fixes list. It verifies each prior fix is still present. If a fix was applied and then lost, it's flagged with `[REGRESSION]` and scored more harshly than a first-time miss.

The verdict uses **per-dimension threshold** scoring: a task PASSES only when EVERY dimension scores >= the threshold. The weighted average is informational only — a single weak dimension fails the entire evaluation even if the average is high.

## Task Directories

Every task gets its own directory with a standard structure:

```
tasks/{task-id}/
├── goal.md          # What to achieve + evaluation rubric
├── plan.md          # Current plan (from planner)
├── work/            # Output artifacts (from worker)
├── eval.md          # Scores and feedback (from evaluator)
├── iterations.json  # Loop history with scores per round
├── history/         # Archived rounds (round-1/, round-2/, ...)
└── context/         # Shared context (prev-eval.md, cross-agent data)
```

File-based communication keeps each agent's context clean and creates an audit trail. The orchestrator coordinates which files each subagent reads and writes.

## Evolution

After each task completes, the orchestrator runs an evolution step:

1. **Log**: Append task results to `evolution/experience-log.json`
2. **Curate**: Update `evolution/lessons.md` with actionable lessons ("Do X when Y" format)
3. **Apply**: On future tasks, the planner reads `lessons.md` before planning

Over time, this means:
- First-pass quality improves (fewer loop iterations needed)
- Common mistakes are avoided automatically
- If the same skill gap appears 3+ times, the system proposes a skill update

The lessons file stays under 200 lines — old, low-impact lessons are retired to keep it focused.
