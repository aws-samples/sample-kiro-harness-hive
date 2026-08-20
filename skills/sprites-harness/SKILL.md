---
name: sprites-harness
description: Run Kiro agent-harness build and evaluation workloads in task-scoped Sprites. Use when a harness must create or resume an isolated remote computer, write and execute code there, expose a service, share the same environment across worker and evaluator roles, checkpoint progress, or explicitly clean up the remote environment.
---

# Sprites Harness

Treat the Sprite as the authoritative workspace for generated code and runtime state. Keep only orchestration metadata, plans, manifests, evaluations, and history in the local harness task directory.

## Environment contract

Read `{task_dir}/environment.json` before using any Sprites tool. Require this shape:

```json
{
  "provider": "sprites",
  "sprite": "kiro-webapp-a1b2c3d4",
  "remote_workdir": "/workspace/kiro-harness/todo-app-a1b2c3d4",
  "service": { "name": "webapp", "port": 3000 },
  "retention": "retain"
}
```

Use the exact Sprite name and remote path from this file. Never silently select a different Sprite.

## Lifecycle

1. List Sprites using the exact configured name as the prefix.
2. Reuse an exact name match. Create the configured Sprite only when no exact match exists.
3. Retain the Sprite across every plan→execute→evaluate retry.
4. Create a checkpoint after a successful build and test round.
5. Destroy the Sprite only when the user explicitly requests cleanup and the lifecycle agent receives that request. Never infer cleanup from task completion.

Do not restore a checkpoint automatically. Restoration discards newer state and requires a separate explicit decision.

## Worker workflow

1. Read `goal.md`, `plan.md`, prior evaluation context, and `environment.json`.
2. Require `file_write`, `file_read`, and `file_list` to be registered. If any is missing or fails tool validation, stop and record a failed manifest. Never emulate a missing filesystem tool through `exec`, shell redirection, encoded payloads, or an interpreter.
3. Confirm the configured Sprite exists; ask the lifecycle agent through the orchestrator if it does not.
4. Create `remote_workdir` with `exec`, then write source files there with `file_write`. Do not make local source files the authoritative copy.
5. Use `file_read` or `file_list` to verify writes.
6. Run dependency installation, formatting, builds, and tests with `exec`, always setting `dir` to `remote_workdir` when applicable.
7. Configure the long-running process with `service_create`; do not rely on a detached shell process.
8. Start the service, inspect its status, and probe it from inside the Sprite.
9. Create a checkpoint after the build and probe succeed.
10. Write `{task_dir}/work/remote-manifest.md` locally with the Sprite name, remote path, file inventory, commands and exit codes, service name/port/URL, checkpoint ID, and any failures.

Never place access tokens, environment secrets, or OAuth material in generated source files or the manifest.

## Evaluator workflow

1. Read `goal.md`, `plan.md`, `environment.json`, and `work/remote-manifest.md`.
2. Confirm the manifest targets the exact configured Sprite and remote path.
3. Inspect the authoritative remote files with `file_list` and `file_read`.
4. Run the project's tests and independent probes with `exec` in `remote_workdir`.
5. Inspect the configured service and its logs. Test the service from inside the Sprite and use its public URL when one is returned.
6. Score only observed results. Treat an unreachable service, a missing remote file, a mismatched Sprite, or an unverified command as a failure.
7. Write all evaluation output locally to `{task_dir}/eval.md`. Do not modify the application under evaluation.

## Tool boundaries

- Orchestrator: no Sprites MCP tools.
- Planner: no Sprites MCP tools.
- Lifecycle: list/create/checkpoint and approval-gated destroy.
- Worker: remote file write/read/list, exec, services, and checkpoint creation.
- Evaluator: remote file read/list, exec, and service inspection; no Sprite creation, destruction, checkpoint restore, or application writes.

Use explicit tool names instead of granting an agent the entire Sprites MCP server. Keep `destroy_sprite` out of `allowedTools` so Kiro asks for approval.
