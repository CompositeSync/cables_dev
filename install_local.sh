#!/bin/bash

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

UPSTREAM_REMOTE="${CABLES_UPSTREAM_REMOTE:=upstream}"
UPSTREAM_BRANCH="${CABLES_UPSTREAM_BRANCH:=develop}"
SYNC_BRANCH="${CABLES_SYNC_BRANCH:=cables-develop}"
WORK_BRANCH="${CABLES_WORK_BRANCH:=dev}"

if [ "$1" = "https" ]; then

  CABLES_CORE_UPSTREAM="${CABLES_CORE_UPSTREAM:=https://github.com/cables-gl/cables.git}"
  CABLES_UI_UPSTREAM="${CABLES_UI_UPSTREAM:=https://github.com/cables-gl/cables_ui.git}"
  CABLES_ELECTRON_UPSTREAM="${CABLES_ELECTRON_UPSTREAM:=https://github.com/cables-gl/cables_electron.git}"

  CABLES_DEV_REPO="${CABLES_DEV_REPO:=https://github.com/CompositeSync/cables_dev.git}"
  CABLES_CORE_REPO="${CABLES_CORE_REPO:=https://github.com/CompositeSync/cables.git}"
  CABLES_API_REPO="${CABLES_API_REPO:=https://github.com/undev-studio/cables_api.git}"
  CABLES_UI_REPO="${CABLES_UI_REPO:=https://github.com/CompositeSync/cables_ui.git}"
  CABLES_ELECTRON_REPO="${CABLES_ELECTRON_REPO:=https://github.com/CompositeSync/cables_electron.git}"
  CABLES_EXTENSION_OPS_REPO="${CABLES_EXTENSION_OPS_REPO:=https://github.com/cables-gl/cables_extensionops.git}"
  CABLES_ASSET_LIBRARY_REPO="${CABLES_ASSET_LIBRARY_REPO:=https://github.com/cables-gl/cables-asset-library.git}"
else
  CABLES_CORE_UPSTREAM="${CABLES_CORE_UPSTREAM:=git@github.com:cables-gl/cables.git}"
  CABLES_UI_UPSTREAM="${CABLES_UI_UPSTREAM:=git@github.com:cables-gl/cables_ui.git}"
  CABLES_ELECTRON_UPSTREAM="${CABLES_ELECTRON_UPSTREAM:=git@github.com:cables-gl/cables_electron.git}"

  CABLES_DEV_REPO="${CABLES_DEV_REPO:=git@github.com:CompositeSync/cables_dev.git}"
  CABLES_CORE_REPO="${CABLES_CORE_REPO:=git@github.com:CompositeSync/cables.git}"
  CABLES_API_REPO="${CABLES_API_REPO:=git@github.com:undev-studio/cables_api.git}"
  CABLES_UI_REPO="${CABLES_UI_REPO:=git@github.com:CompositeSync/cables_ui.git}"
  CABLES_ELECTRON_REPO="${CABLES_ELECTRON_REPO:=git@github.com:CompositeSync/cables_electron.git}"
  CABLES_EXTENSION_OPS_REPO="${CABLES_EXTENSION_OPS_REPO:=git@github.com:cables-gl/cables_extensionops.git}"
  CABLES_ASSET_LIBRARY_REPO="${CABLES_ASSET_LIBRARY_REPO:=git@github.com:cables-gl/cables-asset-library.git}"
fi

COMMUNITY_BUILD=false
cables_electron="true";
if [[ "$*" == *"--community"* ]]
then
    COMMUNITY_BUILD=true
    cables_electron="false";
fi
export cables_electron;

CLEAN=false
if [ "$1" = "clean" ]; then
  echo -e "${RED}Attempting a clean install, this will delete stuff, please confirm by pressing any key or stop here with ctrl-c...${NC}"
	while [ true ] ; do
		read -t 3 -n 1
		if [ $? = 0 ] ; then
			CLEAN=true;
			break
		fi
	done
fi

# ==============================================
# NVM SETUP
# ==============================================

ls ~/.nvm/nvm.sh > /dev/null 2>&1

if [ "$?" -eq "0" ]; then
    echo -e "nvm FOUND...";
    if [[ `uname` == "Darwin" ]]; then
	    echo -e "DETECTED OSX...";
    else
      echo -e "ASSUMING LINUX/WSL..."
      if [ "$COMMUNITY_BUILD" = "true" ]; then
        echo -e "TRYING TO INSTALL DEPENDENCIES..."
        sudo apt-get install -y python3 gcc g++ build-essential autoconf libpng-dev nasm imagemagick
      fi
    fi
    echo -e "LOADING nodejs VERSION" `cat .nvmrc`
    source ~/.nvm/nvm.sh
    nvm install `cat .nvmrc`
    nvm use `cat .nvmrc`
    nvm use
    nvm alias default `cat .nvmrc`
else
    node --version > /dev/null 2>&1
    if [ "$?" -eq "0" ]; then
    	echo -e "${RED}nvm NOT FOUND, RUNNING FOUND nodejs WITH VERSION${NC}" `node --version` "${RED} WANTED${NC}" `cat .nvmrc`;
    else
    	echo -e "${RED}nvm NOT FOUND, nodejs NOT FOUND, PLEASE INSTALL VERSION${NC}" `cat .nvmrc`;
	exit 1
    fi
fi

set -e
set -o pipefail
npm install --no-save

echo -e ""
echo -e "${GREEN}INSTALLING SHARED...${NC}"
cd shared/
if [ "$CLEAN" = "true" ]; then
  echo -e "  ...deleting node modules";
  rm -rf node_modules/
fi
npm install --no-save
cd ..

# ==============================================
# CABLES CORE
# ==============================================

echo -e ""
echo -e "${GREEN}INSTALLING CORE...${NC}"
if [ ! -d "cables/" ]; then
  git clone ${CABLES_CORE_REPO}
fi
cd cables/
if [ "$CLEAN" = "true" ]; then
  echo -e "  ...deleting node modules";
  rm -rf node_modules/
fi

git remote get-url "${UPSTREAM_REMOTE}" > /dev/null 2>&1 || git remote add "${UPSTREAM_REMOTE}" "${CABLES_CORE_UPSTREAM}"
git fetch "${UPSTREAM_REMOTE}" || true
git show-ref --verify --quiet "refs/heads/${SYNC_BRANCH}" || git branch "${SYNC_BRANCH}" "origin/${SYNC_BRANCH}" 2>/dev/null || git branch "${SYNC_BRANCH}" "${UPSTREAM_REMOTE}/${UPSTREAM_BRANCH}"
git checkout "${WORK_BRANCH}" 2>/dev/null || git checkout -b "${WORK_BRANCH}" "origin/${SYNC_BRANCH}"
git pull origin "${WORK_BRANCH}" || true

npm install --no-save
cd ..

# ==============================================
# CABLES API
# ==============================================

if [ "$COMMUNITY_BUILD" = "true" ]; then
  echo -e ""
  echo -e "${GREEN}INSTALLING API..${NC}"
  if [ ! -d "cables_api/" ]; then
    git clone ${CABLES_API_REPO}
  fi
  cd cables_api/
  if [ "$CLEAN" = "true" ]; then
    echo -e "  ...deleting node modules";
    rm -rf node_modules/
  fi

  git checkout develop
  git pull

  npm install --no-save
  cd ..

  if [ "$CLEAN" = "true" ]; then
    echo -e "  ...deleting default assets";
    rm -rf cables_api/public/assets/library
  fi
  if [ ! -d "cables_api/public/assets/library/" ]; then
      echo -e ""
      echo -e "${GREEN}INSTALLING DEFAULT ASSETS...${NC}";
      if [ "$CLEAN" = "true" ]; then
        git clone ${CABLES_ASSET_LIBRARY_REPO} cables_api/public/assets/library
      fi
      mkdir -p cables_api/public/assets/library
      if [ -d "cables_api/public/assets/library/.git" ]; then
        git -C cables_api/public/assets/library pull
      else
        git clone ${CABLES_ASSET_LIBRARY_REPO} cables_api/public/assets/library
      fi
  fi
fi

# ==============================================
# CABLES UI
# ==============================================

echo -e ""
echo -e "${GREEN}INSTALLING UI...${NC}"
if [ ! -d "cables_ui/" ]; then
  git clone ${CABLES_UI_REPO}
fi
cd cables_ui/
if [ "$CLEAN" = "true" ]; then
  echo -e "  ...deleting node modules";
  rm -rf node_modules/
fi

git remote get-url "${UPSTREAM_REMOTE}" > /dev/null 2>&1 || git remote add "${UPSTREAM_REMOTE}" "${CABLES_UI_UPSTREAM}"
git fetch "${UPSTREAM_REMOTE}" || true
git show-ref --verify --quiet "refs/heads/${SYNC_BRANCH}" || git branch "${SYNC_BRANCH}" "origin/${SYNC_BRANCH}" 2>/dev/null || git branch "${SYNC_BRANCH}" "${UPSTREAM_REMOTE}/${UPSTREAM_BRANCH}"
git checkout "${WORK_BRANCH}" 2>/dev/null || git checkout -b "${WORK_BRANCH}" "origin/${SYNC_BRANCH}"
git pull origin "${WORK_BRANCH}" || true

npm install --no-save
cd ..

# ==============================================
# CABLES ELECTRON
# ==============================================

echo -e ""
echo -e "${GREEN}INSTALLING ELECTRON...${NC}"
if [ ! -d "cables_electron/" ]; then
  git clone ${CABLES_ELECTRON_REPO}
fi
cd cables_electron/
if [ "$CLEAN" = "true" ]; then
  echo -e "  ...deleting node modules";
  rm -rf node_modules/
fi

git remote get-url "${UPSTREAM_REMOTE}" > /dev/null 2>&1 || git remote add "${UPSTREAM_REMOTE}" "${CABLES_ELECTRON_UPSTREAM}"
git fetch "${UPSTREAM_REMOTE}" || true
git show-ref --verify --quiet "refs/heads/${SYNC_BRANCH}" || git branch "${SYNC_BRANCH}" "origin/${SYNC_BRANCH}" 2>/dev/null || git branch "${SYNC_BRANCH}" "${UPSTREAM_REMOTE}/${UPSTREAM_BRANCH}"
git checkout "${WORK_BRANCH}" 2>/dev/null || git checkout -b "${WORK_BRANCH}" "origin/${SYNC_BRANCH}"
git pull origin "${WORK_BRANCH}" || true

npm install --no-save
cd ..

# ==============================================
# BUILDING
# ==============================================

echo -e ""
echo -e "${GREEN}BUILDING SHARED...${NC}"
cd shared/
npm run build
cd ..

echo -e ""
echo -e "${GREEN}BUILDING CORE...${NC}"
cd cables/
npm run build
cd ..

if [ "$COMMUNITY_BUILD" = "true" ]; then
  echo -e ""
  echo -e "${GREEN}BUILDING API...${NC}"
  cd cables_api/
  npm run build
  cd ..
fi

echo -e ""
echo -e "${GREEN}BUILDING UI...${NC}"
cd cables_ui/
npm run build
cd ..

echo -e ""
echo -e "${GREEN}BUILDING ELECTRON...${NC}"
cd cables_electron/
npm run build
cd ..

NPM_START_CMD="'npm run watch:standalone'"
echo -e ""
if [ "$COMMUNITY_BUILD" = "true" ]; then
  NPM_START_CMD="'npm run start'"
  echo -e "${YELLOW}BEFORE YOU RUN ${NPM_START_CMD} MAKE SURE YOUR NODE VERSION MATCHES" `cat .nvmrc` "BY RUNNING 'node --version'${NC}"
else
  echo -e "${YELLOW}BEFORE YOU RUN ${NPM_START_CMD} MAKE SURE YOUR NODE VERSION MATCHES" `cat .nvmrc` "BY RUNNING 'node --version'${NC}"
  echo -e "${YELLOW}...then change into cables_electron/ and run 'npm run start' to fire up cables standalone for development${NC}"
fi
echo -e ""
