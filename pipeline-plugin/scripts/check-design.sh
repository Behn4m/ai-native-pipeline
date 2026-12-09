#!/bin/bash
# Shared SessionStart: warn when the design branch moved since docs/spec.md was written,
# and list findings that need attention. Never blocks; output is added to the session.
root="${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel 2>/dev/null)}"
[ -n "$root" ] && cd "$root" || exit 0

# Attach or update the findings archive first, so a fresh clone sees its findings.
# Stay quiet when it is simply up to date or does not exist yet.
"$(dirname "$0")/attach-findings.sh" | grep -v -e 'archive updated' -e 'Findings: none'

spec="$root/docs/spec.md"
[ -f "$spec" ] || exit 0
[ -d "$root/design" ] || exit 0

field() { sed -n "s/^$1:[[:space:]]*//p" "$spec" | head -1 | tr -d '[:space:]'; }
branch=$(field design_branch)
sha=$(field design_sha)
case "$branch" in ""|"<"*) exit 0 ;; esac

timeout 15 git -C "$root/design" fetch -q origin "$branch" 2>/dev/null
git -C "$root/design" ls-remote --exit-code origin "refs/heads/$branch" >/dev/null 2>&1
if [ $? -eq 2 ]; then
  echo "Pipeline: the design branch $branch no longer exists on origin; the design PR was merged or closed."
  echo "If this repo's code PR is open, run the merge step. Otherwise stop and ask the human; do not plan or build."
  exit 0
fi
head=$(git -C "$root/design" rev-parse -q --verify "origin/$branch" 2>/dev/null)
if [ -n "$head" ] && [ "$head" != "$sha" ]; then
  echo "Pipeline: the design branch $branch has a design update since docs/spec.md was written (spec ${sha:0:7}, branch ${head:0:7})."
  echo "When progress allows, run the spec step with your subsystem and branch $branch (step 12). A task blocked by a design finding takes it first; the merge gate needs it."
fi

project=${branch#design/}
dir="$root/.pipeline/findings/$project"
if [ -d "$dir" ]; then
  open=$(grep -l '^status:[[:space:]]*open' "$dir"/F-*.md 2>/dev/null | xargs -r -n1 basename -s .md | tr '\n' ' ')
  waiting=$(grep -l '^scope:[[:space:]]*design' "$dir"/F-*.md 2>/dev/null | xargs -r grep -l -E '^status:[[:space:]]*decided' 2>/dev/null | xargs -r -n1 basename -s .md | tr '\n' ' ')
  [ -n "$open" ] && echo "Pipeline: open findings waiting for a decision (design findings: issues in the design repo): $open"
  [ -n "$waiting" ] && echo "Pipeline: design decisions this repo has not taken as a design update yet: $waiting"
fi
exit 0
