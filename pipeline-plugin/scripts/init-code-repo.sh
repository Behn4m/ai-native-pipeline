#!/bin/bash
# Set up the code repo of one subsystem of an approved design, on any git host. Safe to rerun.
# The human creates the empty repo and sets access by hand; this script pushes the scaffold, the
# design submodule and the findings archive, and reads access back. It never creates repos or
# changes access, so it needs only write. On hosts other than GitHub and GitLab, each access item
# is an ASK row the human confirms.
#   (no mode)  check: read-only, prints the plan
#   --apply    push the scaffold and the findings archive, then print the access to set
#   --verify   read access back and compare it with what it should be
set -uo pipefail
die() { echo "STOP: $*" >&2; exit 1; }
usage="usage: init-code-repo.sh --repo <link> --design <design repo link> --design-branch <design/project|main> --subsystem <name> [--dev-team <team>] [--host github|gitlab|other] [--build <cmd>] [--unit <cmd>] [--lint <cmd>] [--sim <cmd>] [--task-project <url>] [--dir <path>] [--apply|--verify]"
link= design= branch= sub= team= dir= kind= mode=check
export F_BUILD='<command>' F_UNIT='<command>' F_LINT='<command>' F_SIM='<command or procedure>' F_TASK='<link>'
while [ $# -gt 0 ]; do
  case "$1" in --apply) mode=apply; shift; continue ;; --verify) mode=verify; shift; continue ;; esac
  [ $# -ge 2 ] || die "$usage"
  case "$2" in *$'\n'*) die "$1 must be a single line" ;; esac
  case "$1" in
    --repo) link=$2 ;; --design) design=$2 ;; --design-branch) branch=$2 ;; --subsystem) sub=$2 ;;
    --dev-team) team=$2 ;; --host) kind=$2 ;; --dir) dir=$2 ;;
    --build) F_BUILD=$2 ;; --unit) F_UNIT=$2 ;; --lint) F_LINT=$2 ;; --sim) F_SIM=$2 ;; --task-project) F_TASK=$2 ;;
    *) die "$usage" ;;
  esac
  shift 2
done
. "$(dirname "$0")/host.sh" || die "host.sh not found"
[[ "$sub" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || die "--subsystem is missing or not a valid name: '$sub'"
[[ "$branch" =~ ^(main|design/[A-Za-z0-9][A-Za-z0-9_-]*)$ ]] || die "--design-branch must be main or design/<project>"
[ -z "$team" ] || [[ "$team" =~ ^[A-Za-z0-9][A-Za-z0-9_./-]*$ ]] || die "--dev-team is not a valid name: '$team'"
host_init "$design" || die "--design must be the design repo's link: '$design'"
DURL=$GIT_URL
design_do() { ( host_init "$design" && "$@" ); }
host_init "$link" "$kind" || die "--repo must be a repo link like https://<host>/<owner>/<name> or git@<host>:<owner>/<name>.git: '$link'"
dir=${dir:-$PWD/$REPO_NAME}; case "$dir" in /*) ;; *) dir="$PWD/${dir#./}" ;; esac
scaffold="$(cd "$(dirname "$0")/../scaffolds/code-repo" && pwd)" || die "scaffold not found"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# 1. Preflight: read-only
command -v git >/dev/null || die "install git"
r=$(host_cli_ready); [ -z "$r" ] || die "$r"
r=$(design_do host_cli_ready); [ -z "$r" ] || die "$r"
known=0; [ "$HOST_KIND" = other ] || known=1
if [ "$branch" != main ]; then
  case "$(design_do host_design_pr_draft "$branch")" in
    false) ;; true) die "the design PR for $branch is a draft: the System designer has not approved it" ;;
    none) die "no open design PR for $branch in the design repo" ;;
    *) echo "WARN: can't check on this host that the System designer approved the design of $branch. Confirm it before going on." ;;
  esac
fi
comps=$(design_do host_read_file "$branch" components.md) || die "can't read components.md on $branch of $design"
rows=$(printf '%s\n' "$comps" | awk -F'|' 'tolower($0) !~ /retired/ && /^\| *`?CMP-[0-9]+/ { for (i=2;i<=5;i++) { gsub(/^[ \t`]+|[ \t`]+$/,"",$i) } if ($3 !~ /^</) print $2 "\t" $5 }')
F_CMP=$(printf '%s\n' "$rows" | awk -F'\t' -v s="$(lower "$sub")" 'tolower($2)==s { o = o (o?", ":"") $1 } END { print o }')
[ -n "$F_CMP" ] || die "no component of subsystem '$sub' on $branch. Subsystems there: $(printf '%s\n' "$rows" | cut -f2 | sort -u | paste -sd, -)"
export F_CMP F_NAME="$REPO_NAME" F_SUB="$sub"
state=$(host_repo_state) || die "can't reach $GIT_URL. Create the repo on $(host_label) first (empty: no README, licence or .gitignore), check that your git can push to it, then give its link. Git said: $state"
case "$state" in
  empty) ;;
  *"- **Subsystem:** $sub"*) state=scaffolded ;;
  *) die "$REPO_PATH has content and is not the code repo of subsystem $sub. Give the link of a new, empty repo." ;;
esac
protect=yes me= myrole= nskind="?"
if [ $known = 1 ]; then
  me=$(host_me); [ -n "$me" ] || die "could not read your $(host_label) login"
  myrole=$(host_role "$me")
  case "$myrole" in admin|maintain|write) ;; *) die "you ($me) need write access to $REPO_PATH to push the scaffold. Run this as the person who created it, or have an admin give you write first." ;; esac
  nskind=$(host_ns_kind)
fi
case "$HOST_KIND" in
  github)
    if [ "$nskind" = org ]; then
      [ -n "$team" ] || die "--dev-team is needed for an organization"
      host_team_exists "$team" || die "team $REPO_NS/$team not found, or not visible to you"
    else team=; echo "WARN: $REPO_NS is a personal account. It has no teams; add the other developers yourself."; fi
    if [ "$(host_visibility)" = public ] && [ "$(design_do host_visibility)" = private ]; then
      echo "WARN: this repo is public but the design repo is private: outsiders can't check out design/."
    fi
    if host_free_private; then
      protect=no
      echo "WARN: $REPO_NS is on GitHub's free plan, which can't protect branches of a private repo."
      echo "      Nothing will stop a direct push to main or deleting the findings archive."
    fi
    if [ "$state" = empty ]; then
      for b in main pipeline/findings; do
        [ "$(host_branch "$b" | cut -d' ' -f1-3)" = "0 0 0" ] || die "$b already has rules, so the scaffold can't be pushed. Disable the ruleset, rerun, then turn it back on when asked."
      done
    fi ;;
  gitlab)
    [ -n "$team" ] || die "--dev-team is needed: the full path of the developers' group, like <group>/devs"
    host_team_exists "$team" || die "group $team not found, or not visible to you"
    if [ "$state" = empty ] && [ "$(host_branch main | cut -d' ' -f1)" = 1 ]; then
      die "main is already protected with 'Allowed to push: No one', so the scaffold can't be pushed. Unprotect it, rerun, then protect it when asked."
    fi ;;
  other)
    echo "WARN: $HOST_DOMAIN is not GitHub or GitLab, so access can't be read back. You will confirm each item yourself."
    team=${team:-developers} ;;
esac
[ "$HOST_KIND" = github ] || echo "WARN: the pipeline's steps after setup (spec, findings, PRs, merges) need GitHub today."
if [ "$state" = empty ] && [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then die "$dir already exists and is not empty"; fi

access_plan() {
  local W n=1; W=$(host_role_name write)
  echo "ACCESS TO SET on $(host_label), in this order (keep your own role as it is):"
  case "$HOST_KIND" in
    github)
      if [ "$protect" = yes ]; then
        echo "  $n. Protect main"; n=$((n+1))
        host_howto ruleset pipeline-main "Include default branch" "Restrict deletions; Block force pushes; Require a pull request before merging (Required approvals = 0)"
        echo "  $n. Protect the findings archive (no pull request rule: the skills push findings to it directly)"; n=$((n+1))
        host_howto ruleset pipeline-findings "Include by pattern pipeline/findings" "Restrict deletions; Block force pushes"
      fi ;;
    gitlab)
      echo "  $n. Protect main (GitLab protected it by default; change it to this)"; n=$((n+1))
      host_howto protect main "No one" "Developers + Maintainers"
      echo "  $n. Protect the findings archive (developers push findings to it directly)"; n=$((n+1))
      host_howto protect pipeline/findings "Developers + Maintainers" "Developers + Maintainers" ;;
    other)
      echo "  $n. Protect main: changes only through a merge request or pull request, no force-push, no deletion"; n=$((n+1))
      echo "  $n. Protect pipeline/findings: developers push to it directly; no force-push, no deletion"; n=$((n+1)) ;;
  esac
  if [ -n "$team" ] && host_team_inherited "$team"; then echo "  $n. Developers: $W. The repo is in group $team, so its members keep their group roles; each needs $W or higher there."
  elif [ -n "$team" ]; then echo "  $n. Developers: $W"; host_howto team "$team" "$W"
  else echo "  $n. (personal account: add the other developers yourself, role $W)"; fi
}

if [ "$mode" = check ]; then
  cat <<PLAN
PLAN OF CHANGES
  repo         $REPO_PATH on $(host_label) [$state]
  local folder $dir
  subsystem    $sub, owns $F_CMP (from $design, $branch)
  agent does   $( [ "$state" = empty ] && echo "push the scaffold, the design/ submodule and the findings archive (pipeline/findings)" || echo "nothing: already scaffolded" )
PLAN
  access_plan
  echo "Nothing was changed. Rerun with --apply to push the scaffold."
  exit 0
fi

# 2. Scaffold (apply)
if [ "$mode" = apply ]; then
  if [ "$state" = empty ]; then
    mkdir -p "$dir" && cp -R "$scaffold/." "$dir/" && find "$dir" -name .DS_Store -delete || die "could not copy the scaffold"
    awk 'BEGIN { E["- **Subsystem:**"]="F_SUB"; E["- **Owned components:**"]="F_CMP"; E["- **Task manager project:**"]="F_TASK"
                 E["- **Build:**"]="F_BUILD"; E["- **Unit tests:**"]="F_UNIT"; E["- **Lint:**"]="F_LINT"; E["- **Simulation:**"]="F_SIM" }
         /^# CLAUDE.md: / { print "# CLAUDE.md: " ENVIRON["F_NAME"]; next }
         { for (k in E) if (index($0, k " ") == 1) { print k " " ENVIRON[E[k]]; next } print }' "$dir/CLAUDE.md" > "$dir/CLAUDE.md.tmp" \
      && mv "$dir/CLAUDE.md.tmp" "$dir/CLAUDE.md" || die "could not fill CLAUDE.md"
    git -C "$dir" init -q -b main || die "could not create the local repo"
    design_do host_git -C "$dir" submodule add -q "$DURL" design || die "could not add the design submodule. Remove $dir and rerun."
    git -C "$dir" add -A && git -C "$dir" commit -qm "Scaffold code repo: $sub" || die "could not commit"
    git -C "$dir" remote add origin "$GIT_URL" && host_git -C "$dir" push -q -u origin main || die "could not push. Check that you can push to $GIT_URL, remove $dir and rerun."
    echo "PASS: scaffold pushed to main"
  elif [ ! -e "$dir" ]; then host_git clone -q --recurse-submodules "$GIT_URL" "$dir" && echo "PASS: cloned to $dir" || die "could not clone"
  else echo "PASS: already scaffolded"; fi
  host_git -C "$dir" ls-remote --exit-code "$GIT_URL" refs/heads/pipeline/findings >/dev/null 2>&1
  case $? in
    0) echo "PASS: findings archive exists" ;;
    2) blob=$(printf '# Findings archive\n' | git -C "$dir" hash-object -w --stdin) \
         && tree=$(printf '100644 blob %s\tREADME.md\n' "$blob" | git -C "$dir" mktree) \
         && commit=$(git -C "$dir" commit-tree "$tree" -m "Create findings archive") \
         && host_git -C "$dir" push -q "$GIT_URL" "$commit:refs/heads/pipeline/findings" && echo "PASS: findings archive created" || echo "FAIL: findings archive" ;;
    *) echo "FAIL: could not check the findings archive" ;;
  esac
  [ "$(git -C "$dir" config -f .gitmodules submodule.design.url)" = "$DURL" ] && echo "PASS: design/ points at $design" || echo "FAIL: design/ submodule"
  grep -q '<command' "$dir/CLAUDE.md" && echo "WARN: some build or test commands in CLAUDE.md are still <placeholders>; fill them before running the build step."
  access_plan
  ident=$(git -C "$dir" var GIT_AUTHOR_IDENT 2>/dev/null); name=${ident%% <*}; email=${ident#*<}; email=${email%%>*}
  echo "SEND to the System designer or product management, to add you to the Developers table in the design repo's CLAUDE.md:"
  echo "  | ${name:-<name>} | ${email:-<email>} | $( [ -n "$me" ] && echo "@$me" || echo -) | $sub |"
  echo "NEXT: set the access above, then run --verify"
  exit 0
fi

# 3. Verify: read back everything, change nothing
[ "$state" = scaffolded ] || die "$REPO_PATH is not scaffolded yet; run --apply first"
bad=0 asks=0
row() { printf '  %-6s %-42s %-18s %s\n' "$1" "$2" "$3" "$4"; case "$1" in FAIL) bad=1 ;; ASK) asks=1 ;; esac; return 0; }
v() { case "$3" in "?") row ASK "$1" "$2" "confirm by hand" ;; "$2") row PASS "$1" "$2" "$3" ;; *) row FAIL "$1" "$2" "$3" ;; esac; }
onoff() { case "$1" in 1) echo on ;; 0) echo off ;; *) echo "$1" ;; esac; }
echo "ACCESS CHECK for $REPO_PATH on $(host_label)"
row RESULT "ITEM" "SHOULD BE" "IS"
agents_status=0
host_read_file main AGENTS.md >/dev/null || agents_status=$?
case "$agents_status" in
  0) row PASS "AGENTS.md on main" present present ;;
  2) row WARN "AGENTS.md on main" present "missing. Copy AGENTS.md from the code repo scaffold and submit it for review" ;;
  *) row ASK "AGENTS.md on main" present "unreadable. Confirm by hand" ;;
esac
if [ -n "$team" ]; then
  t=$(host_team_role "$team"); case "$t" in maintain) t=write ;; esac
  v "developers ($team)" write "$t"
fi
host_git ls-remote --exit-code "$GIT_URL" refs/heads/pipeline/findings >/dev/null 2>&1 && row PASS "findings archive" exists exists || row FAIL "findings archive" exists missing
if [ "$protect" = no ]; then row WARN "branch protection" "not possible (free plan)" "-"
else
  read -r pr nf nd _ _ <<<"$(host_branch main)"
  v "main: changes only by merge" on "$(onoff "$pr")"
  v "main: no force-push" on "$(onoff "$nf")"
  v "main: no deletion" on "$(onoff "$nd")"
  read -r pr nf nd _ _ <<<"$(host_branch pipeline/findings)"
  inv() { case "$1" in 1) echo 0 ;; 0) echo 1 ;; *) echo "$1" ;; esac; }
  v "pipeline/findings: direct push by developers" on "$(onoff "$(inv "$pr")")"
  v "pipeline/findings: no force-push" on "$(onoff "$nf")"
  v "pipeline/findings: no deletion" on "$(onoff "$nd")"
fi
if [ $bad = 1 ]; then echo "MISMATCH: fix the FAIL rows, then run --verify again"; access_plan; exit 1; fi
[ $asks = 1 ] && echo "CONFIRM EACH ASK ROW: they can't be read on $(host_label); ask the human to confirm each one, then confirm the rest" \
  || echo "MATCHES: ask the human to confirm this is the access they intend"
exit 0
