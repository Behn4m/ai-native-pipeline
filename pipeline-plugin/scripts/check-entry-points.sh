#!/bin/bash
set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

for procedure in "$root"/procedures/*.md; do
  [ -f "$procedure" ] || fail "no shared procedures found"
  step=$(basename "$procedure" .md)
  claude="$root/claude/skills/$step/SKILL.md"
  codex="$root/codex/skills/$step/SKILL.md"
  [ -f "$claude" ] || fail "$step has no Claude entry point"
  [ -f "$codex" ] || fail "$step has no Codex entry point"
  for entry in "$claude" "$codex"; do
    grep -Fq "procedures/$step.md" "$entry" || fail "$entry must reference procedures/$step.md"
  done
  claude_inputs=$(sed -n 's/^arguments: \[\([^]]*\)\]$/\1/p' "$claude")
  codex_inputs=$(sed -n 's/^<!-- inputs: \(.*\) -->$/\1/p' "$codex")
  case "$claude_inputs" in
    ''|*$'\n'*) fail "$step must have exactly one Claude arguments declaration" ;;
  esac
  case "$codex_inputs" in
    ''|*$'\n'*) fail "$step must have exactly one Codex inputs declaration" ;;
  esac
  [ "$claude_inputs" = "$codex_inputs" ] \
    || fail "$step input names differ (Claude: $claude_inputs; Codex: $codex_inputs)"
  printf 'PASS: %s (%s)\n' "$step" "$claude_inputs"
done
