#!/bin/bash
# Set up the code repo of one subsystem of an approved design. Safe to rerun.
# The human creates the empty repo and sets access by hand; this script pushes the scaffold, the
# design submodule and the findings archive, and reads access back. It never creates repos or
# changes access, so it needs only write.
#   (no mode)  check: read-only, prints the plan
#   --apply    push the scaffold and the findings archive, then print the access to set
#   --verify   read access back and compare it with what it should be
set -uo pipefail
die() { echo "STOP: $*" >&2; exit 1; }
usage="usage: init-code-repo.sh --repo <github link or owner/name> --design <owner/repo> --design-branch <design/project|main> --subsystem <name> [--dev-team <team-slug>] [--build <cmd>] [--unit <cmd>] [--lint <cmd>] [--sim <cmd>] [--linear <url>] [--dir <path>] [--apply|--verify]"
link= design= branch= sub= team= dir= mode=check
export F_BUILD='<command>' F_UNIT='<command>' F_LINT='<command>' F_SIM='<command or procedure>' F_LINEAR='<link>'
while [ $# -gt 0 ]; do
  case "$1" in --apply) mode=apply; shift; continue ;; --verify) mode=verify; shift; continue ;; esac
  [ $# -ge 2 ] || die "$usage"
  case "$2" in *$'\n'*) die "$1 must be a single line" ;; esac
  case "$1" in
    --repo) link=$2 ;; --design) design=$2 ;; --design-branch) branch=$2 ;; --subsystem) sub=$2 ;;
    --dev-team) team=$2 ;; --dir) dir=$2 ;;
    --build) F_BUILD=$2 ;; --unit) F_UNIT=$2 ;; --lint) F_LINT=$2 ;; --sim) F_SIM=$2 ;; --linear) F_LINEAR=$2 ;;
    *) die "$usage" ;;
  esac
  shift 2
done
repo=${link%/}; repo=${repo%.git}; repo=${repo#https://github.com/}; repo=${repo#http://github.com/}; repo=${repo#github.com/}; repo=${repo#git@github.com:}
[[ "$repo" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*/[A-Za-z0-9._-]+$ ]] || die "--repo must be a GitHub repo link like https://github.com/<owner>/<name>: '$link'"
org=${repo%%/*}; name=${repo#*/}
slug() { [[ "$2" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || die "$1 is missing or not a valid name: '$2'"; }
slug --subsystem "$sub"; [ -z "$team" ] || slug --dev-team "$team"
[[ "$design" =~ ^[A-Za-z0-9_-]+/[A-Za-z0-9._-]+$ ]] || die "--design must be <owner>/<repo>"
[[ "$branch" =~ ^(main|design/[A-Za-z0-9][A-Za-z0-9_-]*)$ ]] || die "--design-branch must be main or design/<project>"
dir=${dir:-$PWD/$name}; case "$dir" in /*) ;; *) dir="$PWD/${dir#./}" ;; esac
scaffold="$(cd "$(dirname "$0")/../scaffolds/code-repo" && pwd)" || die "scaffold not found"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# 1. Preflight: read-only
command -v gh >/dev/null || die "install the GitHub CLI (gh)"
gh auth status >/dev/null 2>&1 || die "run: gh auth login"
me=$(gh api user -q .login) || die "could not read your GitHub login"
if [ "$branch" != main ]; then
  draft=$(gh pr list -R "$design" --head "$branch" --state open --json isDraft -q '.[0].isDraft') || die "can't read $design"
  case "$draft" in
    false) ;; true) die "the design PR for $branch is a draft: the System designer has not approved it" ;;
    *) die "no open design PR for $branch in $design" ;;
  esac
fi
comps=$(gh api "repos/$design/contents/components.md?ref=$branch" -H 'Accept: application/vnd.github.raw' 2>/dev/null) || die "can't read components.md on $branch in $design"
rows=$(printf '%s\n' "$comps" | awk -F'|' 'tolower($0) !~ /retired/ && /^\| *`?CMP-[0-9]+/ { for (i=2;i<=5;i++) { gsub(/^[ \t`]+|[ \t`]+$/,"",$i) } if ($3 !~ /^</) print $2 "\t" $5 }')
F_CMP=$(printf '%s\n' "$rows" | awk -F'\t' -v s="$(lower "$sub")" 'tolower($2)==s { o = o (o?", ":"") $1 } END { print o }')
[ -n "$F_CMP" ] || die "no component of subsystem '$sub' on $branch. Subsystems there: $(printf '%s\n' "$rows" | cut -f2 | sort -u | paste -sd, -)"
export F_CMP F_NAME="$name" F_SUB="$sub"
kind=$(gh api "users/$org" -q .type 2>/dev/null) || die "no GitHub account $org, or GitHub can't be reached"
out=$(gh api "repos/$repo" -q .private 2>&1) || case "$out" in
  *"HTTP 404"*) die "$repo not found, or you can't see it. Create it on GitHub first (empty: no README, licence or .gitignore), then give its link." ;;
  *) die "could not read $repo: $out" ;; esac
[ "$out" = true ] && vis=private || vis=public
myrole=$(gh api "repos/$repo/collaborators/$me/permission" -q .role_name 2>/dev/null) || myrole=
case "$myrole" in admin|maintain|write) ;; *) die "you ($me) need write access to $repo to push the scaffold. Run this as the person who created it, or have an admin give you Write first." ;; esac
if [ "$kind" = Organization ]; then
  [ -n "$team" ] || die "--dev-team is needed for an organization"
  gh api "orgs/$org/teams/$team" >/dev/null 2>&1 || die "team $org/$team not found, or not visible to you"
  plan=$(gh api "orgs/$org" -q '.plan.name // ""' 2>/dev/null) || plan=
else
  team=
  plan=$( [ "$(lower "$me")" = "$(lower "$org")" ] && gh api user -q '.plan.name // ""' 2>/dev/null) || plan=
  echo "WARN: $org is a personal account. It has no teams; add the other developers yourself."
fi
if [ "$vis" = public ] && [ "$(gh api "repos/$design" -q .private 2>/dev/null)" = true ]; then
  echo "WARN: this repo is public but the design repo is private: outsiders can't check out design/."
fi
protect=yes
if [ "$vis" = private ] && [ "$plan" = free ]; then
  protect=no
  echo "WARN: $org is on GitHub's free plan, which can't protect branches of a private repo."
  echo "      Nothing will stop a direct push to main or deleting the findings archive."
fi
if first=$(gh api "repos/$repo/contents/CLAUDE.md" -H 'Accept: application/vnd.github.raw' 2>/dev/null); then
  case "$first" in *"- **Subsystem:** $sub"*"design/components.md"*|*"@design/CLAUDE.md"*"- **Subsystem:** $sub"*) state=scaffolded ;;
    *) die "$repo has content and is not the code repo of subsystem $sub. Give the link of a new, empty repo." ;; esac
elif [ "$(gh api "repos/$repo/branches" -q length 2>/dev/null)" = 0 ]; then state=empty
else die "$repo has content and is not a code repo. Give the link of a new, empty repo (no README, licence or .gitignore)."; fi
if [ "$state" = empty ]; then
  for b in main pipeline/findings; do
    [ -z "$(gh api "repos/$repo/rules/branches/$b" -q '.[].type' 2>/dev/null)" ] || \
      die "$b already has rules, so the scaffold can't be pushed. Disable the ruleset, rerun, then turn it back on when asked."
  done
  [ ! -e "$dir" ] || [ -z "$(ls -A "$dir" 2>/dev/null)" ] || die "$dir already exists and is not empty"
fi

access_plan() {
  local s="https://github.com/$repo/settings"
  echo "ACCESS TO SET on GitHub, in this order (keep your own role as it is):"
  if [ "$protect" = yes ]; then
    echo "  1. $s/rules > New branch ruleset: name pipeline-main, enforcement Active, no bypass list,"
    echo "     target: Include default branch; rules: Restrict deletions; Block force pushes;"
    echo "     Require a pull request before merging (Required approvals = 0)"
    echo "  2. $s/rules > New branch ruleset: name pipeline-findings, enforcement Active, no bypass list,"
    echo "     target: Include by pattern pipeline/findings; rules: Restrict deletions; Block force pushes"
    echo "     (no pull request rule: the skills push findings to it directly)"
  else
    echo "  1-2. (skip: branches can't be protected on this plan)"
  fi
  if [ -n "$team" ]; then echo "  3. $s/access > Add teams: $team, role Write"
  else echo "  3. (personal account: add the other developers yourself, role Write)"; fi
}

if [ "$mode" = check ]; then
  cat <<PLAN
PLAN OF CHANGES
  repo         $repo ($vis) [$state]
  local folder $dir
  subsystem    $sub, owns $F_CMP (from $design, $branch)
  agent does   $( [ "$state" = empty ] && echo "push the scaffold, the design/ submodule ($design) and the findings archive (pipeline/findings)" || echo "nothing: already scaffolded" )
PLAN
  access_plan
  echo "Nothing was changed. Rerun with --apply to push the scaffold."
  exit 0
fi

g() { git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }
url=${PIPELINE_GIT_URL:-https://github.com/$repo.git}; durl=${PIPELINE_DESIGN_URL:-https://github.com/$design.git}

# 2. Scaffold (apply)
if [ "$mode" = apply ]; then
  if [ "$state" = empty ]; then
    mkdir -p "$dir" && cp -R "$scaffold/." "$dir/" && find "$dir" -name .DS_Store -delete || die "could not copy the scaffold"
    awk 'BEGIN { E["- **Subsystem:**"]="F_SUB"; E["- **Owned components:**"]="F_CMP"; E["- **Linear project:**"]="F_LINEAR"
                 E["- **Build:**"]="F_BUILD"; E["- **Unit tests:**"]="F_UNIT"; E["- **Lint:**"]="F_LINT"; E["- **Simulation:**"]="F_SIM" }
         /^# CLAUDE.md: / { print "# CLAUDE.md: " ENVIRON["F_NAME"]; next }
         { for (k in E) if (index($0, k " ") == 1) { print k " " ENVIRON[E[k]]; next } print }' "$dir/CLAUDE.md" > "$dir/CLAUDE.md.tmp" \
      && mv "$dir/CLAUDE.md.tmp" "$dir/CLAUDE.md" || die "could not fill CLAUDE.md"
    git -C "$dir" init -q -b main || die "could not create the local repo"
    g -C "$dir" submodule add -q "$durl" design || die "could not add the design submodule. Remove $dir and rerun."
    git -C "$dir" add -A && git -C "$dir" commit -qm "Scaffold code repo: $sub" || die "could not commit"
    git -C "$dir" remote add origin "$url" && g -C "$dir" push -q -u origin main || die "could not push. Remove $dir and rerun."
    echo "PASS: scaffold pushed to main"
  elif [ ! -e "$dir" ]; then g clone -q --recurse-submodules "$url" "$dir" && echo "PASS: cloned to $dir" || die "could not clone"
  else echo "PASS: already scaffolded"; fi
  g -C "$dir" ls-remote --exit-code "$url" refs/heads/pipeline/findings >/dev/null 2>&1
  case $? in
    0) echo "PASS: findings archive exists" ;;
    2) blob=$(printf '# Findings archive\n' | git -C "$dir" hash-object -w --stdin) \
         && tree=$(printf '100644 blob %s\tREADME.md\n' "$blob" | git -C "$dir" mktree) \
         && commit=$(git -C "$dir" commit-tree "$tree" -m "Create findings archive") \
         && g -C "$dir" push -q "$url" "$commit:refs/heads/pipeline/findings" && echo "PASS: findings archive created" || echo "FAIL: findings archive" ;;
    *) echo "FAIL: could not check the findings archive" ;;
  esac
  [ "$(git -C "$dir" config -f .gitmodules submodule.design.url)" = "$durl" ] && echo "PASS: design/ points at $design" || echo "FAIL: design/ submodule"
  grep -q '<command' "$dir/CLAUDE.md" && echo "WARN: some build or test commands in CLAUDE.md are still <placeholders>; fill them before /pipeline:build."
  access_plan
  echo "NEXT: set the access above, then run --verify"
  exit 0
fi

# 3. Verify: read back everything, change nothing
[ "$state" = scaffolded ] || die "$repo is not scaffolded yet; run --apply first"
bad=0; row() { printf '  %-6s %-42s %-18s %s\n' "$1" "$2" "$3" "$4"; [ "$1" = FAIL ] && bad=1; return 0; }
echo "ACCESS CHECK for $repo"
row RESULT "ITEM" "SHOULD BE" "IS"
if [ -n "$team" ]; then
  t=$(gh api "repos/$repo/teams" -q ".[] | select(.slug==\"$team\") | .permission" 2>/dev/null) || t="?"
  case "$t" in write|push|maintain) row PASS "team $team" write "$t" ;;
    "?") row WARN "team $team" write "can't read; check by hand" ;;
    *) row FAIL "team $team" write "${t:-no access}" ;; esac
fi
g ls-remote --exit-code "$url" refs/heads/pipeline/findings >/dev/null 2>&1 && row PASS "findings archive" exists exists || row FAIL "findings archive" exists missing
if [ "$protect" = no ]; then row WARN "branch protection" "not possible (free plan)" "-"
else
  for b in main pipeline/findings; do
    rules=$(gh api "repos/$repo/rules/branches/$b" -q '[.[].type] | join(" ")' 2>/dev/null) || rules=
    for r in deletion non_fast_forward; do
      label=$( [ $r = deletion ] && echo "no deletion" || echo "no force-push" )
      case " $rules " in *" $r "*) row PASS "$b: $label" on on ;; *) row FAIL "$b: $label" on off ;; esac
    done
    case " $rules " in *" pull_request "*) pr=on ;; *) pr=off ;; esac
    if [ "$b" = main ]; then [ $pr = on ] && row PASS "main: pull request required" on on || row FAIL "main: pull request required" on off
    else [ $pr = off ] && row PASS "$b: pull request required" "off" off || row FAIL "$b: pull request required" "off (skills push)" on; fi
  done
fi
[ $bad = 0 ] && echo "MATCHES: ask the human to confirm this is the access they intend" || { echo "MISMATCH: fix the FAIL rows on GitHub, then run --verify again"; access_plan; }
exit $bad
