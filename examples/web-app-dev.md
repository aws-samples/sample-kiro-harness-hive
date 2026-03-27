# Example: Web App Dev Agent

Build a multi-agent system that scaffolds web applications through a plan→execute→evaluate loop. The planner designs the app architecture, the worker generates HTML/CSS/JS code, and the evaluator checks code quality and accessibility.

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

### Step 2: Launch the Web App orchestrator

```bash
kiro-cli --agent webapp-orchestrator
```

Expected output:

```
🐝 Web App Dev Orchestrator ready. Describe the web app you want and
I'll coordinate the plan→execute→evaluate loop to build it.
```

### Step 3: Give it a task

Type:

> Scaffold a todo list web app with add, complete, and delete functionality. It should be responsive and accessible, using vanilla JS only. No frameworks.

### Step 4: Watch the loop run

The orchestrator will:

1. Create a task directory and write `goal.md` with acceptance criteria and a rubric
2. Spawn **webapp-planner** → designs the component structure, writes `plan.md`
3. Spawn **webapp-worker** → generates HTML/CSS/JS code into `work/`
4. Spawn **webapp-evaluator** → reviews code quality and accessibility, writes `eval.md`
5. If score < 8: loop back with evaluator feedback (e.g., "missing ARIA labels")
6. If score >= 8: present the final output

*Estimated time: 2-4 minutes depending on iteration count.*

### Step 5: Explore the output

```bash
ls webapp/tasks/*/work/
```

You should see files like `index.html`, `styles.css`, and `app.js`. Open `index.html` in a browser to see the working app.

Check the evaluation:

```bash
cat webapp/tasks/*/eval.md
```

### Step 6: Iterate (optional)

Still in the same session, type:

> Add a filter feature so users can view all, active, or completed todos. Also add localStorage persistence.

The orchestrator re-enters the loop with your feedback as context.

### What Just Happened

You ran a 4-agent system:

| Agent | Role | What it did |
|-------|------|-------------|
| `webapp-orchestrator` | Coordinator | Created the task, managed the loop, ran evolution |
| `webapp-planner` | Planner | Designed the component architecture |
| `webapp-worker` | Worker | Generated HTML/CSS/JS code |
| `webapp-evaluator` | Evaluator | Scored code quality, accessibility, responsiveness |

The evaluator used the `webapp-testing` skill's checklists (from [anthropics/skills](https://github.com/anthropics/skills)) and the `web-design-guidelines` skill (from [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills)) to validate HTML semantics, CSS responsiveness, JS quality, and WCAG 2.1 AA accessibility. See [docs/concepts.md](../docs/concepts.md) for a deeper explanation.

---

## Path B: Build It Yourself (~15 minutes)

Build the same agent system from scratch by asking Kiro to scaffold it.

### Step 1: Start Kiro CLI

```bash
kiro-cli chat
```

### Step 2: Ask Kiro to scaffold the agent

Type:

> I want to build a Web App Dev agent using the agent-harness skill. The agent should scaffold web applications from a feature description. The planner designs the app architecture and component breakdown, the worker generates HTML/CSS/JS code, and the evaluator checks code quality, accessibility, and responsiveness. Scaffold the full agent harness for me.

### What Kiro generates

Kiro reads the agent-harness skill and creates:

- **Orchestrator config** (`webapp-orchestrator.json`) — coordinates the loop
- **Planner subagent config** (`webapp-planner.json`) — designs component architecture
- **Worker subagent config** (`webapp-worker.json`) — generates code
- **Evaluator subagent config** (`webapp-evaluator.json`) — scores quality and accessibility
- **Domain skills** — `webapp-testing` and `web-design-guidelines` are installed from the registry by `setup.sh`
- **Workdir structure** at `webapp/`

### Step 3: Run a task

Switch to the webapp orchestrator agent, then type:

> Scaffold a todo list web app with add, complete, and delete functionality. Vanilla JS, responsive, accessible.

Watch the loop run. The orchestrator will present the final output when done.

### Step 4: Open the result

Find the generated files:

```bash
ls webapp/tasks/*/work/
```

Open `index.html` in your browser to see the working todo app.

---

## Reference Output (Illustration Only)

> The following shows what good generated output looks like. Your actual output will vary.

### Reference: Task Goal

```markdown
## Goal
Scaffold a simple todo list web application with add, complete, and delete
functionality. Responsive and accessible, using vanilla JS only.

## Acceptance Criteria
- Single HTML file with linked CSS and JS
- Add todo: text input + button, enter key support
- Complete todo: click to toggle strikethrough
- Delete todo: remove button per item
- Responsive layout (works on mobile and desktop)
- Keyboard accessible (tab navigation, enter to add)
- WCAG 2.1 AA compliant

## Evaluation Rubric
| Dimension | Weight | What to check |
|-----------|--------|---------------|
| Functionality | 0.30 | Add, complete, delete all work correctly |
| Code Quality | 0.25 | Clean structure, no globals, semantic HTML |
| Accessibility | 0.25 | Keyboard nav, ARIA labels, contrast, focus indicators |
| Responsiveness | 0.20 | Usable on 320px–1440px viewports |

## Settings
- pass_threshold: 8
- max_iterations: 5
```

### Reference: Sample Evaluation

```markdown
# Evaluation — Round 1

| Dimension | Weight | Score | Justification |
|-----------|--------|-------|---------------|
| Functionality | 0.30 | 8 | Add, complete, delete work. Enter key triggers add. |
| Code Quality | 0.25 | 7 | Good structure but two functions need extraction. |
| Accessibility | 0.25 | 6 | Missing ARIA labels on delete buttons. No live region. |
| Responsiveness | 0.20 | 9 | Layout adapts well across breakpoints. |

**Overall Score**: 7.4 (weighted average)
**Verdict**: FAIL (threshold: 8)

**Feedback**:
- Add `aria-label="Delete {todo text}"` to each delete button
- Add `aria-live="polite"` region for screen reader announcements
- Extract render and event binding into named functions
```

### Reference: Directory Structure After Run

```
webapp/
├── tasks/
│   └── todo-app-b4e8c1a2/
│       ├── goal.md
│       ├── plan.md
│       ├── work/
│       │   ├── index.html
│       │   ├── styles.css
│       │   └── app.js
│       ├── eval.md
│       ├── iterations.json
│       ├── history/
│       │   ├── round-1/
│       │   └── round-2/
│       └── context/
└── evolution/
    ├── experience-log.json
    └── lessons.md
```
