# Kiro Agent JSON Schema Reference

## File Location

Agent configs live at `.kiro/agents/{name}.json`.

## Valid Fields

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `name` | string | yes | Agent identifier (used in subagent calls) |
| `description` | string | yes | What the agent does |
| `prompt` | string | yes | System prompt for the agent |
| `mcpServers` | object | no | MCP server connections |
| `tools` | string[] | yes | Available tools or capability tags (use `["*"]` for all) |
| `excludedTools` | string[] | no | Tools excluded from a broader `tools` selection |
| `toolAliases` | object | no | Tool name aliases |
| `allowedTools` | string[] | no | Auto-approved tools (no confirmation prompt) |
| `resources` | string[] | no | Skill references (`skill://.kiro/skills/{name}/SKILL.md`) |
| `hooks` | object | no | Agent-specific hooks |
| `permissions` | object | no | CLI 3.0 capability-based allow, ask, and deny rules |
| `toolsSettings` | object | no | MCP tool settings and subagent configuration; legacy shell/file rules remain accepted |
| `includeMcpJson` | boolean | no | Include workspace MCP config |
| `includePowers` | boolean | no | Include IDE-installed powers |
| `useLegacyMcpJson` | boolean | no | Use legacy MCP format |
| `model` | string | no | Model override |
| `keyboardShortcut` | string | no | Keyboard shortcut to invoke |
| `welcomeMessage` | string | no | Displayed when agent starts |

Any field not in this list causes a JSON validation error.

## Tool Names (CLI 3.0 / IDE 1.0)

| Tool tag | What it does |
|----------|-------------|
| `read` | Read, list, search, and inspect files |
| `write` | Write and edit files |
| `shell` | Execute shell commands |
| `subagent` | Spawn subagents |
| `web` | Fetch and search the web |
| `@builtin` | All built-in tools |

MCP tools: `@server-name/tool-name`

Legacy built-in names such as `fs_read`, `fs_write`, and `fs_list` remain accepted. Prefer the capability tags in new configs.

## permissions

Use `permissions` for shell and filesystem scope in CLI 3.0 / IDE 1.0:

```json
{
  "permissions": {
    "rules": [
      {"capability": "fs_write", "match": ["output/**"], "effect": "allow"},
      {"capability": "shell", "match": ["npm *", "python3 *"], "effect": "allow"},
      {"capability": "shell", "match": ["rm -rf *", "git push *"], "effect": "deny"}
    ]
  }
}
```

Valid effects are `allow`, `ask`, and `deny`. Keep `toolsSettings.subagent` for subagent availability and trust:

### subagent
```json
{
  "subagent": {
    "trustedAgents": ["planner", "worker", "evaluator", "default"]
  }
}
```

Include `"default"` to trust the Kiro default agent.

## tools vs allowedTools

- `tools`: which tools are available. Each requires manual approval unless also in `allowedTools`.
- `allowedTools`: auto-approved (no y/n prompt).
- For hands-free operation, list the same tools in both.

## Hooks Schema

```json
{
  "hook-id": {
    "name": "Hook Name",
    "description": "What it does",
    "version": "1",
    "when": {
      "type": "agentStop | preToolUse | postToolUse | fileEdited | ...",
      "toolTypes": ["write"],
      "patterns": ["*.ts"]
    },
    "then": {
      "type": "askAgent | runCommand",
      "prompt": "...",
      "command": "..."
    }
  }
}
```

## Common Pitfalls

1. IDE tool names (`readFile`, `fsWrite`, `executeBash`) don't work in CLI — use `fs_read`, `fs_write`, `shell`.
2. `tools: ["*"]` without `allowedTools` — every call requires manual approval.
3. Missing `"default"` in `trustedAgents` — default agent prompts for approval.
4. Using legacy `toolsSettings` shell/write restrictions in a new CLI 3.0 config — use `permissions.rules`.
5. Prompt-level restrictions are soft guardrails — use `permissions` for enforcement.
