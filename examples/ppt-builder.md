# Example: PPT Builder Agent

Build a multi-agent system that generates presentation slide decks through a plan→execute→evaluate loop. The planner outlines slide structure, the worker generates content, and the evaluator scores presentation quality.

## Two Paths

| Path | Time | What you do |
|------|------|-------------|
| **A: Experience It Now** (recommended) | ~5 min | Run the pre-built agent, see results, understand after |
| **B: Build It Yourself** | ~15 min | Ask Kiro to scaffold the agent from scratch |

---

## Path A: Experience It Now (~5 minutes)

### Step 1: Run setup (if not already done)

```bash
bash setup.sh
```

### Step 2: Launch the PPT orchestrator

```bash
kiro-cli --agent ppt-orchestrator
```

Expected output:

```
🐝 PPT Builder Orchestrator ready. Describe the presentation you want and
I'll coordinate the plan→execute→evaluate loop to build it.
```

### Step 3: Give it a task

Type:

> Create a 10-slide quarterly business review presentation covering Q4 highlights, key challenges faced, and Q1 outlook with strategic priorities.

### Step 4: Watch the loop run

The orchestrator will:

1. Create a task directory and write `goal.md` with acceptance criteria and a rubric
2. Spawn **ppt-planner** → reads the goal, writes `plan.md` with the slide outline
3. Spawn **ppt-worker** → reads the plan, writes slide content to `work/slides.md`
4. Spawn **ppt-evaluator** → scores the output against the rubric, writes `eval.md`
5. If score < 8: loop back with evaluator feedback
6. If score >= 8: present the final output

*Estimated time: 2-4 minutes depending on iteration count.*

### Step 5: Explore the output

```bash
ls .kiro/data/ppt-builder/tasks/
```

Pick the task directory and explore:

```bash
cat .kiro/data/ppt-builder/tasks/*/eval.md
```

You'll see per-dimension scores, a weighted average, and a PASS/FAIL verdict.

### Step 6: Iterate (optional)

Still in the same Kiro CLI session, type:

> The Q1 outlook section needs more specific metrics. Add projected revenue targets and headcount plans.

The orchestrator treats this as a refinement — it writes your feedback to `context/prev-eval.md` and re-enters the loop.

### What Just Happened

You ran a 4-agent system:

| Agent | Role | What it did |
|-------|------|-------------|
| `ppt-orchestrator` | Coordinator | Created the task, managed the loop, ran evolution |
| `ppt-planner` | Planner | Designed the slide outline using the pptx-building skill |
| `ppt-worker` | Worker | Generated slide content in structured markdown |
| `ppt-evaluator` | Evaluator | Scored quality against the rubric, provided feedback |

The agents communicated through files in the task directory — not inline in prompts. Each agent had scoped permissions (the worker can only write files, the evaluator can only read and score). See [docs/concepts.md](../docs/concepts.md) for a deeper explanation.

---

## Path B: Build It Yourself (~15 minutes)

Build the same agent system from scratch by asking Kiro to scaffold it using the agent-harness skill.

### Step 1: Start Kiro CLI

```bash
kiro-cli chat
```

### Step 2: Ask Kiro to scaffold the agent

Type:

> I want to build a PPT Builder agent using the agent-harness skill. The agent should generate presentation slide decks from a topic description. It needs a planner that outlines the slide structure, a worker that generates slide content in markdown format, and an evaluator that scores presentation quality. Scaffold the full agent harness for me.

### What Kiro generates

Kiro reads the agent-harness skill and creates:

- **Orchestrator config** (`ppt-orchestrator.json`) — coordinates the loop
- **Planner subagent config** (`ppt-planner.json`) — designs slide structure
- **Worker subagent config** (`ppt-worker.json`) — generates slide content
- **Evaluator subagent config** (`ppt-evaluator.json`) — scores output quality
- **Domain skill** (`.kiro/skills/ppt-building/SKILL.md`) — presentation best practices
- **Workdir structure** at `.kiro/data/ppt-builder/`

> **NOTE**: The generated configs may differ from the pre-built ones in `agents/`. Both approaches produce working agent systems.

### Step 3: Run a task

Switch to the PPT orchestrator agent, then type:

> Create a 10-slide quarterly business review presentation covering Q4 highlights, key challenges faced, and Q1 outlook with strategic priorities.

Watch the plan→execute→evaluate loop run. The orchestrator will present the final output when done.

### Step 4: Compare with Path A

If you ran Path A first, compare the generated configs with the pre-built ones in `agents/`. The structure should be similar — the agent-harness skill guides Kiro to produce the same orchestrator pattern.

---

## Reference Output (Illustration Only)

> The following shows what good generated output looks like. Your actual output will vary.

### Reference: Task Goal

```markdown
## Goal
Create a 10-slide quarterly business review presentation covering Q4 highlights,
key challenges faced, and Q1 outlook with strategic priorities.

## Acceptance Criteria
- Exactly 10 slides (title + 8 content + summary)
- Each content slide follows the What/So What/Now What framework
- Q4 highlights, challenges, and Q1 outlook each get dedicated slides
- Summary slide with top 3 action items

## Evaluation Rubric
| Dimension | Weight | What to check |
|-----------|--------|---------------|
| Structure | 0.25 | 10 slides, logical flow, clear section breaks |
| Content Quality | 0.30 | Each slide has one key message, no filler |
| Format Compliance | 0.20 | What/So What/Now What used, max 50 words per slide |
| Actionability | 0.25 | Summary has specific next steps, Q1 priorities are concrete |

## Settings
- pass_threshold: 8
- max_iterations: 5
```

### Reference: Sample Evaluation

```markdown
# Evaluation — Round 2

| Dimension | Weight | Score | Justification |
|-----------|--------|-------|---------------|
| Structure | 0.25 | 9 | All 10 slides present with logical flow. |
| Content Quality | 0.30 | 8 | Key messages focused. Slide 6 slightly generic. |
| Format Compliance | 0.20 | 9 | What/So What/Now What used consistently. |
| Actionability | 0.25 | 7 | Good action items but Q1 priorities need dates. |

**Overall Score**: 8.2 (weighted average)
**Verdict**: PASS (threshold: 8)
```

### Reference: Directory Structure After Run

```
.kiro/data/ppt-builder/
├── tasks/
│   └── qbr-slides-a3f7b2c1/
│       ├── goal.md
│       ├── plan.md
│       ├── work/
│       │   └── slides.md
│       ├── eval.md
│       ├── iterations.json
│       ├── history/
│       │   └── round-1/
│       └── context/
└── evolution/
    ├── experience-log.json
    └── lessons.md
```
