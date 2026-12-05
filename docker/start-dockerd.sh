#!/usr/bin/env bash
# ------------------------------------------------------------------
# Startet den eigenen Docker-Daemon der Sandbox (INSTALL_DOCKER=true).
# Laeuft als root; entrypoint.sh ruft es per "sudo -n" auf, freigegeben
# ueber /etc/sudoers.d/91-dockerd. Nimmt keine Argumente entgegen.
#
# Die Daten liegen unter /var/lib/docker, einem tmpfs aus compose.yaml:
# Images und Container sind nach jedem Neustart der Sandbox weg.
# ------------------------------------------------------------------
set -euo pipefail

LOG=/var/log/dockerd.log
SOCK=/var/run/docker.sock

say() { printf 'start-dockerd: %s\n' "$*" >&2; }

[ "$(id -u)" = "0" ] || { say "muss als root laufen"; exit 1; }
command -v dockerd >/dev/null 2>&1 || { say "dockerd fehlt (INSTALL_DOCKER=false?)"; exit 1; }

# Laeuft der Daemon schon, gibt es nichts zu tun
if docker -H "unix://$SOCK" info >/dev/null 2>&1; then
  exit 0
fi

# Ohne CAP_SYS_ADMIN (Bit 21) ist der Container nicht privilegiert -
# dann kann dockerd weder mounten noch Netzwerke anlegen.
capeff="$(awk '/^CapEff:/ {print $2}' /proc/self/status)"
if [ $(( 0x$capeff >> 21 & 1 )) -ne 1 ]; then
  say "Container ist nicht privilegiert - Docker bleibt aus."
  say "INSTALL_DOCKER=true in der .env setzen und ./sandbox.sh rebuild ausfuehren."
  exit 1
fi

# cgroup v2: Prozesse in eine Untergruppe verschieben, damit dockerd die
# Controller fuer eigene Container freigeben darf (wie im Image docker:dind)
if [ -f /sys/fs/cgroup/cgroup.controllers ]; then
  mkdir -p /sys/fs/cgroup/init
  xargs -rn1 < /sys/fs/cgroup/cgroup.procs > /sys/fs/cgroup/init/cgroup.procs 2>/dev/null || :
  sed -e 's/ / +/g' -e 's/^/+/' < /sys/fs/cgroup/cgroup.controllers \
    > /sys/fs/cgroup/cgroup.subtree_control 2>/dev/null || :
fi

# Reste eines frueheren Laufs: /var/run liegt nicht im tmpfs und
# uebersteht "./sandbox.sh restart"
rm -f /var/run/docker.pid "$SOCK"
rm -rf /var/run/docker/containerd

# Vom Terminal geloest starten, damit der Daemon das Ende von sudo uebersteht
setsid dockerd --group docker </dev/null >>"$LOG" 2>&1 &

for _ in $(seq 1 30); do
  if docker -H "unix://$SOCK" info >/dev/null 2>&1; then
    exit 0
  fi
  sleep 1
done

say "Daemon antwortet nach 30 s nicht - siehe $LOG"
exit 1
