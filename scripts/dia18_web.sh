#!/bin/bash
# Día 18 - nodo gestionado (DSR-WEB; en el Día 20 también DSR-DB): usuario ansible con clave SSH y sudo
# Se ejecuta como root en DSR-WEB, después de dia18_mgmt.sh (que deja /tmp/ansible.pub).
set -euo pipefail

echo "== 1. sudo"
apt-get install -y sudo

echo "== 2. Usuario ansible sin contraseña (solo entra con clave)"
id ansible >/dev/null 2>&1 || adduser --disabled-password --gecos "" ansible

echo "== 3. Clave pública de DSR-MGMT"
test -s /tmp/ansible.pub
grep -q "ansible-dsr-mgmt" /tmp/ansible.pub
install -d -m 700 -o ansible -g ansible /home/ansible/.ssh
install -m 600 -o ansible -g ansible /tmp/ansible.pub /home/ansible/.ssh/authorized_keys
rm -f /tmp/ansible.pub
cut -d' ' -f1,3 /home/ansible/.ssh/authorized_keys

echo "== 4. sudo sin contraseña para ansible"
echo "ansible ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/ansible
chmod 440 /etc/sudoers.d/ansible
visudo -cf /etc/sudoers.d/ansible
id ansible
