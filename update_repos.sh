#!/bin/bash -l

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

UPSTREAM_REMOTE="${CABLES_UPSTREAM_REMOTE:=upstream}"
UPSTREAM_BRANCH="${CABLES_UPSTREAM_BRANCH:=develop}"
SYNC_BRANCH="${CABLES_SYNC_BRANCH:=cables-develop}"
WORK_BRANCH="${CABLES_WORK_BRANCH:=dev}"

BASEDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

CLEAN=false
if [[ "$*" == *"--clean"* ]]; then
  CLEAN=true
fi

SYNC_ONLY=true
if [[ "$*" == *"--sync-and-merge"* ]]; then
  SYNC_ONLY=false;
fi

ls ~/.nvm/nvm.sh > /dev/null 2>&1

if [ $? -eq 0 ]
then
	echo -e "LOADING NODEJS VERSION" `cat .nvmrc`
	. ~/.nvm/nvm.sh
	nvm install `cat .nvmrc`
	nvm use `cat .nvmrc`
	nvm use
	nvm alias --no-colors default `cat .nvmrc`
else
	echo -e "NVM NOT FOUND, RUNNING NODEJS WITH VERSION" `node --version` ", WANTED" `cat .nvmrc`;
fi

set -e
set -o pipefail

FAILED=()
PUSH_NEEDED=()

sync_repo()
{
    local name="$1"
    local dir="$2"

    echo -e ""
    echo -e "${GREEN}SYNCING ${name}...${NC}"

    cd "${BASEDIR}/${dir}" || { echo -e "${RED}  ${dir}/ not found, skipping${NC}"; return 0; }

    if ! git remote get-url "${UPSTREAM_REMOTE}" > /dev/null 2>&1; then
        echo -e "${YELLOW}  no '${UPSTREAM_REMOTE}' remote - skipping${NC}"
        return 0
    fi

    git fetch origin || true
    git fetch "${UPSTREAM_REMOTE}" || true

    local start_branch
    start_branch=$(git rev-parse --abbrev-ref HEAD)

    # make sure the sync branch exists locally
    git show-ref --verify --quiet "refs/heads/${SYNC_BRANCH}" || git branch "${SYNC_BRANCH}" "origin/${SYNC_BRANCH}" 2>/dev/null || git branch "${SYNC_BRANCH}" "${UPSTREAM_REMOTE}/${UPSTREAM_BRANCH}"

    if ! git checkout "${SYNC_BRANCH}"; then
        echo -e "${RED}  cannot switch to ${SYNC_BRANCH} - commit or stash first${NC}"
        return 1
    fi

    if ! git merge --ff-only "${UPSTREAM_REMOTE}/${UPSTREAM_BRANCH}"; then
        echo -e "${RED}  ${SYNC_BRANCH} has diverged from ${UPSTREAM_REMOTE}/${UPSTREAM_BRANCH}${NC}"
        echo -e "${RED}  something was committed to the sync branch - resolve by hand${NC}"
        if ! git checkout "${start_branch}"; then
            echo -e "${RED}  could not return to ${start_branch} - you are on ${SYNC_BRANCH}${NC}"
        fi
        return 1
    fi

    # note whether the fork on github now trails your local sync branch
    if [ -n "$(git log --oneline "origin/${SYNC_BRANCH}..${SYNC_BRANCH}" 2>/dev/null)" ]; then
        PUSH_NEEDED+=("${dir}")
    fi

    if [ "${SYNC_ONLY}" = true ]; then
        if ! git checkout "${start_branch}"; then
            echo -e "${RED}  could not return to ${start_branch} - you are on ${SYNC_BRANCH}${NC}"
            return 1
        fi
        return 0
    fi

    if ! git checkout "${WORK_BRANCH}"; then
        echo -e "${RED}  cannot switch to ${WORK_BRANCH} - commit or stash first${NC}"
        return 1
    fi

    git pull origin "${WORK_BRANCH}" || true
    echo -e "  merging ${SYNC_BRANCH} into ${WORK_BRANCH}"
    if ! git merge "${SYNC_BRANCH}"; then
        echo -e "${RED}  merge conflict in ${name} - resolve, then re-run${NC}"
        return 1
    fi
}

build_repo()
{
    local name="$1"
    local dir="$2"
    [ -d "${BASEDIR}/${dir}" ] || return 0
    echo -e ""
    echo -e "${GREEN}BUILDING ${name}...${NC}"
    cd "${BASEDIR}/${dir}" || return 0
    [ "${CLEAN}" = true ] && rm -rf node_modules/
    npm install --no-save
    npm run build
}

# --- sync: cables_api is deliberately absent, it tracks upstream develop ---
sync_repo "CABLES_DEV" "."               || FAILED+=("cables_dev")
sync_repo "CORE"       "cables"          || FAILED+=("cables")
sync_repo "UI"         "cables_ui"       || FAILED+=("cables_ui")
sync_repo "ELECTRON"   "cables_electron" || FAILED+=("cables_electron")

cd "${BASEDIR}"

if [ ${#FAILED[@]} -gt 0 ]; then
    echo -e ""
    echo -e "${RED}SYNC FAILED IN: ${FAILED[*]} - not building${NC}"
    exit 1
fi

if [ "${SYNC_ONLY}" = false ]; then
    build_repo "SHARED"   "cables_shared"
    build_repo "CORE"     "cables"
    build_repo "UI"       "cables_ui"
    build_repo "ELECTRON" "cables_electron"
fi

cd "${BASEDIR}"

if [ ${#PUSH_NEEDED[@]} -gt 0 ]; then
    echo -e ""
    echo -e "${YELLOW}these forks are behind your local ${SYNC_BRANCH} - push to update them on github:${NC}"
    for d in "${PUSH_NEEDED[@]}"; do
        echo -e "  (cd ${d} && git push origin ${SYNC_BRANCH})"
    done
fi

echo -e ""
echo -e "${GREEN}DONE${NC}"
