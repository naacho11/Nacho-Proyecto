#!/bin/bash
# Día 15 - DSR-DB: MySQL 8.4 LTS, base de datos "dsr", usuario de la web
# y paso a la VLAN 40 (Datos).
# Se ejecuta como root en DSR-DB, todavía en la red provisional (con Internet).
set -euo pipefail

DB_NAME="dsr"
DB_USER="dsr_app"
WEB_IP="10.10.20.10"
DB_IP="10.10.40.10"
PASS_FILE="/root/dsr_app.pass"

echo "== 1. Paquetes previos"
apt-get update
apt-get install -y wget gnupg vlan openssl

echo "== 2. Repositorio oficial de MySQL (Oracle), rama 8.4 LTS para Debian 13"
rm -f /usr/share/keyrings/mysql.gpg
for k in RPM-GPG-KEY-mysql-2023 RPM-GPG-KEY-mysql-2025; do
    wget -q -O - "https://repo.mysql.com/${k}" | gpg --dearmor >> /usr/share/keyrings/mysql.gpg
done
echo "deb [signed-by=/usr/share/keyrings/mysql.gpg] http://repo.mysql.com/apt/debian trixie mysql-8.4-lts" \
    > /etc/apt/sources.list.d/mysql.list
apt-get update

echo "== 3. Instalar MySQL 8.4 (root de MySQL entra por socket, sin contraseña)"
DEBIAN_FRONTEND=noninteractive apt-get install -y mysql-server
mysql --version

echo "== 4. Escuchar solo en la IP de la VLAN 40"
cat > /etc/mysql/mysql.conf.d/zz-dsr.cnf <<EOF
# DataSafe Recovery: MySQL solo escucha en la VLAN 40 (Datos)
[mysqld]
bind-address = ${DB_IP}
mysqlx = OFF
EOF

echo "== 5. Base de datos y usuario de la web (solo desde ${WEB_IP})"
if [ ! -s "${PASS_FILE}" ]; then
    (umask 077; openssl rand -base64 24 | tr -d '/+=' | cut -c1-24 > "${PASS_FILE}")
fi
DB_PASS="$(cat "${PASS_FILE}")"
mysql <<EOF
CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE USER IF NOT EXISTS '${DB_USER}'@'${WEB_IP}' IDENTIFIED BY '${DB_PASS}';
GRANT SELECT, INSERT, UPDATE, DELETE ON ${DB_NAME}.* TO '${DB_USER}'@'${WEB_IP}';
CREATE TABLE IF NOT EXISTS ${DB_NAME}.contactos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    mensaje TEXT,
    creado TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
FLUSH PRIVILEGES;
EOF
echo "Contraseña de ${DB_USER} guardada en ${PASS_FILE} (solo root)."

echo "== 6. Red: VLAN 40 con IP fija ${DB_IP}"
ifdown enp0s3 || true
cat > /etc/network/interfaces <<EOF
# This file describes the network interfaces available on your system
# and how to activate them. For more information, see interfaces(5).

source /etc/network/interfaces.d/*

# The loopback network interface
auto lo
iface lo inet loopback

# Trunk hacia pfSense (sin IP, solo transporta las VLAN)
auto enp0s3
iface enp0s3 inet manual
    up ip link set dev enp0s3 up

# VLAN 40 - Datos
auto enp0s3.40
iface enp0s3.40 inet static
    address ${DB_IP}/24
    gateway 10.10.40.1
    vlan-raw-device enp0s3
EOF
echo "nameserver 10.10.40.1" > /etc/resolv.conf
ifup enp0s3
ifup enp0s3.40
sleep 3

echo "== 7. Reiniciar MySQL y comprobar"
systemctl restart mysql
ip -br a
ss -ltnp | grep -E ':3306|:33060' || true
mysql -e "SELECT user, host FROM mysql.user WHERE user='${DB_USER}'; SHOW GRANTS FOR '${DB_USER}'@'${WEB_IP}'; SHOW TABLES FROM ${DB_NAME};"
getent hosts deb.debian.org >/dev/null && echo "DNS_OK"
