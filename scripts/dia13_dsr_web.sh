#!/bin/bash
# Día 13 - DSR-WEB: Apache 2.4, portal de DSR y paso a la VLAN 20 (DMZ)
# Se ejecuta como root en DSR-WEB, con Apache ya instalado:
#   apt-get install -y apache2 wget
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/naacho11/Nacho-Proyecto/dia13-apache-portal"
DOCROOT="/var/www/dsr"
SERVER_NAME="www.dsr.lan"

echo "== 1. Paquete vlan (etiquetado 802.1Q con ifupdown)"
apt-get install -y vlan

echo "== 2. Portal en ${DOCROOT}"
install -d -m 755 "${DOCROOT}"
wget -q -O "${DOCROOT}/index.html" "${REPO_RAW}/web/index.html"
chown -R root:www-data "${DOCROOT}"
chmod 644 "${DOCROOT}/index.html"

echo "== 3. VirtualHost (plantillas/apache_dsr.conf.j2 con las variables de general.yml)"
cat > /etc/apache2/sites-available/dsr.conf <<EOF
# VirtualHost del portal DataSafe Recovery
# Generado a mano a partir de plantillas/apache_dsr.conf.j2 (Día 13)

<VirtualHost *:80>
    ServerName ${SERVER_NAME}
    DocumentRoot ${DOCROOT}

    <Directory ${DOCROOT}>
        Options -Indexes +FollowSymLinks
        AllowOverride None
        Require all granted
    </Directory>

    # Cabeceras básicas de seguridad
    Header always set X-Content-Type-Options "nosniff"
    Header always set X-Frame-Options "SAMEORIGIN"

    ErrorLog \${APACHE_LOG_DIR}/dsr_error.log
    CustomLog \${APACHE_LOG_DIR}/dsr_access.log combined
</VirtualHost>
EOF

echo "== 4. Ocultar versión de Apache"
sed -i 's/^ServerTokens .*/ServerTokens Prod/; s/^ServerSignature .*/ServerSignature Off/' \
    /etc/apache2/conf-available/security.conf

echo "== 5. Activar módulo headers y sitio dsr, desactivar el sitio por defecto"
a2enmod headers
a2ensite dsr
a2dissite 000-default
apache2ctl configtest
systemctl reload apache2

echo "== 6. Red: VLAN 20 con IP fija 10.10.20.10"
ifdown enp0s3 || true
cat > /etc/network/interfaces <<'EOF'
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

# VLAN 20 - DMZ
auto enp0s3.20
iface enp0s3.20 inet static
    address 10.10.20.10/24
    gateway 10.10.20.1
    vlan-raw-device enp0s3
EOF
echo "nameserver 10.10.20.1" > /etc/resolv.conf
ifup enp0s3
ifup enp0s3.20

echo "== 7. Comprobación"
ip -br a
ip route
apache2ctl -S
curl -sI http://10.10.20.10/ 2>/dev/null || wget -S -O /dev/null http://10.10.20.10/ 2>&1 | head -12
