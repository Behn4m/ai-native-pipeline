#!/bin/bash
# Shared PreToolUse guard for structured file edit tools.
input=$(cat)
cwd=$(jq -er '.cwd | strings' <<<"$input") || exit 1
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
' <<<"$input") || exit 1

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

design=$(physical_path "$root/design") || exit 1
while IFS= read -r path; do
  case "$path" in
    /*) ;;
    *) path="$cwd/$path" ;;
  esac
  path=$(physical_path "$path") || exit 1
  case "$path" in
    "$design"|"$design"/*)
      echo "Blocked: design/ is the read-only system design submodule. Run the finding step instead of editing it." >&2
      exit 2 ;;
  esac
done <<<"$paths"
