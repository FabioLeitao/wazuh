#!/bin/sh
# run as root in a throwaway alpine container; the signing key is a local test key and is discarded
set -e
# the test signing key changes on every run, so packages from earlier runs cannot be indexed
rm -rf /src/contrib/alpine/out/aport
apk update -q
apk add -q alpine-sdk
addgroup -S wazuh; adduser -S -D -H -G wazuh wazuh
abuild-keygen -a -n
cp /root/.abuild/*.pub /etc/apk/keys/
mkdir -p /tmp/aport/wazuh-agent && cp /src/contrib/alpine/aport/* /tmp/aport/wazuh-agent/
cd /tmp/aport/wazuh-agent
export JOBS=8
abuild -F checksum
abuild -F -r -P /src/contrib/alpine/out
grep '^sha512sums' -A6 APKBUILD
