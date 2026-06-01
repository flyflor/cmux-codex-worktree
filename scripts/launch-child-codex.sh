#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  launch-child-codex.sh --cwd <path> --prompt <text> [--name <lane>] [--direction right|left|up|down] [--focus true|false] [--extra-codex-arg <arg> ...]

Launch a visible child Codex TUI in a new cmux pane.
USAGE
}

cwd=""
prompt=""
name="child-codex"
direction="right"
focus="false"
extra_args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --cwd)
      cwd="${2:-}"
      shift 2
      ;;
    --prompt)
      prompt="${2:-}"
      shift 2
      ;;
    --name)
      name="${2:-}"
      shift 2
      ;;
    --direction)
      direction="${2:-}"
      shift 2
      ;;
    --focus)
      focus="${2:-}"
      shift 2
      ;;
    --extra-codex-arg)
      extra_args+=("${2:-}")
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$cwd" || -z "$prompt" ]]; then
  usage >&2
  exit 2
fi

if [[ ! -d "$cwd" ]]; then
  echo "Missing cwd: $cwd" >&2
  exit 1
fi

case "$direction" in
  right|left|up|down) ;;
  *)
    echo "Invalid --direction: $direction" >&2
    exit 2
    ;;
esac

case "$focus" in
  true|false) ;;
  *)
    echo "Invalid --focus: $focus" >&2
    exit 2
    ;;
esac

command -v cmux >/dev/null || { echo "cmux not found in PATH" >&2; exit 1; }
command -v codex >/dev/null || { echo "codex not found in PATH" >&2; exit 1; }
command -v base64 >/dev/null || { echo "base64 not found in PATH" >&2; exit 1; }

if ! cmux ping >/dev/null 2>&1; then
  echo "cmux socket is not reachable" >&2
  exit 1
fi

pane_output=$(cmux new-pane --direction "$direction" --focus "$focus")
surface=$(printf '%s\n' "$pane_output" | sed -n 's/.*\(surface:[0-9][0-9]*\).*/\1/p' | head -n 1)
pane=$(printf '%s\n' "$pane_output" | sed -n 's/.*\(pane:[0-9][0-9]*\).*/\1/p' | head -n 1)

if [[ -z "$surface" ]]; then
  echo "Could not parse cmux surface from: $pane_output" >&2
  exit 1
fi

printf -v quoted_cwd '%q' "$cwd"
prompt_b64=$(printf '%s' "$prompt" | base64 | tr -d '\n')

cmd="cd $quoted_cwd && printf '%s\n' '[cmux-codex-worktree] lane: $name' && codex --cd $quoted_cwd"
if ((${#extra_args[@]} > 0)); then
  for arg in "${extra_args[@]}"; do
    printf -v quoted_arg '%q' "$arg"
    cmd="$cmd $quoted_arg"
  done
fi
cmd="prompt_file=\$(mktemp /tmp/cmux-codex-prompt.XXXXXX) && (printf '%s' '$prompt_b64' | base64 --decode > \"\$prompt_file\" 2>/dev/null || printf '%s' '$prompt_b64' | base64 -D > \"\$prompt_file\") && $cmd \"\$(cat \"\$prompt_file\")\"; status=\$?; rm -f \"\$prompt_file\"; exit \$status"

cmux send --surface "$surface" -- "$cmd\n" >/dev/null

printf 'surface=%s\n' "$surface"
if [[ -n "$pane" ]]; then
  printf 'pane=%s\n' "$pane"
fi
printf 'name=%s\n' "$name"
printf 'cwd=%s\n' "$cwd"
