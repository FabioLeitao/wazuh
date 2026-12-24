#!/bin/sh
set -e
apk add --no-cache -q build-base cmake linux-headers bash curl git perl python3 autoconf automake libtool pkgconf procps flex bison file expat-dev coreutils
cd /src
echo "== deps"
make -C src TARGET=agent EXTERNAL_SRC_ONLY=yes deps
echo "== build"
make -k -C src TARGET=agent EXTERNAL_SRC_ONLY=yes -j8
echo "== fim"
ls -l src/build/bin
