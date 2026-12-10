#!/bin/bash
# Shared PreToolUse guard for structured file edit tools.
block() { printf '%s\n' "$*" >&2; exit 2; }

for dependency in jq realpath; do
  command -v "$dependency" >/dev/null || block "Cannot check the design edit: install $dependency and retry."
done

input=$(cat)
cwd=$(jq -r '.cwd | strings' <<<"$input") || block "Cannot check the design edit: invalid hook input."
cwd=${cwd:-$PWD}
root=${CLAUDE_PROJECT_DIR:-$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)}
[ -n "$root" ] || exit 0

paths=$(jq -r '
  if .tool_name == "apply_patch" then
    .tool_input.command | split("\n")[] |
    select(test("^\\*\\*\\* ((Add|Update|Delete) File: |Move to: )")) |
    sub("^\\*\\*\\* ((Add|Update|Delete) File: |Move to: )"; "")
  else
    .tool_input | (.file_path // .notebook_path // empty)
  end
' <<<"$input") || block "Cannot check the design edit: invalid tool input."

[ -n "$paths" ] || exit 0
# Resolve existing parents so aliases like /tmp and /private/tmp match.
physical_path() {
  local path=$1 suffix= resolved
  until resolved=$(realpath "$path" 2>/dev/null); do
    [ "$path" != / ] || return 1
    suffix="/${path##*/}$suffix"
    path=${path%/*}
    path=${path:-/}
  done
  printf '%s%s\n' "${resolved%/}" "$suffix"
}

design=$(physical_path "$root/design") || block "Cannot resolve the design directory."
while IFS= read -r path; do
  case "$path" in
    /*) ;;
    *) path="$cwd/$path" ;;
  esac
  path=$(physical_path "$path") || block "Cannot resolve the edit path."
  case "$path" in
    "$design"|"$design"/*)
      block "Blocked: design/ is the read-only system design submodule. Run the finding step instead of editing it." ;;
  esac
done <<<"$paths"
