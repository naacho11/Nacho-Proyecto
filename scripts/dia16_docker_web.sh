#!/bin/bash
# Día 16 - DSR-WEB: Docker Engine y Docker Compose desde el repositorio oficial de Docker
# Se ejecuta como root en DSR-WEB (VLAN 20, con salida a Internet por 80/443).
set -euo pipefail

echo "== 1. Quitar paquetes que chocan con Docker (si existen)"
for p in docker.io docker-doc docker-compose podman-docker containerd runc; do
    apt-get remove -y "$p" >/dev/null 2>&1 || true
done

echo "== 2. Clave y repositorio oficial de Docker para Debian 13 (trixie)"
apt-get update
apt-get install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable" \
    > /etc/apt/sources.list.d/docker.list
apt-get update

echo "== 3. Instalar Docker Engine, CLI, containerd y los plugins buildx y compose"
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker

echo "== 4. Comprobación"
docker version --format 'Cliente {{.Client.Version}} / Servidor {{.Server.Version}}'
docker compose version
systemctl is-active docker
docker run --rm hello-world | head -4
ip -br a | grep -E 'enp0s3|docker0'
curl -sI http://10.10.20.10/ | head -1
