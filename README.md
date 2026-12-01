# Zabbix 8.0 LTS Deployment (Ubuntu 24.04, PostgreSQL on a separate server)

Bash scripts and notes for deploying **Zabbix 8.0 LTS** with the application and the database on **separate servers**, plus a script for onboarding new servers with **Zabbix Agent 2**.

## Architecture

```
                 +--------------------------+        +----------------------+
 Browser ------> | Zabbix server (app)      | -----> | DB server            |
   :80           | zabbix-server, nginx,    |  5432  | PostgreSQL           |
                 | php-fpm, agent2          |        | (zabbix DB + user)   |
                 +--------------------------+        +----------------------+
                       ^   |
              10051    |   | 10050
        (active checks)|   v (passive checks)
                 +--------------------------+
                 | Monitored servers        |
                 | zabbix-agent2            |
                 +--------------------------+
```

| Component | Ports | Notes |
|-----------|-------|-------|
| Frontend (nginx) | 80/tcp | Put TLS in front of it for real use |
| Zabbix server | 10051/tcp | Receives data from active agents |
| Zabbix agent2 | 10050/tcp | Polled by the Zabbix server |
| PostgreSQL | 5432/tcp | Only the Zabbix server IP is allowed |

## Repository layout

```
.
├── README.md
├── .gitignore
├── scripts/
│   ├── 01-db-server.sh        # PostgreSQL server setup
│   ├── 02-app-server.sh       # Zabbix server + frontend setup
│   └── 03-agent-install.sh    # Agent 2 on a new monitored server
└── docs/
    └── troubleshooting.md
```

## Requirements

- Ubuntu 24.04 on all servers, run scripts as `root`
- Private network connectivity between the servers
- Internet access to `repo.zabbix.com` and the Ubuntu mirrors

## Usage

Edit the variables at the top of each script (anything marked `<< >>` must be replaced), then run in this order.

### 1. DB server
```bash
sudo bash scripts/01-db-server.sh
```
Installs PostgreSQL, restricts access to the Zabbix server IP (`pg_hba.conf` + `ufw`), and creates the `zabbix` user and database.

### 2. Zabbix server
```bash
sudo bash scripts/02-app-server.sh
```
Installs Zabbix server, frontend and Agent 2, tests the DB connection, imports the schema (once), configures nginx and PHP, and opens the firewall.

Then open `http://<<zabbix-server-ip>>/` and finish the setup wizard (DB host, port `5432`, DB `zabbix`, user `zabbix`).
**Change the default `Admin` / `zabbix` password immediately.**

### 3. Add a monitored server
On the new server:
```bash
sudo bash scripts/03-agent-install.sh
```
Then in the frontend: **Data collection -> Hosts -> Create host**
- Host name: must exactly match the agent's `Hostname=`
- Group: `Linux servers`
- Template: `Linux by Zabbix agent`
- Interface: Agent, `<<new-server-private-ip>>`, port `10050`

Verify from the Zabbix server:
```bash
apt install -y zabbix-get
zabbix_get -s <<new-server-private-ip>> -k agent.ping    # expect: 1
```

## Security notes

- Never commit real passwords or IPs. The scripts contain placeholders only.
- Delete the scripts or clear shell history after running them with real values.
- `/etc/zabbix/zabbix_server.conf` holds the DB password; keep it `640 root:zabbix`.
- Restrict port `10051` to your agent/proxy subnets if possible.
- Enable HTTPS on the frontend before exposing it.

## Troubleshooting

See [docs/troubleshooting.md](docs/troubleshooting.md).
