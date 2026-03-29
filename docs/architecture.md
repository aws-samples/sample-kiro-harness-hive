# Architecture Deep Dive

> **New to Kiro agents?** Read [concepts.md](concepts.md) first for an overview of custom agents, skills, subagents, and the orchestrator pattern.

The agent-harness skill generates this architecture for any domain. The diagrams
below show the general pattern — the PPT Builder and Web App Dev examples are
specific instances of it.

## Orchestrator → Subagent Flow

```
┌─────────────────────────────────────────────────────────┐
│                    USER (Kiro CLI)                       │
│  "Build me a PPT agent" / "Create a todo app"           │
└──────────────────────┬──────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────┐
│                  ORCHESTRATOR AGENT                       │
│  • Creates task directory                                │
│  • Writes goal.md                                        │
│  • Coordinates subagents                                 │
│  • Manages loop + evolution                              │
│  • Has NO domain tools (only subagent, fs_*, shell)      │
└──────┬──────────────────┬──────────────────┬─────────────┘
       │                  │                  │
       ▼                  ▼                  ▼
┌──────────────┐  ┌──────────────┐  ┌──────────────────┐
│   PLANNER    │  │    WORKER    │  │    EVALUATOR     │
│              │  │              │  │                  │
│ • Reads goal │  │ • Reads plan │  │ • Reads goal     │
│ • Reads      │  │ • Produces   │  │   (rubric)       │
│   lessons    │  │   artifacts  │  │ • Reads work/    │
│ • Writes     │  │   in work/   │  │ • Plan Adherence │
│   plan.md    │  │ • File-only  │  │ • Regression     │
│              │  │   tools      │  │   detection      │
│ Has: fs_*    │  │ Has: fs_*    │  │ • Per-dimension  │
│              │  │              │  │   threshold      │
│              │  │              │  │ • Writes eval.md │
│              │  │              │  │ Has: fs_*        │
│              │  │              │  │ No shell, no API │
└──────────────┘  └──────────────┘  └──────────────────┘
```

## Task Directory Lifecycle

```
CREATE          PLAN            EXECUTE         EVALUATE        LOOP/EVOLVE
  │               │               │               │               │
  ▼               ▼               ▼               ▼               ▼
┌─────┐      ┌─────────┐    ┌──────────┐    ┌──────────┐    ┌──────────┐
│goal │      │goal.md  │    │goal.md   │    │goal.md   │    │goal.md   │
│.md  │      │plan.md  │    │plan.md   │    │plan.md   │    │plan.md   │
│     │      │         │    │work/     │    │work/     │    │work/     │
│     │      │         │    │  output  │    │  output  │    │  output  │
│     │      │         │    │          │    │eval.md   │    │eval.md   │
│     │      │         │    │          │    │          │    │history/  │
│     │      │         │    │          │    │          │    │  round-N/│
└─────┘      └─────────┘    └──────────┘    └──────────┘    └──────────┘
                                                               │
                                                    ┌──────────┤
                                                    │          │
                                              FAIL? │    PASS? │
                                              Loop  │   Evolve │
                                              back  │          ▼
                                              to    │   ┌────────────┐
                                              PLAN  │   │experience- │
                                                    │   │log.json    │
                                                    │   │lessons.md  │
                                                    │   └────────────┘
                                                    │
                                                    └──→ context/
                                                         prev-eval.md
                                                         (feedback for
                                                          next round)
```

## Evolution Loop

```
Task 1 completes ──→ experience-log.json ──→ lessons.md
Task 2 completes ──→ experience-log.json ──→ lessons.md (curated)
Task 3 completes ──→ experience-log.json ──→ lessons.md (merged)
       ...
Task N: planner reads lessons.md ──→ better plans from round 1
                                      ──→ fewer iterations needed
                                      ──→ higher first-pass scores
```

Over time, the agent improves because:
1. The planner reads `lessons.md` before every task — it avoids past mistakes
2. Recurring skill gaps (3+ occurrences) trigger skill update proposals
3. The lessons file stays under 200 lines — old, low-impact lessons are retired

## Key Design Principles

### Least Privilege
Each subagent gets only the tools it needs. The planner gets file access. The worker gets file tools. The evaluator gets read/write only — no shell, no API. The orchestrator has NO domain tools.

### Hard Prohibitions
Soft language ("please delegate to the planner") gets ignored by LLMs. The orchestrator prompt uses explicit prohibitions: "You MUST delegate ALL research to {planner}. You do NOT have database access. NEVER write to plan.md yourself."

### Verify Before Chain
After each subagent completes, the orchestrator verifies the expected output file exists before spawning the next subagent. This prevents cascading failures.

### File-Based Communication
All agent output goes to files in the task directory, not inline in prompts. This keeps context clean and enables history tracking.

### Plan Adherence & Regression Detection
The evaluator doesn't just score dimensions — it verifies the worker followed the plan. Every numbered step in plan.md must have corresponding output. On retries, the evaluator builds a cumulative fixes checklist from prior rounds and flags regressions (fixes that were applied then lost) with `[REGRESSION]` tags, scoring them more harshly.

### Per-Dimension Threshold
A task PASSES only when every dimension scores >= the threshold individually. The weighted average is informational only. This prevents a strong dimension from masking a weak one.

## Single Agent vs Harness Pattern

| Aspect | Single Agent | Harness (Multi-Agent) |
|--------|-------------|----------------------|
| Complexity | Simple — one prompt, one loop | More setup — orchestrator + subagents |
| Quality | Depends on single prompt quality | Iterative improvement via eval loop |
| Debugging | Hard — all in one context | Easy — each step has its own output file |
| Learning | No memory between tasks | Evolution: lessons.md improves over time |
| Scope | Good for simple, well-defined tasks | Good for complex, multi-step tasks |
| Tool access | All tools in one agent | Scoped per role (least privilege) |

Use the harness pattern when:
- The task has multiple distinct phases (research, produce, review)
- Quality matters and you want automated evaluation
- You'll run similar tasks repeatedly and want the agent to improve
- You need audit trails (history/ directory tracks every iteration)
