# Example: Run Kiro Harness Hive Inside a Sprite

This deployment mode runs Kiro CLI, its custom agents, task state, builds, tests, and services inside one persistent [Sprite](https://sprites.dev). Kiro's built-in file and shell tools automatically operate in the Sprite, so no Sprites MCP connection is needed.

Use this mode when you want a persistent remote harness host, an isolated development computer, or headless Kiro automation. Use the [Sprites-backed Web App Dev example](sprites-web-app-dev.md) when Kiro should stay local and create a separate Sprite per harness task.

## Prerequisites

- Install and authenticate the [Sprite CLI](https://docs.sprites.dev/quickstart/).
- Install `jq` locally.
- Have a Kiro account for interactive device-flow login, or a Kiro API key for headless operation.

## Provision and launch

From this repository, run:

```bash
scripts/kiro-in-sprite.sh --sprite kiro-harness-demo
```

The script:

1. Validates the exact Sprite name.
2. Reuses that exact Sprite or creates it when absent.
3. Uploads the Harness Hive source without copying local `.env` files, runtime task output, Kiro credentials, or `.git` history.
4. Installs Kiro CLI inside the Sprite using Kiro's official installer.
5. Runs `setup.sh` inside the Sprite.
6. Validates every bundled custom-agent configuration with `kiro-cli agent validate`.
7. Launches the local `webapp-orchestrator` through an interactive Sprite exec session.

When Kiro prompts for authentication, use the remote device flow: open the displayed URL on another device and enter its one-time code. No port forwarding is required.

To provision without immediately launching Kiro:

```bash
scripts/kiro-in-sprite.sh \
  --sprite kiro-harness-demo \
  --no-launch
```

The command prints the exact `sprite exec` invocation to use later.

## Choose the correct harness

Run `webapp-orchestrator` or `ppt-orchestrator` when Kiro itself is inside the Sprite. Their normal file and shell tools already execute on that remote computer.

Do not choose `sprites-webapp-orchestrator` unless you intentionally want nested execution: Kiro in the host Sprite creating a second task Sprite through MCP.

## Headless operation

Kiro headless mode requires `KIRO_API_KEY`. Do not write the key into the Sprite filesystem, agent JSON, task files, shell history, or this repository.

For a manual headless run, open a TTY and read the key without echo before launching Kiro:

```bash
sprite exec \
  --sprite kiro-harness-demo \
  --tty \
  --dir /workspace/kiro-harness-hive \
  -- bash -lc 'read -rsp "Kiro API key: " KIRO_API_KEY; export KIRO_API_KEY; echo; kiro-cli chat --no-interactive --agent webapp-orchestrator "Build and test a todo app"'
```

For automated runs, inject `KIRO_API_KEY` from the automation platform's secret store and use `kiro-cli chat --no-interactive`. Grant only the tool categories the selected harness needs; avoid `--trust-all-tools` when narrower permissions work.

## Persistence and credentials

The Sprite persists Kiro's device-flow login, installed dependencies, conversations, and harness task state. Treat it as a credential-bearing development machine:

- Restrict access to the Sprite and its URL.
- Do not publish Kiro configuration or authentication directories.
- Remember that a Sprite checkpoint taken after interactive login can include the stored Kiro session.
- Prefer an API key with appropriate lifetime and rotation for unattended automation.
- Run `kiro-cli logout` before handing the Sprite to another user.

## Resume

Re-run the same command with the exact name:

```bash
scripts/kiro-in-sprite.sh --sprite kiro-harness-demo
```

The script reuses the Sprite and refreshes the Harness Hive files without deleting task state. Kiro can resume its task directories and conversations from the persistent filesystem.

## Cleanup

Inspect the Sprite and copy out any required artifacts before destroying it. Then explicitly run:

```bash
sprite destroy kiro-harness-demo
```

Destruction permanently removes the Sprite's code, task history, installed tools, and stored Kiro login.
