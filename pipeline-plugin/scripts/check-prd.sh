#!/bin/bash
# Check who changed prd.md on this design branch. Run in the design repo.
# Only the System designer and product management may commit to prd.md, identified by the email
# under People in CLAUDE.md on main. The System designer may change only the Subsystems column of
# acceptance criteria rows; everything else in prd.md is product management's.
#   check-prd.sh [base]   (default origin/main)
set -uo pipefail
base=${1:-origin/main}
lower() { tr '[:upper:]' '[:lower:]'; }
people=$(git show "$base:CLAUDE.md" 2>/dev/null) || { echo "STOP: can't read CLAUDE.md on $base"; exit 1; }
email_of() { printf '%s\n' "$people" | sed -n "s/^- \*\*$1:\*\* [^,]*, \([^, ]*\).*/\1/p" | head -1 | sed 's/\.$//' | lower; }
sd=$(email_of "System designer"); pm=$(email_of "Product management")
[ -n "$sd" ] && [ -n "$pm" ] || { echo "STOP: CLAUDE.md on $base names no email for the System designer or product management"; exit 1; }
nocell() { sed -e 's/[[:space:]]*$//' -e 's/|[^|]*|$/|/'; }  # drop the last table cell
bad=0 n=0
for c in $(git rev-list --reverse "$base..HEAD" -- prd.md); do
  n=$((n+1)); who=$(git log -1 --format='%ae' "$c" | lower); short=$(git log -1 --format='%h %an <%ae>' "$c")
  if [ "$who" = "$pm" ]; then echo "PASS: $short (product management)"; continue; fi
  if [ "$who" != "$sd" ]; then echo "FAIL: $short changed prd.md; only the System designer and product management may"; bad=1; continue; fi
  diff=$(git diff -U0 "$c^" "$c" -- prd.md | grep -E '^[-+]' | grep -vE '^(---|\+\+\+) ')
  rem=$(printf '%s\n' "$diff" | sed -n 's/^-//p'); add=$(printf '%s\n' "$diff" | sed -n 's/^+//p')
  if printf '%s\n%s\n' "$rem" "$add" | grep -vqE '^\| *`?AC-[0-9]+'; then
    echo "FAIL: $short (System designer) changed prd.md outside the acceptance criteria table; product management commits that"; bad=1; continue
  fi
  if [ "$(printf '%s\n' "$rem" | nocell)" != "$(printf '%s\n' "$add" | nocell)" ]; then
    echo "FAIL: $short (System designer) changed more than the Subsystems column; product management commits the rest"; bad=1; continue
  fi
  echo "PASS: $short (System designer, Subsystems column only)"
done
[ $n = 0 ] && echo "PASS: no prd.md commits on this branch"
exit $bad
