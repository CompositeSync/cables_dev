#!/bin/bash

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

COMMUNITY_BUILD=false
cables_electron="true";
if [[ "$*" == *"--community"* ]]
then
    COMMUNITY_BUILD=true
    cables_electron="false";
fi
export cables_electron;

CLEAN=false
if [[ "$*" == *"--clean"* ]]
then
  echo -e "${RED}Attempting a clean install, this will delete stuff, please confirm by pressing any key or stop here with ctrl-c...${NC}"
	while [ true ] ; do
		read -t 3 -n 1
		if [ $? = 0 ] ; then
			CLEAN=true;
			break
		fi
	done
fi

BASEDIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

MISSING=()

for d in cables_shared cables cables_ui cables_electron; do
    [ -f "${BASEDIR}/${d}/package.json" ] || MISSING+=("${d}")
done

if [ "${COMMUNITY_BUILD}" = "true" ] && [ ! -f "${BASEDIR}/cables_api/package.json" ]; then
    MISSING+=("cables_api")
fi

if [ ${#MISSING[@]} -gt 0 ]; then
    echo -e "${RED}missing repositories: ${MISSING[*]}${NC}"
    echo -e "${RED}run ./setup_repos.sh first${NC}"
    exit 1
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
    echo -e "LOADING nodejs VERSION"  `cat "${BASEDIR}/.nvmrc"`
    source ~/.nvm/nvm.sh
    nvm install `cat "${BASEDIR}/.nvmrc"`
    nvm use `cat "${BASEDIR}/.nvmrc"`
    nvm use
    nvm alias default `cat "${BASEDIR}/.nvmrc"`
else
    node --version > /dev/null 2>&1
    if [ "$?" -eq "0" ]; then
    	echo -e "${RED}nvm NOT FOUND, RUNNING FOUND nodejs WITH VERSION${NC}" `node --version` "${RED} WANTED${NC}" `cat "${BASEDIR}/.nvmrc"`;
    else
    	echo -e "${RED}nvm NOT FOUND, nodejs NOT FOUND, PLEASE INSTALL VERSION${NC}" `cat "${BASEDIR}/.nvmrc"`;
	exit 1
    fi
fi

set -e
set -o pipefail

install_and_build()
{
    local name="$1"
    local dir="$2"

    echo -e ""
    echo -e "${GREEN}INSTALLING ${name}...${NC}"
    cd "${BASEDIR}/${dir}"
    [ "${CLEAN}" = true ] && rm -rf node_modules/
    npm install --no-save

    echo -e "${GREEN}BUILDING ${name}...${NC}"
    npm run build
}

echo -e ""
echo -e "${GREEN}INSTALLING CABLES_DEV...${NC}"
cd "${BASEDIR}"
[ "${CLEAN}" = true ] && rm -rf node_modules/
npm install --no-save

install_and_build "SHARED"   "cables_shared"
install_and_build "CORE"     "cables"
install_and_build "UI"       "cables_ui"
install_and_build "ELECTRON" "cables_electron"

if [ "$COMMUNITY_BUILD" = "true" ]; then
    install_and_build "API" "cables_api"
fi

cd "${BASEDIR}"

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
echo -e "DONE"
