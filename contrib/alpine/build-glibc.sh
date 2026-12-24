#!/bin/sh
# regression check: the patched tree must still build on an upstream-tested glibc platform
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq build-essential cmake curl ca-certificates git perl python3 autoconf automake libtool pkg-config procps flex bison file libexpat1-dev >/dev/null
cd /src
make -C src clean clean-deps >/dev/null 2>&1 || true
make -C src TARGET=agent EXTERNAL_SRC_ONLY=yes deps
make -k -C src TARGET=agent EXTERNAL_SRC_ONLY=yes -j8
echo "== fim"
cd src/build; LD_LIBRARY_PATH=$PWD/lib ./bin/sysinfo_test_tool --packages | grep -c '"type": *"deb"'
