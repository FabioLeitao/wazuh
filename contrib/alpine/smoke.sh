#!/bin/sh
# install the built agent in a throwaway container and check that the daemons start
apk add --no-cache -q build-base cmake bash procps coreutils libstdc++ >/dev/null
cd /src
USER_LANGUAGE=en USER_NO_STOP=y USER_INSTALL_TYPE=agent USER_DIR=/var/ossec USER_BINARYINSTALL=y \
USER_AGENT_MANAGER_IP=127.0.0.1 USER_ENABLE_ACTIVE_RESPONSE=n USER_ENABLE_SYSCHECK=y \
USER_ENABLE_ROOTCHECK=y USER_ENABLE_SYSCOLLECTOR=y USER_ENABLE_SCA=y ./install.sh 2>&1 | tail -15
echo "== version"; /var/ossec/bin/wazuh-control info 2>&1
echo "== libc"; ldd /var/ossec/bin/wazuh-agentd | head -8
echo "== start"; /var/ossec/bin/wazuh-control start 2>&1 | tail -12
sleep 60
echo "== status"; /var/ossec/bin/wazuh-control status 2>&1
echo "== log"; grep -E 'ERROR|CRITICAL|WARNING|syscollector|rootcheck|sca' /var/ossec/logs/ossec.log | cut -c21-220 | head -30
