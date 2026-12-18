#!/bin/bash
# Día 17 - DSR-WEB: servicios con Docker Compose (node_exporter)
# Se ejecuta como root en DSR-WEB, con Docker ya instalado (Día 16).
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/naacho11/Nacho-Proyecto/dia17-compose"

echo "== 1. Carpeta del proyecto y docker-compose.yml"
install -d -m 750 /opt/dsr
wget -q -O /opt/dsr/docker-compose.yml "${REPO_RAW}/docker/web/docker-compose.yml"
cd /opt/dsr
docker compose config --quiet && echo "docker-compose.yml válido"

echo "== 2. Descargar imágenes y levantar los servicios"
docker compose pull
docker compose up -d
sleep 5

echo "== 3. Comprobación"
docker compose ps
docker image ls prom/node-exporter --format '{{.Repository}}:{{.Tag}} {{.ID}} {{.Size}}'
docker exec node-exporter node_exporter --version 2>&1 | head -1
ss -ltnp | grep ':9100'
curl -s http://10.10.20.10:9100/metrics | grep -E '^node_uname_info|^node_memory_MemTotal_bytes'
curl -sI http://10.10.20.10/ | head -1
