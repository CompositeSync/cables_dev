#!/bin/bash
BRANCH="${1:?usage: ./co.sh <branch>}"

for repo in . cables cables_ui cables_electron cables_api; do
  [ -d "${repo}/.git" ] || continue
  echo "----- ${repo}"
  git -C "${repo}" checkout "${BRANCH}" || echo "  !! no branch ${BRANCH} in ${repo}"
done
