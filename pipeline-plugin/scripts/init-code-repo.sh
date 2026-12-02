#!/bin/bash
# Create and configure one code repo for a subsystem of an approved design. Safe to rerun.
# Without --apply it only checks and prints the plan; nothing is created.
set -uo pipefail
die() { echo "STOP: $*" >&2; exit 1; }
usage="usage: init-code-repo.sh --design <owner/repo> --design-branch <design/project|main> --subsystem <name> --name <repo> --owner <org or user> --visibility private|public [--dev-team <team-slug>] [--build <cmd>] [--unit <cmd>] [--lint <cmd>] [--sim <cmd>] [--linear <url>] [--dir <path>] [--apply]"
design= branch= sub= name= org= vis= team= dir= apply=
export F_BUILD='<command>' F_UNIT='<command>' F_LINT='<command>' F_SIM='<command or procedure>' F_LINEAR='<link>'
while [ $# -gt 0 ]; do
  [ "$1" = --apply ] && { apply=1; shift; continue; }
  [ $# -ge 2 ] || die "$usage"
  case "$2" in *$'\n'*) die "$1 must be a single line" ;; esac
  case "$1" in
    --design) design=$2 ;; --design-branch) branch=$2 ;; --subsystem) sub=$2 ;; --name) name=$2 ;;
    --owner) org=$2 ;; --visibility) vis=$2 ;; --dev-team) team=$2 ;; --dir) dir=$2 ;;
    --build) F_BUILD=$2 ;; --unit) F_UNIT=$2 ;; --lint) F_LINT=$2 ;; --sim) F_SIM=$2 ;; --linear) F_LINEAR=$2 ;;
    *) die "$usage" ;;
  esac
  shift 2
done
slug() { [[ "$2" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || die "$1 is missing or not a valid name: '$2'"; }
slug --subsystem "$sub"; slug --name "$name"; slug --owner "$org"; [ -z "$team" ] || slug --dev-team "$team"
[[ "$design" =~ ^[A-Za-z0-9_-]+/[A-Za-z0-9._-]+$ ]] || die "--design must be <owner>/<repo>"
[[ "$branch" =~ ^(main|design/[A-Za-z0-9][A-Za-z0-9_-]*)$ ]] || die "--design-branch must be main or design/<project>"
case "$vis" in private|public) ;; *) die "--visibility must be private or public" ;; esac
repo="$org/$name"; dir=${dir:-$PWD/$name}
scaffold="$(cd "$(dirname "$0")/../scaffolds/code-repo" && pwd)" || die "scaffold not found"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# 1. Preflight: read-only
command -v gh >/dev/null || die "install the GitHub CLI (gh)"
gh auth status >/dev/null 2>&1 || die "run: gh auth login"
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
if [ "$kind" = Organization ]; then
  [ -n "$team" ] || die "--dev-team is needed for an organization"
  gh api "orgs/$org/teams/$team" >/dev/null 2>&1 || die "team $org/$team not found, or not visible to you"
  plan=$(gh api "orgs/$org" -q '.plan.name // ""' 2>/dev/null) || plan=
else
  me=$(gh api user -q .login) || die "could not read your GitHub login"
  [ "$(lower "$me")" = "$(lower "$org")" ] || die "$org is a personal account and you are signed in as $me"
  plan=$(gh api user -q '.plan.name // ""' 2>/dev/null) || plan=
  team=; echo "WARN: $org is a personal account. It has no teams; add the other developers yourself."
fi
if [ "$vis" = public ] && [ "$(gh api "repos/$design" -q .private 2>/dev/null)" = true ]; then
  echo "WARN: this repo is public but the design repo is private: outsiders can't check out design/."
fi
protect=try
if [ "$vis" = private ] && [ "$plan" = free ]; then
  protect=no
  echo "WARN: $org is on GitHub's free plan, which can't protect branches of a private repo."
  echo "      Setup continues without it: nothing stops a direct push to main or deleting the findings archive."
fi
state=new
if out=$(gh api "repos/$repo" 2>&1); then
  if first=$(gh api "repos/$repo/contents/CLAUDE.md" -H 'Accept: application/vnd.github.raw' 2>/dev/null); then
    case "$first" in *"- **Subsystem:** $sub"*"design/components.md"*|*"@design/CLAUDE.md"*"- **Subsystem:** $sub"*) state=ready ;; *) die "$repo exists and is not the code repo of subsystem $sub" ;; esac
  elif [ "$(gh api "repos/$repo/branches" -q length 2>/dev/null)" = 0 ]; then state=empty
  else die "$repo exists and is not a code repo"; fi
else
  case "$out" in *"HTTP 404"*) ;; *) die "could not read $repo: $out" ;; esac
fi
if [ "$state" != ready ] && [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then die "$dir already exists and is not empty"; fi
protection="main: pull requests only; pipeline/findings: no force-push, no deletion"; [ "$protect" = no ] && protection="NONE (free plan)"
cat <<PLAN
PLAN OF CHANGES
  repo         $repo ($vis) [$state]
  local folder $dir
  subsystem    $sub, owns $F_CMP (from $design, $branch)
  submodule    design/ -> $design
  write        ${team:+team $org/}${team:-nobody added}
  findings     branch pipeline/findings
  protection   $protection
PLAN
[ -n "$apply" ] || { echo "Nothing was changed. Rerun with --apply to create it."; exit 0; }

# 2. Repo and first commit
g() { git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }
url=${PIPELINE_GIT_URL:-https://github.com/$repo.git}; durl=${PIPELINE_DESIGN_URL:-https://github.com/$design.git}
if [ "$state" = new ]; then gh repo create "$repo" "--$vis" >/dev/null || die "could not create $repo"; fi
if [ "$state" != ready ]; then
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
elif [ ! -e "$dir" ]; then g clone -q --recurse-submodules "$url" "$dir" || die "could not clone"; fi

# 3. Settings. Keep going on failure, so the report shows everything.
bad=0; ok() { echo "PASS: $*"; }; no() { echo "FAIL: $*"; bad=1; }
g -C "$dir" ls-remote --exit-code "$url" refs/heads/pipeline/findings >/dev/null 2>&1
case $? in
  0) ok "findings archive exists" ;;
  2) blob=$(printf '# Findings archive\n' | git -C "$dir" hash-object -w --stdin) \
       && tree=$(printf '100644 blob %s\tREADME.md\n' "$blob" | git -C "$dir" mktree) \
       && commit=$(git -C "$dir" commit-tree "$tree" -m "Create findings archive") \
       && g -C "$dir" push -q "$url" "$commit:refs/heads/pipeline/findings" && ok "findings archive created" || no "findings archive" ;;
  *) no "could not check the findings archive" ;;
esac
[ -z "$team" ] || { gh api -X PUT "orgs/$org/teams/$team/repos/$repo" -f permission=push >/dev/null 2>&1 && ok "write access for team $team" || no "write access for team $team"; }
ruleset() { # name, ref, extra rules
  local err=
  if [ "$protect" = no ]; then echo "WARN: $2 is NOT protected (free plan). After upgrading, rerun to protect it."; return; fi
  if ! gh api "repos/$repo/rulesets" -q '.[].name' 2>/dev/null | grep -qx "$1"; then
    err=$(gh api -X POST "repos/$repo/rulesets" --input - 2>&1 >/dev/null <<JSON
{"name":"$1","target":"branch","enforcement":"active","conditions":{"ref_name":{"include":["$2"],"exclude":[]}},
 "rules":[{"type":"deletion"},{"type":"non_fast_forward"}$3]}
JSON
) || echo "      $err"
  fi
  if [ "$(gh api "repos/$repo/rulesets" -q ".[] | select(.name==\"$1\") | .enforcement" 2>/dev/null)" = active ]; then ok "$2 is protected"
  else case "$err" in
    *[Uu]pgrade*) echo "WARN: $2 is NOT protected: this GitHub plan does not support it for a private repo. After upgrading, rerun to protect it." ;;
    *) no "$2 is NOT protected" ;; esac
  fi
}
ruleset pipeline-main refs/heads/main ',{"type":"pull_request","parameters":{"required_approving_review_count":0,"dismiss_stale_reviews_on_push":false,"require_code_owner_review":false,"require_last_push_approval":false,"required_review_thread_resolution":false}}'
ruleset pipeline-findings refs/heads/pipeline/findings ''

# 4. Read back
[ "$(git -C "$dir" config -f "$dir/.gitmodules" submodule.design.url)" = "$durl" ] && ok "design/ points at $design" || no "design/ submodule"
grep -q '<command' "$dir/CLAUDE.md" && echo "WARN: some build or test commands in CLAUDE.md are still <placeholders>; fill them before /pipeline:build."
[ $bad = 0 ] && echo "DONE: $repo is created; read any WARN lines above" || echo "INCOMPLETE: fix the FAIL lines and rerun"
exit $bad
