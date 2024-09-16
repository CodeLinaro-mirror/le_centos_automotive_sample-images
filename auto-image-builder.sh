#!/bin/bash

set -e

usage() {
    echo "Usage:"
    echo "  auto-image-builder.sh [OPTION...] AUTOMOTIVE_IMAGE_BUILDER_ARGUMENTS"
    echo
    echo "Options:"
    echo "  -h,--help                - Display usage"
    echo "  -n,--nopull              - Don't attempt to pull new image"
    echo "  -m,--make                - use the make wrapper instead of automotive-image-builder"
    echo
}

PULL_ARG="--pull=newer"
EXEC="cd /host; automotive-image-builder $*"
while [[ $# -gt 0 ]]; do
  case $1 in
    -h|--help)
      usage
      break
      ;;
    -m|--make)
      EXEC="cd /host; make $*"
      shift 1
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

SHARE_PODMAN_MACHINE_ROOT=
if [ "$(uname -o)" = "Darwin" ]; then
    EXEC="rm -rf /root/aib-work; mkdir /root/aib-work; cp -f /usr/bin/osbuild /root/aib-work/osbuild; chcon system_u:object_r:install_exec_t:s0 /root/aib-work/osbuild; export PATH=/root/aib-work:\$PATH; export OSBUILD_BUILDDIR=/root/aib-work; $EXEC"
  SHARE_PODMAN_MACHINE_ROOT="-v /root:/root"
fi

podman run -v /dev:/dev -v "$PWD":/host $SHARE_PODMAN_MACHINE_ROOT --rm --privileged $PULL_ARG --security-opt label=type:unconfined_t quay.io/centos-sig-automotive/automotive-osbuild /bin/bash -c "$EXEC"

