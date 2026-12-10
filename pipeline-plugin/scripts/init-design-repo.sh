#!/bin/bash
# Set up a design repo the human created on any git host. Safe to rerun.
# The human creates the empty repo and sets access by hand; this script pushes the scaffold and
# reads access back. It never creates repos or changes access, so it needs only write.
# GitHub and GitLab access is read back; on other hosts each item is an ASK row the human confirms.
#   (no mode)  check: read-only, prints the plan
#   --apply    push the scaffold (and the finding label), then print the access to set
#   --verify   read access back and compare it with what it should be
set -uo pipefail
die() { echo "STOP: $*" >&2; exit 1; }
usage="usage: init-design-repo.sh --repo <link> --product <slug> --designer 'Name <email> [@login]' --product-manager 'Name <email> [@login]' [--dev-team <team>] [--host github|gitlab|other] [--dir <path>] [--apply|--verify]"
link= product= designer= pm= team= dir= kind= mode=check
while [ $# -gt 0 ]; do
  case "$1" in --apply) mode=apply; shift; continue ;; --verify) mode=verify; shift; continue ;; esac
  [ $# -ge 2 ] || die "$usage"
  case "$2" in *$'\n'*) die "$1 must be a single line" ;; esac
  case "$1" in
    --repo) link=$2 ;; --product) product=$2 ;; --designer) designer=$2 ;; --product-manager) pm=$2 ;;
    --dev-team) team=$2 ;; --host) kind=$2 ;; --dir) dir=$2 ;; *) die "$usage" ;;
  esac
  shift 2
done
. "$(dirname "$0")/host.sh" || die "host.sh not found"
host_init "$link" "$kind" || die "--repo must be a repo link like https://<host>/<owner>/<name> or git@<host>:<owner>/<name>.git: '$link'"
[[ "$product" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || die "--product is missing or not a valid name: '$product'"
person() { # flag value -> sets P_NAME P_EMAIL P_LOGIN
  local re='^([^<>@,]*[^<>@, ]) *<([^<>@ ]+@[^<> ]+)>( +@?([A-Za-z0-9][A-Za-z0-9_.-]*))?$'
  [[ "$2" =~ $re ]] || die "$1 must be 'Name <email> @login': '$2'"
  P_NAME=${BASH_REMATCH[1]}; P_EMAIL=${BASH_REMATCH[2]}; P_LOGIN=${BASH_REMATCH[4]}
  [ "$HOST_KIND" = other ] || [ -n "$P_LOGIN" ] || die "$1 needs the person's $(host_label) login: 'Name <email> @login'"
}
person --designer "$designer"; D_NAME=$P_NAME D_EMAIL=$P_EMAIL D_LOGIN=$P_LOGIN
person --product-manager "$pm"; M_NAME=$P_NAME M_EMAIL=$P_EMAIL M_LOGIN=$P_LOGIN
[ -z "$team" ] || [[ "$team" =~ ^[A-Za-z0-9][A-Za-z0-9_./-]*$ ]] || die "--dev-team is not a valid name: '$team'"
dir=${dir:-$PWD/$REPO_NAME}; case "$dir" in /*) ;; *) dir="$PWD/${dir#./}" ;; esac
scaffold="$(cd "$(dirname "$0")/../scaffolds/design-repo" && pwd)" || die "scaffold not found"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
same=0; [ "$(lower "$D_EMAIL")" = "$(lower "$M_EMAIL")" ] && same=1
reviews=1; [ $same = 1 ] && reviews=0

# 1. Preflight: read-only
command -v git >/dev/null || die "install git"
r=$(host_cli_ready); [ -z "$r" ] || die "$r"
known=0; [ "$HOST_KIND" = other ] || known=1
if [ $known = 1 ]; then
  me=$(host_me); [ -n "$me" ] || die "could not read your $(host_label) login"
  for u in "$D_LOGIN" "$M_LOGIN"; do host_user_exists "$u" || die "no $(host_label) user $u"; done
fi
state=$(host_repo_state) || die "can't reach $GIT_URL. Create the repo on $(host_label) first (empty: no README, licence or .gitignore), check that your git can push to it, then give its link. Git said: $state"
case "$state" in
  empty) ;; "# CLAUDE.md: system design"*) state=scaffolded ;;
  *) die "$REPO_PATH has content and is not a design repo. Give the link of a new, empty repo (no README, licence or .gitignore)." ;;
esac
protect=yes nskind="?" base= myrole=
if [ $known = 1 ]; then
  myrole=$(host_role "$me")
  case "$myrole" in admin|maintain|write) ;; *) die "you ($me) need write access to $REPO_PATH to push the scaffold. Run this as the person who created it, or have an admin give you write first." ;; esac
  nskind=$(host_ns_kind)
fi
case "$HOST_KIND" in
  github)
    if [ "$nskind" = org ]; then
      [ -n "$team" ] || die "--dev-team is needed for an organization"
      host_team_exists "$team" || die "team $REPO_NS/$team not found, or not visible to you"
      base=$(host_base_permission)
    else
      team=
      echo "WARN: $REPO_NS is a personal account. It has no teams and no read-only role: anyone you add can write,"
      echo "      and the pipeline would accept their commits as design decisions. Developers are not added."
      [ "$(host_visibility)" = public ] || echo "WARN: so developers can't read this private repo unless you add them with write access."
    fi
    if host_free_private; then
      protect=no
      echo "WARN: $REPO_NS is on GitHub's free plan, which can't protect a private repo's main."
      echo "      Nothing will stop a direct push or an unapproved merge to main."
    fi
    if [ "$state" = empty ] && [ "$(host_branch main | cut -d' ' -f1-3)" != "0 0 0" ]; then
      die "main already has rules, so the scaffold can't be pushed. Disable the ruleset, rerun, then turn it back on when asked."
    fi ;;
  gitlab)
    [ -n "$team" ] || die "--dev-team is needed: the full path of the developers' group, like <group>/devs"
    host_team_exists "$team" || die "group $team not found, or not visible to you"
    if [ "$state" = empty ] && [ "$(host_branch main | cut -d' ' -f1)" = 1 ]; then
      die "main is already protected with 'Allowed to push: No one', so the scaffold can't be pushed. Unprotect it, rerun, then protect it when asked."
    fi ;;
  other)
    echo "WARN: $HOST_DOMAIN is not GitHub or GitLab, so access can't be read back. You will confirm each item yourself."
    echo "WARN: the pipeline's steps after setup (design PR, finding issues, merges) need GitHub today."
    team=${team:-developers} ;;
esac
[ "$HOST_KIND" = gitlab ] && echo "WARN: the pipeline's steps after setup (design PR, finding issues, merges) need GitHub today."
if [ "$state" = empty ] && [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then die "$dir already exists and is not empty"; fi

access_plan() {
  local W T who= n=1
  W=$(host_role_name write); T=$(host_role_name triage)
  for p in "$D_LOGIN:$D_NAME" "$M_LOGIN:$M_NAME"; do
    [ $known = 1 ] && [ "$(lower "${p%%:*}")" = "$(lower "$me")" ] && continue
    who="$who${who:+ and }$( [ -n "${p%%:*}" ] && echo "${p%%:*}" || echo "${p#*:}")"
  done
  [ $same = 1 ] && who=${who%% and *}
  echo "ACCESS TO SET on $(host_label), in this order (keep your own role as it is):"
  case "$HOST_KIND" in
    github)
      if [ "$protect" = yes ]; then
        echo "  $n. Protect main"; n=$((n+1))
        host_howto ruleset pipeline-main "Include default branch" "Restrict deletions; Block force pushes; Require a pull request before merging with Required approvals = $reviews and Dismiss stale approvals when new commits are pushed"
      fi ;;
    gitlab)
      echo "  $n. Protect main (GitLab protected it by default; change it to this)"; n=$((n+1))
      host_howto protect main "No one" "Developers + Maintainers"
      [ $reviews = 0 ] || { echo "  $n. Require approval"; n=$((n+1)); host_howto approvals "$reviews"; } ;;
    other)
      echo "  $n. Protect main: changes only through a merge request or pull request, $reviews approval(s), stale approvals removed on new commits, no force-push, no deletion"; n=$((n+1)) ;;
  esac
  echo "  $n. Developers: $T"; n=$((n+1)); host_howto team "$team" "$T"
  [ -z "$who" ] || { echo "  $n. System designer and product management: $W"; n=$((n+1)); host_howto people "$who" "$W"; }
  [ "$HOST_KIND" = other ] && { echo "  $n. Make sure nobody else can push, and create the issue label: finding"; n=$((n+1)); }
  [ "$nskind" = org ] && [ "$HOST_KIND" = github ] && { [ "$base" = read ] || [ "$base" = none ] || {
    echo "  $n. Organization base permission: Read or No permission (now '${base:-unknown}')"; n=$((n+1))
    echo "     https://github.com/organizations/$REPO_NS/settings/member_privileges"; }; }
  case "$myrole" in admin|maintain) echo "  $n. Optional, last: lower yourself ($me) to $W. Your current role can change these rules." ;; esac
}

if [ "$mode" = check ]; then
  cat <<PLAN
PLAN OF CHANGES
  repo         $REPO_PATH on $(host_label) [$state]
  local folder $dir
  agent does   $( [ "$state" = empty ] && echo "push the scaffold$( [ $known = 1 ] && echo " and the finding label")" || echo "nothing: already scaffolded" )
PLAN
  access_plan
  echo "Nothing was changed. Rerun with --apply to push the scaffold."
  exit 0
fi

# 2. Scaffold (apply)
fill() { # name email login
  printf '%s, %s%s' "$1" "$2" "$( [ -n "$3" ] && printf ', @%s' "$3")"
}
if [ "$mode" = apply ]; then
  if [ "$state" = empty ]; then
    mkdir -p "$dir" && cp -R "$scaffold/." "$dir/" && find "$dir" -name .DS_Store -delete || die "could not copy the scaffold"
    export F_D F_M F_P="$product"
    F_D=$(fill "$D_NAME" "$D_EMAIL" "$D_LOGIN"); F_M=$(fill "$M_NAME" "$M_EMAIL" "$M_LOGIN")
    for f in CLAUDE.md prd.md; do
      awk '{ gsub(/<product>/, ENVIRON["F_P"]) }
           index($0, "- **System designer:** <name>, <email>, @<login>.") == 1 { sub(/<name>, <email>, @<login>/, ENVIRON["F_D"]) }
           index($0, "- **Product management:** <name>, <email>, @<login>.") == 1 { sub(/<name>, <email>, @<login>/, ENVIRON["F_M"]) }
           { print }' "$dir/$f" > "$dir/$f.tmp" && mv "$dir/$f.tmp" "$dir/$f" || die "could not fill $f"
    done
    git -C "$dir" init -q -b main && git -C "$dir" add -A && git -C "$dir" commit -qm "Scaffold system design" || die "could not commit"
    git -C "$dir" remote add origin "$GIT_URL" && host_git -C "$dir" push -q -u origin main || die "could not push. Check that you can push to $GIT_URL, remove $dir and rerun."
    echo "PASS: scaffold pushed to main"
  elif [ ! -e "$dir" ]; then host_git clone -q "$GIT_URL" "$dir" && echo "PASS: cloned to $dir" || die "could not clone"
  else echo "PASS: already scaffolded"; fi
  host_create_label finding; case $? in 0) echo "PASS: label finding" ;; 2) ;; *) echo "FAIL: label finding" ;; esac
  access_plan
  echo "NEXT: set the access above, then run --verify"
  exit 0
fi

# 3. Verify: read back everything, change nothing
[ "$state" = scaffolded ] || die "$REPO_PATH is not scaffolded yet; run --apply first"
bad=0 asks=0
row() { printf '  %-6s %-40s %-18s %s\n' "$1" "$2" "$3" "$4"; case "$1" in FAIL) bad=1 ;; ASK) asks=1 ;; esac; return 0; }
v() { # label should is
  case "$3" in "?") row ASK "$1" "$2" "confirm by hand" ;; na) row WARN "$1" "$2" "not on this plan (GitLab Premium)" ;;
    "$2") row PASS "$1" "$2" "$3" ;; *) row FAIL "$1" "$2" "$3" ;; esac
}
onoff() { case "$1" in 1) echo on ;; 0) echo off ;; *) echo "$1" ;; esac; }
echo "ACCESS CHECK for $REPO_PATH on $(host_label)"
row RESULT "ITEM" "SHOULD BE" "IS"
agents_status=0
host_read_file main AGENTS.md >/dev/null || agents_status=$?
case "$agents_status" in
  0) row PASS "AGENTS.md on main" present present ;;
  2) row WARN "AGENTS.md on main" present "missing. Copy AGENTS.md from the design repo scaffold and submit it for review" ;;
  *) row ASK "AGENTS.md on main" present "unreadable. Confirm by hand" ;;
esac
for p in "$D_LOGIN|$D_NAME" "$M_LOGIN|$M_NAME"; do
  [ $same = 1 ] && [ "$p" = "$M_LOGIN|$M_NAME" ] && continue
  l=${p%%|*}; n=${p#*|}
  if [ $known = 0 ]; then row ASK "$n" write "confirm by hand"; continue; fi
  r=$(host_role "$l")
  case "$r" in write|maintain) row PASS "$l" write "$r" ;; admin) row WARN "$l" write "admin (can change the rules)" ;;
    "") row WARN "$l" write "can't read; check by hand" ;; *) row FAIL "$l" write "${r:-none} (an invited person must accept first)" ;; esac
done
[ -z "$team" ] || v "developers ($team)" triage "$(host_team_role "$team")"
[ "$nskind" = org ] && [ "$HOST_KIND" = github ] && case "$base" in read|none) row PASS "org base permission" "read or none" "$base" ;;
  "") row WARN "org base permission" "read or none" "can't read; check by hand" ;; *) row FAIL "org base permission" "read or none" "$base" ;; esac
w=$(host_writers)
if [ "$w" = "?" ]; then row ASK "nobody else can push" yes "confirm by hand"
else
  others=
  for x in $w; do case "$(lower "${x%%:*}")" in "$(lower "$D_LOGIN")"|"$(lower "$M_LOGIN")") ;; *) others="$others $x" ;; esac; done
  [ -z "$others" ] && row PASS "other people who can push" none none || row WARN "other people who can push" none "${others# } (owners always can)"
fi
if [ "$protect" = no ]; then row WARN "main protection" "not possible (free plan)" "-"
else
  read -r pr nf nd ap ds <<<"$(host_branch main)"
  v "main: changes only by reviewed merge" on "$(onoff "$pr")"
  v "main: no force-push" on "$(onoff "$nf")"
  v "main: no deletion" on "$(onoff "$nd")"
  v "main: approvals required" "$reviews" "$ap"
  [ $reviews = 0 ] || v "main: stale approvals removed" on "$(onoff "$ds")"
fi
[ $known = 1 ] || row ASK "issue label finding" exists "confirm by hand"
if [ $bad = 1 ]; then echo "MISMATCH: fix the FAIL rows, then run --verify again"; access_plan; exit 1; fi
[ $asks = 1 ] && echo "CONFIRM EACH ASK ROW: they can't be read on $(host_label); ask the human to confirm each one, then confirm the rest" \
  || echo "MATCHES: ask the human to confirm this is the access they intend"
exit 0
