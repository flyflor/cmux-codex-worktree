---
name: cmux-codex-worktree
description: Launch and coordinate visible child Codex TUI panes in cmux for parallel git worktree development. Use when the user asks for concurrent worktrees, cmux/cumx split panes, child Codex agents, observable sub-Codex TUI sessions, plan-mode parallel lanes, workmux-style execution, or automatic UI panes for reviewing subagent interactions.
---

# cmux Codex Worktree

Use this skill to make parallel work visible in cmux. Prefer cmux panes over hidden background agents whenever the user wants to inspect child Codex interactions.

## Default Behavior

When a task is split into concurrent lanes:

1. Define each lane's name, worktree path, branch, owned files, forbidden files, validation commands, and handoff conditions before launch.
2. Create or reuse the lane's `git worktree` using normal non-destructive git commands.
3. Launch one child Codex TUI per lane in cmux with `scripts/launch-child-codex.sh`.
4. In each child prompt, require the child to read repo rules, stay inside its owned surface, update local control files when the repo requires it, validate, and report completion.
5. Monitor children with `cmux read-screen --surface <surface> --lines <n>` and intervene with `cmux send --surface <surface> -- "<text>\n"` when a lane drifts or blocks.
6. Review child commits from the coordinator worktree. Do not merge a child lane merely because it exists.

If cmux is unavailable, say so and fall back to printing exact commands for the user to run. Do not silently use tmux unless the user asks for tmux.

## Launch Helper

Use the bundled helper from the skill directory:

```bash
scripts/launch-child-codex.sh \
  --cwd /absolute/worktree/path \
  --name lane-name \
  --prompt "lane prompt" \
  --direction right
```

The helper checks `cmux`, `codex`, and the target directory, creates a cmux terminal pane, sends the child Codex command, and prints the created `surface` and `pane`.

For a visible connectivity test, use a prompt that forbids tool use and file edits.

## Child Prompt Requirements

Every child prompt should include:

- The lane name and exact worktree path.
- Owned file globs and forbidden surfaces.
- Required repository rules and local control files to read.
- Whether edits, tests, commits, and pushes are allowed.
- Validation commands and expected handoff state.
- A clear instruction to stop and ask if the lane needs to cross its ownership boundary.

Keep prompts short enough to fit safely in a shell command. Avoid embedded single quotes when possible.

## Monitoring Commands

```bash
cmux read-screen --surface surface:2 --lines 120
cmux send --surface surface:2 -- "status update requested\n"
cmux send-key --surface surface:2 C-c
```

Use `cmux tree` or `cmux list-panes` when surface refs are unclear.

## Safety Rules

- Do not create hidden child Codex processes for work the user expects to review visually.
- Do not launch children before lane ownership is explicit.
- Do not let a child modify coordinator-only control history unless that is part of its lane.
- Do not use destructive git cleanup for child worktrees unless the user explicitly asks.
- Stop or interrupt a child pane if it drifts outside scope.
