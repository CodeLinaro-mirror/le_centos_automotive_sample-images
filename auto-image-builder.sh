#!/bin/bash

set -e

usage() {
    echo "Usage:"
    echo "  auto-image-builder.sh [OPTION...] MAKE_ARGS"
    echo
    echo "Options:"
    echo "  -h,--help                - Display usage"
    echo "  -n,--nopull              - Don't attempt to pull new image"
    echo
}

PULL_ARG="--pull=newer"
while [[ $# -gt 0 ]]; do
  case $1 in
    -h|--help)
      usage
      exit 0
      ;;
    -n|--nopull)
      PULL_ARG=
      shift 1
      ;;
    *)
      break;
      ;;
  esac
done

if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 0
fi

SCRIPT=$(realpath "$0")
SCRIPTPATH=$(dirname "$SCRIPT")

cd "$SCRIPTPATH"

if [ "$(uname -o)" = "Darwin" ]; then
  EXEC="rm -rf /root/aib-work; cp -R "$PWD" /root/aib-work; cd /root/aib-work; cp -f /usr/bin/osbuild .; chcon system_u:object_r:install_exec_t:s0 osbuild; touch .ts; PATH=.:\$PATH make $*; find . -maxdepth 1 -type f -cnewer .ts | xargs -rt mv -t $PWD/"
  SHARE_ROOT="-v /root:/root"
else
  EXEC="cd $PWD/; make $*"
  SHARE_ROOT=
fi

podman run -v /dev:/dev -v "$PWD":"$PWD" $SHARE_ROOT --rm --privileged $PULL_ARG --security-opt label=type:unconfined_t quay.io/centos-sig-automotive/automotive-osbuild /bin/bash -c "$EXEC"

