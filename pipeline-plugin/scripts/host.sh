# Git host layer for the init scripts. Source it, then call host_init <link> [github|gitlab|other].
# GitHub (gh) and GitLab (glab) can read access back; any other host can't, so its answers are "?"
# and the human confirms those rows. Roles are normalized to: none read triage write maintain admin.
# shellcheck shell=bash

host_init() {
  local link=$1 kind=${2:-} rest
  link=${link%/}
  case "$link" in
    https://*|http://*) rest=${link#*://}; HOST_DOMAIN=${rest%%/*}; REPO_PATH=${rest#*/} ;;
    git@*:*) rest=${link#git@}; HOST_DOMAIN=${rest%%:*}; REPO_PATH=${rest#*:} ;;
    ssh://*) rest=${link#ssh://}; rest=${rest#*@}; HOST_DOMAIN=${rest%%/*}; HOST_DOMAIN=${HOST_DOMAIN%%:*}; REPO_PATH=${rest#*/} ;;
    *) return 1 ;;
  esac
  REPO_PATH=${REPO_PATH%.git}
  [[ "$REPO_PATH" =~ ^[A-Za-z0-9][A-Za-z0-9_.-]*(/[A-Za-z0-9][A-Za-z0-9_.-]*)+$ ]] && [ -n "$HOST_DOMAIN" ] || return 1
  REPO_NAME=${REPO_PATH##*/}; REPO_NS=${REPO_PATH%/*}
  if [ -z "$kind" ]; then
    case "$HOST_DOMAIN" in github.com) kind=github ;; gitlab.com|gitlab.*|*.gitlab.*) kind=gitlab ;; *) kind=other ;; esac
  fi
  HOST_KIND=$kind
  case "$link" in https://*|http://*) GIT_URL="https://$HOST_DOMAIN/$REPO_PATH.git" ;; *) GIT_URL=$link ;; esac
  WEB="https://$HOST_DOMAIN/$REPO_PATH"
  case "$HOST_KIND" in
    github) [ "$HOST_DOMAIN" = github.com ] || export GH_HOST=$HOST_DOMAIN
            [ "$(printf '%s' "$REPO_PATH" | tr -cd / | wc -c)" -eq 1 ] || return 1 ;;
    gitlab) export GITLAB_HOST=$HOST_DOMAIN; PID=$(printf '%s' "$REPO_PATH" | sed 's|/|%2F|g') ;;
    other) ;; *) return 1 ;;
  esac
}

host_label() { case "$HOST_KIND" in github) echo GitHub ;; gitlab) echo GitLab ;; *) echo "$HOST_DOMAIN" ;; esac; }

# git with the host's own credentials (gh for GitHub; the user's git setup elsewhere)
host_git() {
  if [ "$HOST_KIND" = github ]; then git -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; else git "$@"; fi
}

host_cli_ready() { # prints a STOP reason, or nothing
  case "$HOST_KIND" in
    github) command -v gh >/dev/null || { echo "install the GitHub CLI (gh)"; return; }
            gh auth status >/dev/null 2>&1 || echo "run: gh auth login" ;;
    gitlab) command -v glab >/dev/null || { echo "install the GitLab CLI (glab)"; return; }
            command -v jq >/dev/null || { echo "install jq"; return; }
            glab auth status >/dev/null 2>&1 || echo "run: glab auth login --hostname $HOST_DOMAIN" ;;
  esac
}

_gl() { glab api "$@" 2>/dev/null; }
_glrole() { case "$1" in 50|40) echo admin ;; 30) echo write ;; 20) echo triage ;; 10|15|5) echo read ;; *) echo none ;; esac; }

host_me() {
  case "$HOST_KIND" in
    github) gh api user -q .login 2>/dev/null ;;
    gitlab) _gl user | jq -r .username ;;
    *) echo "?" ;;
  esac
}

# repo state from git alone: empty | <first line of CLAUDE.md> ; non-zero if unreachable
host_repo_state() {
  local refs tmp first
  refs=$(host_git ls-remote "$GIT_URL" 2>&1) || { echo "$refs"; return 1; }
  [ -z "$refs" ] && { echo empty; return 0; }
  tmp=$(mktemp -d) || return 1
  if host_git clone -q --depth 1 "$GIT_URL" "$tmp/r" 2>/dev/null && [ -f "$tmp/r/CLAUDE.md" ]; then first=$(cat "$tmp/r/CLAUDE.md"); else first=content; fi
  rm -rf "$tmp"; printf '%s\n' "$first"
}

# read one file of a branch with git alone (works on any host)
host_read_file() { # branch path; 0 read, 1 unreadable, 2 absent on the branch
  local tmp entry out rc=1
  tmp=$(mktemp -d) || return 1
  if host_git clone -q --depth 1 -b "$1" "$GIT_URL" "$tmp/r" 2>/dev/null \
    && entry=$(git -C "$tmp/r" ls-tree HEAD -- "$2" 2>/dev/null); then
    if [ -z "$entry" ]; then
      rc=2
    elif out=$(cat "$tmp/r/$2" 2>/dev/null); then
      rc=0
    fi
  fi
  rm -rf "$tmp"
  [ "$rc" != 0 ] || printf '%s\n' "$out"
  return "$rc"
}

host_visibility() {
  case "$HOST_KIND" in
    github) gh api "repos/$REPO_PATH" -q 'if .private then "private" else "public" end' 2>/dev/null ;;
    gitlab) _gl "projects/$PID" | jq -r .visibility ;;
    *) echo "?" ;;
  esac
}

host_ns_kind() { # org | user | ?
  case "$HOST_KIND" in
    github) case "$(gh api "users/$REPO_NS" -q .type 2>/dev/null)" in Organization) echo org ;; User) echo user ;; *) echo "?" ;; esac ;;
    gitlab) case "$(_gl "projects/$PID" | jq -r .namespace.kind)" in group) echo org ;; user) echo user ;; *) echo "?" ;; esac ;;
    *) echo "?" ;;
  esac
}

host_user_exists() {
  case "$HOST_KIND" in
    github) gh api "users/$1" >/dev/null 2>&1 ;;
    gitlab) [ "$(_gl "users?username=$1" | jq length)" = 1 ] ;;
    *) return 0 ;;
  esac
}

host_role() { # user -> normalized role, "" if unreadable (no right to read), "?" if the host can't tell
  local id
  case "$HOST_KIND" in
    github) gh api "repos/$REPO_PATH/collaborators/$1/permission" -q '.role_name' 2>/dev/null | sed 's/^push$/write/' ;;
    gitlab) id=$(_gl "users?username=$1" | jq -r '.[0].id // empty'); [ -n "$id" ] || { echo none; return; }
            _glrole "$(_gl "projects/$PID/members/all/$id" | jq -r '.access_level // 0')" ;;
    *) echo "?" ;;
  esac
}

host_team_exists() {
  case "$HOST_KIND" in
    github) gh api "orgs/$REPO_NS/teams/$1" >/dev/null 2>&1 ;;
    gitlab) _gl "groups/$(printf '%s' "$1" | sed 's|/|%2F|g')" >/dev/null ;;
    *) return 0 ;;
  esac
}

host_team_role() {
  local p
  case "$HOST_KIND" in
    github) p=$(gh api "repos/$REPO_PATH/teams" -q ".[] | select(.slug==\"$1\") | .permission" 2>/dev/null) || { echo "?"; return; }
            case "$p" in pull) echo read ;; push) echo write ;; "") echo none ;; *) echo "$p" ;; esac ;;
    gitlab) local sh inh=0
            sh=$(_gl "projects/$PID" | jq -r --arg g "$1" '[.shared_with_groups[]? | select(.group_full_path==$g) | .group_access_level] | max // 0')
            host_team_inherited "$1" && inh=$(_gl "groups/$(printf '%s' "$1" | sed 's|/|%2F|g')/members/all?per_page=100" | jq -r '[.[].access_level] | min // 0')
            _glrole "$( [ "$inh" -gt "$sh" ] && echo "$inh" || echo "$sh")" ;;
    *) echo "?" ;;
  esac
}

host_team_inherited() { # GitLab: the repo sits in the team's group, so members carry their group roles (lowest one counts)
  [ "$HOST_KIND" = gitlab ] && case "$REPO_NS" in "$1"|"$1"/*) return 0 ;; esac; return 1
}

host_writers() { # "login:role" per person who can push; "?" if unknown
  case "$HOST_KIND" in
    github) local w out=
            w=$(gh api --paginate "repos/$REPO_PATH/collaborators" -q '.[] | select(.permissions.push) | .login' 2>/dev/null) || { echo "?"; return; }
            for u in $w; do out="$out $u:$(host_role "$u")"; done; echo "${out# }" ;;
    gitlab) _gl "projects/$PID/members/all?per_page=100" | jq -r '[.[] | select(.access_level>=30) | "\(.username):\(.access_level)"] | join(" ")' \
              | sed -e 's/:50/:admin/g' -e 's/:40/:maintain/g' -e 's/:30/:write/g' ;;
    *) echo "?" ;;
  esac
}

host_base_permission() { # GitHub organizations only
  [ "$HOST_KIND" = github ] && gh api "orgs/$REPO_NS" -q '.default_repository_permission // ""' 2>/dev/null
}

host_free_private() { # true if branch protection is impossible on this plan
  local plan
  [ "$HOST_KIND" = github ] && [ "$(host_visibility)" = private ] || return 1
  if [ "$(host_ns_kind)" = org ]; then plan=$(gh api "orgs/$REPO_NS" -q '.plan.name // ""' 2>/dev/null)
  else plan=$(gh api user -q '.plan.name // ""' 2>/dev/null); fi
  [ "$plan" = free ]
}

# branch protection, normalized: "pr_only no_force no_delete approvals dismiss", each 0/1/N, "?" unknown, "na" not on this plan
host_branch() {
  local b=$1 j
  case "$HOST_KIND" in
    github) j=$(gh api "repos/$REPO_PATH/rules/branches/$b" 2>/dev/null) || { echo "? ? ? ? ?"; return; }
            printf '%s' "$j" | jq -r '[ (any(.[]; .type=="pull_request")|if . then 1 else 0 end),
                (any(.[]; .type=="non_fast_forward")|if . then 1 else 0 end),
                (any(.[]; .type=="deletion")|if . then 1 else 0 end),
                ([.[] | select(.type=="pull_request") | .parameters.required_approving_review_count] | max // 0),
                (any(.[]; .type=="pull_request" and .parameters.dismiss_stale_reviews_on_push)|if . then 1 else 0 end) ] | map(tostring) | join(" ")' ;;
    gitlab) j=$(_gl "projects/$PID/protected_branches/$(printf '%s' "$b" | sed 's|/|%2F|g')") || { echo "0 0 0 0 0"; return; }
            local pr nf ap ds r
            pr=$(printf '%s' "$j" | jq -r 'if ([.push_access_levels[]?.access_level] | all(.==0)) then 1 else 0 end')
            nf=$(printf '%s' "$j" | jq -r 'if .allow_force_push then 0 else 1 end')
            if r=$(_gl "projects/$PID/approval_rules"); then ap=$(printf '%s' "$r" | jq -r '[.[].approvals_required] | max // 0')
              ds=$(_gl "projects/$PID/approvals" | jq -r 'if .reset_approvals_on_push then 1 else 0 end')
            else ap=na ds=na; fi
            echo "$pr $nf 1 $ap $ds" ;;
    *) echo "? ? ? ? ?" ;;
  esac
}

host_create_label() { # 0 created or exists, 1 failed, 2 not possible on this host
  case "$HOST_KIND" in
    github) gh label create "$1" -R "$REPO_PATH" --force >/dev/null 2>&1 ;;
    gitlab) _gl -X POST "projects/$PID/labels" -f name="$1" -f color='#d73a4a' >/dev/null \
              || [ "$(_gl "projects/$PID/labels?search=$1" | jq --arg n "$1" '[.[] | select(.name==$n)] | length')" = 1 ] ;;
    *) return 2 ;;
  esac
}

host_design_pr_draft() { # branch -> false (approved) | true (draft) | none | "?" unknown
  local d
  case "$HOST_KIND" in
    github) d=$(gh pr list -R "$REPO_PATH" --head "$1" --state open --json isDraft -q '.[0].isDraft' 2>/dev/null) || { echo "?"; return; } ;;
    gitlab) d=$(_gl "projects/$PID/merge_requests?state=opened&source_branch=$(printf '%s' "$1" | sed 's|/|%2F|g')" | jq -r 'if length == 0 then empty else (.[0].draft | tostring) end') || { echo "?"; return; } ;;
    *) echo "?"; return ;;
  esac
  [ "$d" = null ] && d=
  echo "${d:-none}"
}

# where the human sets things, per host
host_howto() { # item args...
  local s="$WEB/settings" gl="$WEB/-"
  case "$HOST_KIND:$1" in
    github:ruleset) # name target rules
      echo "     $s/rules > New branch ruleset: name $2, enforcement Active, no bypass list, target: $3;"
      echo "     rules: $4" ;;
    gitlab:protect) # branch push merge force
      echo "     $gl/settings/repository > Protected branches: $2, Allowed to merge: $4, Allowed to push and merge: $3, Allowed to force push: off" ;;
    gitlab:approvals)
      echo "     $gl/settings/merge_requests > Merge request approvals: $2 approval(s) required; Remove all approvals when commits are added: on (GitLab Premium)" ;;
    github:team) echo "     $s/access > Add teams: $2, role $3" ;;
    gitlab:team) echo "     $gl/project_members > Invite a group: $2, role $3" ;;
    github:people) echo "     $s/access > Add people: $2, role $3" ;;
    gitlab:people) echo "     $gl/project_members > Invite members: $2, role $3" ;;
    other:*) ;;  # no settings links on an unknown host: the step line says what to set
  esac
}

# role names as each host calls them
host_role_name() { # write | triage
  case "$HOST_KIND:$1" in github:write) echo Write ;; github:triage) echo Triage ;; gitlab:write) echo Developer ;; gitlab:triage) echo Reporter ;;
    other:write) echo "a role that can push branches" ;; other:triage) echo "a role that can open and label issues but not push" ;; esac
}
