#!/bin/bash
# Create and configure a design repo on GitHub. Safe to rerun.
# Without --apply it only checks and prints the plan; nothing is created.
set -uo pipefail
die() { echo "STOP: $*" >&2; exit 1; }
usage="usage: init-design-repo.sh --product <slug> --owner <org or user> --visibility private|public --designer <login> --product-manager <login> [--dev-team <team-slug>] [--dir <path>] [--apply]"
product= org= vis= designer= pm= team= dir= apply=
while [ $# -gt 0 ]; do
  case "$1" in
    --apply) apply=1; shift; continue ;;
    --product|--owner|--visibility|--designer|--product-manager|--dev-team|--dir) [ $# -ge 2 ] || die "$usage" ;;
    *) die "$usage" ;;
  esac
  case "$1" in
    --product) product=$2 ;; --owner) org=$2 ;; --visibility) vis=$2 ;; --designer) designer=${2#@} ;;
    --product-manager) pm=${2#@} ;; --dev-team) team=$2 ;; --dir) dir=$2 ;;
  esac
  shift 2
done
slug() { [[ "$2" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || die "$1 is missing or not a valid name: '$2'"; }
slug --product "$product"; slug --owner "$org"; slug --designer "$designer"; slug --product-manager "$pm"
[ -z "$team" ] || slug --dev-team "$team"
case "$vis" in private|public) ;; *) die "--visibility must be private or public" ;; esac
name="$product-design"; repo="$org/$name"; dir=${dir:-$PWD/$name}
scaffold="$(cd "$(dirname "$0")/../scaffolds/design-repo" && pwd)" || die "scaffold not found"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
reviews=1; [ "$(lower "$designer")" = "$(lower "$pm")" ] && reviews=0

# 1. Preflight: read-only
command -v gh >/dev/null || die "install the GitHub CLI (gh)"
gh auth status >/dev/null 2>&1 || die "run: gh auth login"
kind=$(gh api "users/$org" -q .type 2>/dev/null) || die "no GitHub account $org, or GitHub can't be reached"
for u in "$designer" "$pm"; do gh api "users/$u" >/dev/null 2>&1 || die "no GitHub user $u"; done
if [ "$kind" = Organization ]; then
  [ -n "$team" ] || die "--dev-team is needed for an organization"
  base=$(gh api "orgs/$org" -q '.default_repository_permission // ""' 2>/dev/null) || base=
  case "$base" in
    write|admin) die "$org gives every member '$base' access by default. Set the base permission to read or none first." ;;
    "") echo "WARN: can't see $org's base permission; make sure it is read or none." ;;
  esac
  gh api "orgs/$org/teams/$team" >/dev/null 2>&1 || die "team $org/$team not found, or not visible to you"
  plan=$(gh api "orgs/$org" -q '.plan.name // ""' 2>/dev/null) || plan=
else
  me=$(gh api user -q .login) || die "could not read your GitHub login"
  [ "$(lower "$me")" = "$(lower "$org")" ] || die "$org is a personal account and you are signed in as $me"
  plan=$(gh api user -q '.plan.name // ""' 2>/dev/null) || plan=
  team=
  echo "WARN: $org is a personal account. It has no teams and no read-only role: anyone you add can write,"
  echo "      and the pipeline would accept their commits as design decisions. Developers are not added."
  [ "$vis" = public ] || echo "WARN: so developers can't read this private repo unless you add them with write access."
  for u in "$designer" "$pm"; do
    [ "$(lower "$u")" = "$(lower "$org")" ] && owner_has_role=1
  done
  [ -n "${owner_has_role:-}" ] || echo "WARN: $org holds neither role but, as owner, can always write."
fi
protect=try
if [ "$vis" = private ] && [ "$plan" = free ]; then
  protect=no
  echo "WARN: $org is on GitHub's free plan, which can't protect a private repo's main."
  echo "      Setup continues without it: nothing stops a direct push or an unapproved merge to main."
fi
state=new
if out=$(gh api "repos/$repo" 2>&1); then
  if first=$(gh api "repos/$repo/contents/CLAUDE.md" -H 'Accept: application/vnd.github.raw' 2>/dev/null); then
    case "$first" in "# CLAUDE.md: system design"*) state=ready ;; *) die "$repo exists and is not a design repo" ;; esac
  elif [ "$(gh api "repos/$repo/branches" -q length 2>/dev/null)" = 0 ]; then state=empty
  else die "$repo exists and is not a design repo"; fi
else
  case "$out" in *"HTTP 404"*) ;; *) die "could not read $repo: $out" ;; esac
fi
if [ "$state" != ready ] && [ -e "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then die "$dir already exists and is not empty"; fi

main_plan="pull requests only, $reviews approval(s), no force-push, no deletion"; [ "$protect" = no ] && main_plan="NOT protected (free plan)"
cat <<PLAN
PLAN OF CHANGES
  repo         $repo ($vis) [$state]
  local folder $dir
  write        $designer (System designer), $pm (product management)
  triage       ${team:+team $org/}${team:-nobody added}
  main         $main_plan
PLAN
[ -n "$apply" ] || { echo "Nothing was changed. Rerun with --apply to create it."; exit 0; }

# 2. Repo and first commit
g() { git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }
url=${PIPELINE_GIT_URL:-https://github.com/$repo.git}
if [ "$state" = new ]; then gh repo create "$repo" "--$vis" >/dev/null || die "could not create $repo"; fi
if [ "$state" != ready ]; then
  mkdir -p "$dir" && cp -R "$scaffold/." "$dir/" && find "$dir" -name .DS_Store -delete || die "could not copy the scaffold"
  for f in CLAUDE.md prd.md; do
    sed -e "s/<product>/$product/g" \
        -e "s/^\(- \*\*System designer:\*\* @\)<github-handle>/\1$designer/" \
        -e "s/^\(- \*\*Product management:\*\* @\)<github-handle>/\1$pm/" "$dir/$f" > "$dir/$f.tmp" && mv "$dir/$f.tmp" "$dir/$f" || die "could not fill $f"
  done
  git -C "$dir" init -q -b main && git -C "$dir" add -A && git -C "$dir" commit -qm "Scaffold system design" || die "could not commit"
  git -C "$dir" remote add origin "$url" && g -C "$dir" push -q -u origin main || die "could not push. Remove $dir and rerun."
elif [ ! -e "$dir" ]; then g clone -q "$url" "$dir" || die "could not clone"; fi

# 3. Settings. Keep going on failure, so the report shows everything.
bad=0; ok() { echo "PASS: $*"; }; no() { echo "FAIL: $*"; bad=1; }
gh label create finding -R "$repo" --force >/dev/null 2>&1 && ok "label finding" || no "label finding"
for u in "$designer" "$pm"; do
  [ "$(lower "$u")" = "$(lower "$org")" ] && continue  # the owner already has access
  gh api -X PUT "repos/$repo/collaborators/$u" -f permission=push >/dev/null 2>&1 && ok "write access granted to $u" || no "write access for $u"
done
[ -z "$team" ] || { gh api -X PUT "orgs/$org/teams/$team/repos/$repo" -f permission=triage >/dev/null 2>&1 && ok "triage access for team $team" || no "triage access for team $team"; }
err=
if [ "$protect" = try ] && ! gh api "repos/$repo/rulesets" -q '.[].name' 2>/dev/null | grep -qx pipeline-main; then
  err=$(gh api -X POST "repos/$repo/rulesets" --input - 2>&1 >/dev/null <<JSON
{"name":"pipeline-main","target":"branch","enforcement":"active",
 "conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},
 "rules":[{"type":"deletion"},{"type":"non_fast_forward"},
  {"type":"pull_request","parameters":{"required_approving_review_count":$reviews,"dismiss_stale_reviews_on_push":true,
   "require_code_owner_review":false,"require_last_push_approval":false,"required_review_thread_resolution":false}}]}
JSON
) || echo "      $err"
fi

# 4. Read back
if [ "$(gh api "repos/$repo/rulesets" -q '.[] | select(.name=="pipeline-main") | .enforcement' 2>/dev/null)" = active ]; then ok "main is protected"
elif [ "$protect" = no ]; then echo "WARN: main is NOT protected (free plan). After upgrading, rerun to protect it."
else case "$err" in
  *[Uu]pgrade*) echo "WARN: main is NOT protected: this GitHub plan does not support it for a private repo. After upgrading, rerun to protect it." ;;
  *) no "main is NOT protected" ;; esac
fi
if writers=$(gh api --paginate "repos/$repo/collaborators" -q '.[] | select(.permissions.push) | .login' 2>/dev/null); then
  for w in $writers; do
    case "$(lower "$w")" in "$(lower "$designer")"|"$(lower "$pm")") ;;
      *) echo "WARN: $w can also write (owners and admins always can)" ;; esac
  done
  for u in "$designer" "$pm"; do
    printf '%s\n' "$writers" | grep -qix -- "$u" && ok "$u can write" || echo "PENDING: $u has not accepted the invitation"
  done
else no "could not read who has write access"; fi
[ $bad = 0 ] && echo "DONE: $repo is created; read any WARN and PENDING lines above" || echo "INCOMPLETE: fix the FAIL lines and rerun"
exit $bad
