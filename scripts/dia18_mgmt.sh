#!/bin/bash
# Día 18 - DSR-MGMT (nodo de control): Ansible, repositorio y envío de la clave a DSR-WEB
# Se ejecuta como root en DSR-MGMT (entrando con nacho y "su -").
set -euo pipefail

RAMA="dia18-ansible"
REPO="https://github.com/naacho11/Nacho-Proyecto.git"
WEB_IP="10.10.20.10"

echo "== 1. Paquetes: Ansible, Git y sudo"
apt-get update
apt-get install -y ansible git sudo openssh-client
ansible --version | head -1

echo "== 2. sudo sin contraseña para el usuario ansible"
echo "ansible ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/ansible
chmod 440 /etc/sudoers.d/ansible
visudo -cf /etc/sudoers.d/ansible

echo "== 3. Repositorio del proyecto en /home/ansible/nacho-proyecto"
if [ -d /home/ansible/nacho-proyecto/.git ]; then
    su - ansible -c "cd ~/nacho-proyecto && git fetch -q origin && git checkout -q ${RAMA} && git pull -q"
else
    su - ansible -c "git clone -q -b ${RAMA} ${REPO} ~/nacho-proyecto"
fi
su - ansible -c "cd ~/nacho-proyecto && git log --oneline -1"

echo "== 4. Huella SSH de DSR-WEB en known_hosts de ansible"
su - ansible -c "ssh-keyscan -t ed25519 ${WEB_IP} >> ~/.ssh/known_hosts 2>/dev/null; sort -u -o ~/.ssh/known_hosts ~/.ssh/known_hosts"
su - ansible -c "ssh-keygen -F ${WEB_IP} | tail -1"

echo "== 5. Copiar la clave pública de ansible a DSR-WEB (pide la contraseña de nacho en DSR-WEB)"
scp -o StrictHostKeyChecking=accept-new /home/ansible/.ssh/id_ed25519.pub "nacho@${WEB_IP}:/tmp/ansible.pub"
echo "Clave copiada a ${WEB_IP}:/tmp/ansible.pub"
