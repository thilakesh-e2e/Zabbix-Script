#!/bin/bash
set -euo pipefail

# ---- CHANGE THESE ----
ZBX_SERVER_IP="<<zabbix-server-private-ip>>"
AGENT_HOSTNAME="<<new-server-hostname>>"   # must match the host name entered in the Zabbix frontend
# ----------------------

cd /root

# Zabbix 8.0 LTS repo (Ubuntu 24.04)
rm -f zabbix-release_latest+ubuntu24.04_all.deb
wget https://repo.zabbix.com/zabbix/8.0/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest+ubuntu24.04_all.deb
dpkg -i zabbix-release_latest+ubuntu24.04_all.deb
apt update

# An old agent v1 (zabbix_agentd) would hold port 10050 and block Agent 2
if systemctl list-unit-files | grep -q '^zabbix-agent\.service'; then
  echo "Old zabbix-agent (v1) found, disabling it so Agent 2 can use port 10050"
  systemctl disable --now zabbix-agent || true
fi

apt install -y zabbix-agent2 ufw

CONF=/etc/zabbix/zabbix_agent2.conf
sed -i "s|^Server=.*|Server=${ZBX_SERVER_IP}|" $CONF
sed -i "s|^ServerActive=.*|ServerActive=${ZBX_SERVER_IP}|" $CONF
sed -i "s|^Hostname=.*|Hostname=${AGENT_HOSTNAME}|" $CONF

systemctl restart zabbix-agent2
systemctl enable zabbix-agent2

# Firewall: SSH + agent port only from the Zabbix server
ufw allow OpenSSH
ufw allow from "${ZBX_SERVER_IP}" to any port 10050 proto tcp
ufw --force enable

echo "---- Agent status ----"
systemctl is-active zabbix-agent2
ss -tlnp | grep 10050
grep -E "^(Server|ServerActive|Hostname)=" $CONF
