#!/bin/bash
# Run from the code repository after confirming design PR approval.
set -u

die() { printf 'STOP: %s\n' "$*" >&2; exit 1; }

[ "$#" -eq 1 ] || die "usage: design-state.sh <design-branch>"
branch=$1
case "$branch" in design/?*) ;; *) die "expected a design/<project> branch: $branch" ;; esac
git check-ref-format "refs/heads/$branch" || die "invalid design branch: $branch"

prefix=$(git -C design rev-parse --show-prefix) || die "design submodule is unavailable"
[ -z "$prefix" ] || die "design is not initialized as a Git checkout"
status=$(git -C design status --porcelain --untracked-files=all --ignore-submodules=none) || die "cannot check design status"
if [ -n "$status" ]; then
  printf '%s\n' "$status" >&2
  die "design has local changes"
fi

remote_ref="refs/remotes/origin/$branch"
git -C design fetch -q origin "+refs/heads/$branch:$remote_ref" "+refs/heads/main:refs/remotes/origin/main" \
  || die "could not fetch $branch and main from design origin"
sha=$(git -C design rev-parse --verify "$remote_ref^{commit}") || die "cannot resolve origin/$branch"
if git -C design show-ref --verify --quiet "refs/heads/$branch"; then
  git -C design merge-base --is-ancestor "refs/heads/$branch" "$sha" \
    || die "cannot fast-forward local $branch to origin/$branch (local branch is ahead or diverged)"
  git -C design checkout -q "$branch" || die "could not check out $branch"
  git -C design merge -q --ff-only "$sha" || die "could not fast-forward $branch to origin/$branch"
else
  git -C design checkout -q --track -b "$branch" "$remote_ref" || die "could not create local $branch"
fi
head=$(git -C design rev-parse HEAD) || die "cannot resolve the updated design HEAD"
[ "$head" = "$sha" ] || die "design HEAD differs from the fetched commit"
printf 'design_sha=%s\n' "$sha"
