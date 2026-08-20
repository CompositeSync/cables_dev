#!/bin/bash

GREEN='\033[0;32m'
NC='\033[0m' # No Color

UPSTREAM_REMOTE="${CABLES_UPSTREAM_REMOTE:=upstream}"
UPSTREAM_BRANCH="${CABLES_UPSTREAM_BRANCH:=develop}"
SYNC_BRANCH="${CABLES_SYNC_BRANCH:=cables-develop}"
WORK_BRANCH="${CABLES_WORK_BRANCH:=dev}"

if [ "$1" = "https" ]; then
  CABLES_DEV_UPSTREAM="${CABLES_DEV_UPSTREAM:=https://github.com/cables-gl/cables_dev.git}"
  CABLES_CORE_UPSTREAM="${CABLES_CORE_UPSTREAM:=https://github.com/cables-gl/cables.git}"
  CABLES_UI_UPSTREAM="${CABLES_UI_UPSTREAM:=https://github.com/cables-gl/cables_ui.git}"
  CABLES_ELECTRON_UPSTREAM="${CABLES_ELECTRON_UPSTREAM:=https://github.com/cables-gl/cables_electron.git}"

  CABLES_CORE_REPO="${CABLES_CORE_REPO:=https://github.com/CompositeSync/cables.git}"
  CABLES_API_REPO="${CABLES_API_REPO:=https://github.com/undev-studio/cables_api.git}"
  CABLES_UI_REPO="${CABLES_UI_REPO:=https://github.com/CompositeSync/cables_ui.git}"
  CABLES_ELECTRON_REPO="${CABLES_ELECTRON_REPO:=https://github.com/CompositeSync/cables_electron.git}"
  CABLES_ASSET_LIBRARY_REPO="${CABLES_ASSET_LIBRARY_REPO:=https://github.com/cables-gl/cables-asset-library.git}"
else
  CABLES_DEV_UPSTREAM="${CABLES_DEV_UPSTREAM:=git@github.com:cables-gl/cables_dev.git}"
  CABLES_CORE_UPSTREAM="${CABLES_CORE_UPSTREAM:=git@github.com:cables-gl/cables.git}"
  CABLES_UI_UPSTREAM="${CABLES_UI_UPSTREAM:=git@github.com:cables-gl/cables_ui.git}"
  CABLES_ELECTRON_UPSTREAM="${CABLES_ELECTRON_UPSTREAM:=git@github.com:cables-gl/cables_electron.git}"

  CABLES_CORE_REPO="${CABLES_CORE_REPO:=git@github.com:CompositeSync/cables.git}"
  CABLES_API_REPO="${CABLES_API_REPO:=git@github.com:undev-studio/cables_api.git}"
  CABLES_UI_REPO="${CABLES_UI_REPO:=git@github.com:CompositeSync/cables_ui.git}"
  CABLES_ELECTRON_REPO="${CABLES_ELECTRON_REPO:=git@github.com:CompositeSync/cables_electron.git}"
  CABLES_ASSET_LIBRARY_REPO="${CABLES_ASSET_LIBRARY_REPO:=git@github.com:cables-gl/cables-asset-library.git}"
fi

COMMUNITY_BUILD=false
if [[ "$*" == *"--community"* ]]
then
    COMMUNITY_BUILD=true
fi

BASEDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

set -e
set -o pipefail

# ==============================================
# CABLES DEV
# ==============================================

echo -e ""
echo -e "${GREEN}SETUP DEV..${NC}"

git -C "${BASEDIR}" config core.autocrlf false
git -C "${BASEDIR}" remote get-url "${UPSTREAM_REMOTE}" >/dev/null 2>&1 || git -C "${BASEDIR}" remote add "${UPSTREAM_REMOTE}" "${CABLES_DEV_UPSTREAM}"
git -C "${BASEDIR}" fetch "${UPSTREAM_REMOTE}" || true
git -C "${BASEDIR}" show-ref --verify --quiet "refs/heads/${SYNC_BRANCH}" || git -C "${BASEDIR}" branch "${SYNC_BRANCH}" "origin/${SYNC_BRANCH}" 2>/dev/null || git -C "${BASEDIR}" branch "${SYNC_BRANCH}" "${UPSTREAM_REMOTE}/${UPSTREAM_BRANCH}"

# ==============================================
# CABLES API
# ==============================================

if [ "$COMMUNITY_BUILD" = "true" ]; then
  echo -e ""
  echo -e "${GREEN}SETUP API..${NC}"
  if [ ! -d "${BASEDIR}/cables_api/" ]; then
    git -C "${BASEDIR}" clone ${CABLES_API_REPO}
  fi

  git -C "${BASEDIR}/cables_api/" config core.autocrlf false
  git -C "${BASEDIR}/cables_api/" checkout develop
  git -C "${BASEDIR}/cables_api/" pull


  if [ ! -d "${BASEDIR}/cables_api/public/assets/library/" ]; then
      echo -e ""
      echo -e "${GREEN}INSTALLING DEFAULT ASSETS...${NC}";
      mkdir -p "${BASEDIR}/cables_api/public/assets/library"
      if [ -d "${BASEDIR}/cables_api/public/assets/library/.git" ]; then
        git -C "${BASEDIR}/cables_api/public/assets/library" pull
      else
        git -C "${BASEDIR}" clone ${CABLES_ASSET_LIBRARY_REPO} cables_api/public/assets/library
      fi
  fi
fi

setup_repo()
{
    local name="$1" dir="$2" clone_url="$3" upstream_url="$4"
    local repo="${BASEDIR}/${dir}"

    echo -e ""
    echo -e "${GREEN}SETUP ${name}...${NC}"

    [ -d "${repo}" ] || git -C "${BASEDIR}" clone "${clone_url}" "${dir}"

    git -C "${repo}" config core.autocrlf false
    git -C "${repo}" remote get-url "${UPSTREAM_REMOTE}" >/dev/null 2>&1 || git -C "${repo}" remote add "${UPSTREAM_REMOTE}" "${upstream_url}"
    git -C "${repo}" fetch "${UPSTREAM_REMOTE}" || true
    git -C "${repo}" show-ref --verify --quiet "refs/heads/${SYNC_BRANCH}" || git -C "${repo}" branch "${SYNC_BRANCH}" "origin/${SYNC_BRANCH}" 2>/dev/null || git -C "${repo}" branch "${SYNC_BRANCH}" "${UPSTREAM_REMOTE}/${UPSTREAM_BRANCH}"
    git -C "${repo}" checkout "${WORK_BRANCH}" 2>/dev/null || git -C "${repo}" checkout -b "${WORK_BRANCH}" "origin/${SYNC_BRANCH}"
    git -C "${repo}" pull origin "${WORK_BRANCH}" || true
}

setup_repo "CORE"     "cables"          "${CABLES_CORE_REPO}"     "${CABLES_CORE_UPSTREAM}"
setup_repo "UI"       "cables_ui"       "${CABLES_UI_REPO}"       "${CABLES_UI_UPSTREAM}"
setup_repo "ELECTRON" "cables_electron" "${CABLES_ELECTRON_REPO}" "${CABLES_ELECTRON_UPSTREAM}"

echo -e ""
echo -e "DONE"
