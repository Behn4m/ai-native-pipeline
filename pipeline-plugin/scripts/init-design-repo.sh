#!/bin/bash
# Set up a design repo the human created on GitHub. Safe to rerun.
# The human creates the empty repo and sets access by hand; this script pushes the scaffold and
# reads access back. It never creates repos or changes access, so it needs only write.
#   (no mode)  check: read-only, prints the plan
#   --apply    push the scaffold and the finding label, then print the access to set
#   --verify   read access back and compare it with what it should be
set -uo pipefail
die() { echo "STOP: $*" >&2; exit 1; }
usage="usage: init-design-repo.sh --repo <github link or owner/name> --product <slug> --designer <login> --product-manager <login> [--dev-team <team-slug>] [--dir <path>] [--apply|--verify]"
link= product= designer= pm= team= dir= mode=check
while [ $# -gt 0 ]; do
  case "$1" in
    --apply) mode=apply; shift; continue ;; --verify) mode=verify; shift; continue ;;
    --repo|--product|--designer|--product-manager|--dev-team|--dir) [ $# -ge 2 ] || die "$usage" ;;
    *) die "$usage" ;;
  esac
  case "$1" in
    --repo) link=$2 ;; --product) product=$2 ;; --designer) designer=${2#@} ;;
    --product-manager) pm=${2#@} ;; --dev-team) team=$2 ;; --dir) dir=$2 ;;
  esac
  shift 2
done
repo=${link%/}; repo=${repo%.git}; repo=${repo#https://github.com/}; repo=${repo#http://github.com/}; repo=${repo#github.com/}; repo=${repo#git@github.com:}
[[ "$repo" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*/[A-Za-z0-9._-]+$ ]] || die "--repo must be a GitHub repo link like https://github.com/<owner>/<name>: '$link'"
org=${repo%%/*}; name=${repo#*/}
slug() { [[ "$2" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || die "$1 is missing or not a valid name: '$2'"; }
slug --product "$product"; slug --designer "$designer"; slug --product-manager "$pm"
[ -z "$team" ] || slug --dev-team "$team"
dir=${dir:-$PWD/$name}; case "$dir" in /*) ;; *) dir="$PWD/${dir#./}" ;; esac
scaffold="$(cd "$(dirname "$0")/../scaffolds/design-repo" && pwd)" || die "scaffold not found"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
reviews=1; [ "$(lower "$designer")" = "$(lower "$pm")" ] && reviews=0

# 1. Preflight: read-only
command -v gh >/dev/null || die "install the GitHub CLI (gh)"
gh auth status >/dev/null 2>&1 || die "run: gh auth login"
me=$(gh api user -q .login) || die "could not read your GitHub login"
kind=$(gh api "users/$org" -q .type 2>/dev/null) || die "no GitHub account $org, or GitHub can't be reached"
for u in "$designer" "$pm"; do gh api "users/$u" >/dev/null 2>&1 || die "no GitHub user $u"; done
out=$(gh api "repos/$repo" -q .private 2>&1) || case "$out" in
  *"HTTP 404"*) die "$repo not found, or you can't see it. Create it on GitHub first (empty: no README, licence or .gitignore), then give its link." ;;
  *) die "could not read $repo: $out" ;; esac
[ "$out" = true ] && vis=private || vis=public
myrole=$(gh api "repos/$repo/collaborators/$me/permission" -q .role_name 2>/dev/null) || myrole=
case "$myrole" in admin|maintain|write) ;; *) die "you ($me) need write access to $repo to push the scaffold. Run this as the person who created it, or have an admin give you Write first." ;; esac
if [ "$kind" = Organization ]; then
  [ -n "$team" ] || die "--dev-team is needed for an organization"
  gh api "orgs/$org/teams/$team" >/dev/null 2>&1 || die "team $org/$team not found, or not visible to you"
  base=$(gh api "orgs/$org" -q '.default_repository_permission // ""' 2>/dev/null) || base=
  plan=$(gh api "orgs/$org" -q '.plan.name // ""' 2>/dev/null) || plan=
else
  team= base=
  plan=$( [ "$(lower "$me")" = "$(lower "$org")" ] && gh api user -q '.plan.name // ""' 2>/dev/null) || plan=
  echo "WARN: $org is a personal account. It has no teams and no read-only role: anyone you add can write,"
  echo "      and the pipeline would accept their commits as design decisions. Developers are not added."
  [ "$vis" = public ] || echo "WARN: so developers can't read this private repo unless you add them with write access."
fi
protect=yes
if [ "$vis" = private ] && [ "$plan" = free ]; then
  protect=no
  echo "WARN: $org is on GitHub's free plan, which can't protect a private repo's main."
  echo "      Nothing will stop a direct push or an unapproved merge to main."
fi
if first=$(gh api "repos/$repo/contents/CLAUDE.md" -H 'Accept: application/vnd.github.raw' 2>/dev/null); then
  case "$first" in "# CLAUDE.md: system design"*) state=scaffolded ;; *) die "$repo has content and is not a design repo. Give the link of a new, empty repo." ;; esac
elif [ "$(gh api "repos/$repo/branches" -q length 2>/dev/null)" = 0 ]; then state=empty
else die "$repo has content and is not a design repo. Give the link of a new, empty repo (no README, licence or .gitignore)."; fi
if [ "$state" = empty ]; then
  [ -z "$(gh api "repos/$repo/rules/branches/main" -q '.[].type' 2>/dev/null)" ] || \
    die "main already has rules, so the scaffold can't be pushed. Disable the ruleset, rerun, then turn it back on when asked."
  [ ! -e "$dir" ] || [ -z "$(ls -A "$dir" 2>/dev/null)" ] || die "$dir already exists and is not empty"
fi

access_plan() {
  local s="https://github.com/$repo/settings"
  echo "ACCESS TO SET on GitHub, in this order (keep your own role as it is):"
  if [ "$protect" = yes ]; then
    echo "  1. $s/rules > New branch ruleset"
    echo "     name pipeline-main, enforcement Active, target: Include default branch, no bypass list"
    echo "     rules: Restrict deletions; Block force pushes; Require a pull request before merging"
    echo "            with Required approvals = $reviews and Dismiss stale approvals when new commits are pushed"
  else
    echo "  1. (skip: main can't be protected on this plan)"
  fi
  if [ -n "$team" ]; then echo "  2. $s/access > Add teams: $team, role Triage"
  else echo "  2. (no developers team: personal account)"; fi
  local who=
  for u in "$designer" "$pm"; do [ "$(lower "$u")" = "$(lower "$me")" ] || who="$who${who:+ and }$u"; done
  [ -z "$who" ] || echo "  3. $s/access > Add people: $who, role Write"
  [ "$myrole" != admin ] || echo "  4. Optional, last: lower yourself ($me) from Admin to Write there. Admin can change these rules; after this only an org owner can."
  [ "$kind" != Organization ] || [ "$base" = read ] || [ "$base" = none ] || \
    echo "  5. https://github.com/organizations/$org/settings/member_privileges > Base permissions: Read or No permission (now '${base:-unknown}')"
}

if [ "$mode" = check ]; then
  cat <<PLAN
PLAN OF CHANGES
  repo         $repo ($vis) [$state]
  local folder $dir
  agent does   $( [ "$state" = empty ] && echo "push the scaffold and the finding label" || echo "nothing: already scaffolded" )
PLAN
  access_plan
  echo "Nothing was changed. Rerun with --apply to push the scaffold."
  exit 0
fi

# 2. Scaffold (apply)
g() { git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }
url=${PIPELINE_GIT_URL:-https://github.com/$repo.git}
if [ "$mode" = apply ]; then
  if [ "$state" = empty ]; then
    mkdir -p "$dir" && cp -R "$scaffold/." "$dir/" && find "$dir" -name .DS_Store -delete || die "could not copy the scaffold"
    for f in CLAUDE.md prd.md; do
      sed -e "s/<product>/$product/g" \
          -e "s/^\(- \*\*System designer:\*\* @\)<github-handle>/\1$designer/" \
          -e "s/^\(- \*\*Product management:\*\* @\)<github-handle>/\1$pm/" "$dir/$f" > "$dir/$f.tmp" && mv "$dir/$f.tmp" "$dir/$f" || die "could not fill $f"
    done
    git -C "$dir" init -q -b main && git -C "$dir" add -A && git -C "$dir" commit -qm "Scaffold system design" || die "could not commit"
    git -C "$dir" remote add origin "$url" && g -C "$dir" push -q -u origin main || die "could not push. Remove $dir and rerun."
    echo "PASS: scaffold pushed to main"
  elif [ ! -e "$dir" ]; then g clone -q "$url" "$dir" && echo "PASS: cloned to $dir" || die "could not clone"
  else echo "PASS: already scaffolded"; fi
  gh label create finding -R "$repo" --force >/dev/null 2>&1 && echo "PASS: label finding" || echo "FAIL: label finding"
  access_plan
  echo "NEXT: set the access above, then run --verify"
  exit 0
fi

# 3. Verify: read back everything, change nothing
[ "$state" = scaffolded ] || die "$repo is not scaffolded yet; run --apply first"
bad=0; row() { printf '  %-6s %-34s %-22s %s\n' "$1" "$2" "$3" "$4"; [ "$1" = FAIL ] && bad=1; return 0; }
role() { gh api "repos/$repo/collaborators/$1/permission" -q .role_name 2>/dev/null || echo "?"; }
echo "ACCESS CHECK for $repo"
row RESULT "ITEM" "SHOULD BE" "IS"
for u in "$designer" "$pm"; do
  r=$(role "$u")
  case "$r" in write|maintain) row PASS "$u" write "$r" ;;
    admin) row WARN "$u" write "admin (can change the rules)" ;;
    *) row FAIL "$u" write "${r:-none} (an invited person must accept first)" ;; esac
done
if [ -n "$team" ]; then
  t=$(gh api "repos/$repo/teams" -q ".[] | select(.slug==\"$team\") | .permission" 2>/dev/null) || t="?"
  case "$t" in triage) row PASS "team $team" triage "$t" ;;
    "?") row WARN "team $team" triage "can't read; check by hand" ;;
    *) row FAIL "team $team" triage "${t:-no access}" ;; esac
fi
if [ "$kind" = Organization ]; then
  case "$base" in read|none) row PASS "org base permission" "read or none" "$base" ;;
    "") row WARN "org base permission" "read or none" "can't read; check by hand" ;;
    *) row FAIL "org base permission" "read or none" "$base" ;; esac
fi
others=
for w in $(gh api --paginate "repos/$repo/collaborators" -q '.[] | select(.permissions.push) | .login' 2>/dev/null); do
  case "$(lower "$w")" in "$(lower "$designer")"|"$(lower "$pm")") ;; *) others="$others $w($(role "$w"))" ;; esac
done
[ -z "$others" ] && row PASS "other people who can write" none none || row WARN "other people who can write" none "${others# } (org owners always can)"
rules=$(gh api "repos/$repo/rules/branches/main" 2>/dev/null) || rules="[]"
has() { printf '%s' "$rules" | grep -q "\"type\": *\"$1\""; }
if [ "$protect" = no ]; then row WARN "main protection" "not possible (free plan)" "-"
else
  has deletion && row PASS "main: no deletion" on on || row FAIL "main: no deletion" on off
  has non_fast_forward && row PASS "main: no force-push" on on || row FAIL "main: no force-push" on off
  if has pull_request; then
    n=$(gh api "repos/$repo/rules/branches/main" -q '[.[] | select(.type=="pull_request") | .parameters.required_approving_review_count] | max' 2>/dev/null)
    d=$(gh api "repos/$repo/rules/branches/main" -q '[.[] | select(.type=="pull_request") | .parameters.dismiss_stale_reviews_on_push] | any' 2>/dev/null)
    row PASS "main: pull request required" on on
    [ "$n" = "$reviews" ] && row PASS "main: approvals required" "$reviews" "$n" || row FAIL "main: approvals required" "$reviews" "${n:-?}"
    [ "$d" = true ] && row PASS "main: dismiss stale approvals" on on || row FAIL "main: dismiss stale approvals" on off
  else row FAIL "main: pull request required" on off; fi
fi
[ $bad = 0 ] && echo "MATCHES: ask the human to confirm this is the access they intend" || { echo "MISMATCH: fix the FAIL rows on GitHub, then run --verify again"; access_plan; }
exit $bad
