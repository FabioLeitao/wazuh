#!/bin/sh
# clean alpine container: install the built package and start the daemons
apk update -q
apk add -q --allow-untrusted /src/contrib/alpine/out/aport/x86_64/wazuh-agent-*.apk || exit 1
echo "== user"; id wazuh
echo "== perms"; ls -ld /var/ossec/etc /var/ossec/etc/client.keys /var/ossec/logs
sed -i 's/MANAGER_IP/127.0.0.1/' /var/ossec/etc/ossec.conf
echo "== start"; /var/ossec/bin/wazuh-control start 2>&1 | tail -8
sleep 45
echo "== status"; /var/ossec/bin/wazuh-control status
echo "== errors"; grep -E 'ERROR|CRITICAL' /var/ossec/logs/ossec.log | grep -v 'Enrollment request' | cut -c21-200 | head -10
