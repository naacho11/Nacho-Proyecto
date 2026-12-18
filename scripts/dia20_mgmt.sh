#!/bin/bash
# Día 20 - DSR-MGMT: huella SSH de DSR-DB y copia de la clave de ansible
# Se ejecuta como root en DSR-MGMT. Pide la contraseña de nacho en DSR-DB.
set -euo pipefail
DB_IP="10.10.40.10"
su - ansible -c "ssh-keyscan -t ed25519 ${DB_IP} >> ~/.ssh/known_hosts 2>/dev/null; sort -u -o ~/.ssh/known_hosts ~/.ssh/known_hosts"
su - ansible -c "ssh-keygen -F ${DB_IP} | tail -1"
scp -o StrictHostKeyChecking=accept-new /home/ansible/.ssh/id_ed25519.pub "nacho@${DB_IP}:/tmp/ansible.pub"
echo "Clave copiada a ${DB_IP}:/tmp/ansible.pub"
