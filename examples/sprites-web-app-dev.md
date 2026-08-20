# Example: Build and Launch a Web App on Sprites

This harness keeps planning and orchestration local while a task-scoped [Sprite](https://sprites.dev) is the authoritative build, test, and runtime environment. The worker writes and launches the app in the Sprite; the evaluator inspects and tests that same environment.

## Prerequisites

- Complete the repository prerequisites and run `bash setup.sh`.
- Have access to a Sprites organization.
- Use a Sprites MCP deployment that exposes `file_read`, `file_write`, and `file_list` in addition to exec and service tools.

No Sprite API token is stored in this repository. Kiro connects to `https://sprites.dev/mcp` and opens the Sprites OAuth flow. On the consent screen, prefer a short-lived grant restricted to the `kiro-webapp-` name prefix and the smallest useful Sprite count.

## Run the harness

```bash
kiro-cli --agent sprites-webapp-orchestrator
```

Give it a task such as:

> Build a responsive todo application with add, complete, delete, filtering, and localStorage persistence. Use vanilla JavaScript. Build it, test it, and launch it on Sprites.

The orchestrator will:

1. Create a local task directory under `webapp-sprites/tasks/`.
2. Derive a deterministic Sprite name such as `kiro-webapp-a1b2c3d4` and record it in `environment.json`.
3. Ask the lifecycle agent to create or resume that exact Sprite.
4. Ask the planner for remote file, build, test, and service steps.
5. Ask the worker to write code into `/workspace/kiro-harness/{task-id}`, run the build and tests, and launch a supervised service on port 3000.
6. Ask the evaluator to read and test the authoritative remote files and running service.
7. Reuse the same Sprite on every retry and refinement.
8. Return the service URL and retain the Sprite by default.

The first Sprites tool call opens browser-based OAuth. In Kiro, use `/mcp` or `/tools` to diagnose authentication or confirm that the required tools are available.

## Task state

Each task includes an environment contract:

```json
{
  "provider": "sprites",
  "sprite": "kiro-webapp-a1b2c3d4",
  "remote_workdir": "/workspace/kiro-harness/todo-app-a1b2c3d4",
  "service": { "name": "webapp", "port": 3000 },
  "retention": "retain"
}
```

The generated application exists in `remote_workdir` inside that Sprite. The local `work/remote-manifest.md` records the remote files, commands and exit codes, tests, service URL, and checkpoint. Keeping a small local manifest avoids maintaining two divergent source trees.

## Role permissions

| Agent | Local responsibility | Sprites access |
|---|---|---|
| Orchestrator | Task state and loop coordination | None |
| Lifecycle | Read/write lifecycle report | List, create, checkpoint; destroy requires approval |
| Planner | `plan.md` | None |
| Worker | `remote-manifest.md` | File read/write/list, exec, services, checkpoint create |
| Evaluator | `eval.md` | File read/list, exec, service status/logs |

Only the lifecycle agent can see `destroy_sprite`, and it is deliberately absent from `allowedTools`. Kiro must prompt before it can run.

## Resume and refine

Resume with the existing task ID:

> Resume todo-app-a1b2c3d4.

The lifecycle agent checks that `kiro-webapp-a1b2c3d4` still exists and the worker/evaluator continue in its existing remote workspace.

For a refinement, give feedback in the same session. The orchestrator reuses the task and Sprite, preserving dependencies and runtime state.

## Cleanup

Sprites are retained so users can inspect the result and continue iterating. To remove one, explicitly name the task and confirm destruction:

> Clean up the Sprite for task todo-app-a1b2c3d4. I confirm that its remote files and runtime state can be permanently destroyed.

The orchestrator delegates this to the lifecycle agent. Never request cleanup with only a prefix or an ambiguous task name.

## Troubleshooting

**A Sprites tool is missing**

Run `/tools` and confirm the agent has the exact `@sprites/...` tools in its configuration. This example requires the MCP filesystem tools. The worker must stop with a failed manifest when they are absent; it must not synthesize files through `exec`.

**The worker and evaluator report different environments**

Stop the run and compare `environment.json` with `work/remote-manifest.md`. Both must contain the same exact Sprite and remote path.

**The process exits when exec finishes**

The worker must use `service_create` and `service_start` for the application. A detached shell process is not the service lifecycle contract.

**The evaluator cannot reach the app**

Check `service_get` and `service_logs`, verify the app binds `0.0.0.0` on port 3000, and run the internal health probe in the Sprite before testing the public URL.
