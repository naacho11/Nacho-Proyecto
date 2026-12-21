# Guía de operación - DataSafe Recovery (DSR)

Cómo encender el laboratorio, aplicar la configuración, comprobar que todo
funciona, restaurar una copia y resolver los problemas conocidos.

## 1. Encender el laboratorio

1. Conectar el disco externo (las VM están en `E:\Maquinas proyecto`).
2. En VirtualBox, arrancar **DSR-FW** primero y esperar a su menú de consola.
3. Arrancar **DSR-MGMT** y uno de los servidores (**DSR-WEB** o **DSR-DB**):
   en el equipo de clase caben como máximo tres máquinas a la vez.
4. Entrar en DSR-MGMT como `nacho`, abrir un terminal y pasar a root con
   `su -` (o trabajar directamente como `ansible` con `su - ansible`).

Para cambiar de servidor sin entrar en él:

```bash
ansible web -b -m community.general.shutdown      # apaga DSR-WEB
ansible datos -b -m community.general.shutdown    # apaga DSR-DB
```

## 2. Aplicar la configuración con Ansible

Siempre como `ansible`, desde la raíz del repositorio:

```bash
su - ansible
cd /home/ansible/nacho-proyecto
git pull                                          # traer los últimos cambios
ansible all -m ping                               # los apagados darán UNREACHABLE
ansible-playbook playbooks/site.yml --limit gestion,web
ansible-playbook playbooks/site.yml --limit gestion,datos
```

`gestion` debe ir siempre en el `--limit`: el rol `backup` necesita a
DSR-MGMT para dar de alta las claves de las copias. Una segunda ejecución
tiene que terminar con `changed=0`.

Playbooks parciales:

| Playbook | Qué aplica |
|---|---|
| `base.yml` | SSH, actualizaciones automáticas, sysctl y nftables |
| `servicios.yml` | Apache, portal y Docker (web); MySQL (datos) |
| `monitorizacion.yml` | Prometheus y node_exporter |
| `grafana.yml` | Grafana y el panel DSR - Servidores |
| `backup.yml` | BorgBackup, cron, logrotate y poda |

## 3. Comprobaciones rápidas

| Qué | Cómo | Resultado esperado |
|---|---|---|
| Portal | En el anfitrión: `http://localhost:8080` | Portal de DSR |
| Métricas | En DSR-MGMT: `wget -qO- 'http://127.0.0.1:9090/api/v1/query?query=up'` | `"1"` en cada servidor encendido |
| Panel | Firefox en DSR-MGMT: `http://127.0.0.1:3000/d/dsr-servidores` | Servidores en ACTIVO |
| Copias | `ansible web,datos -b -a 'tail -n 5 /var/log/dsr-backup.log'` | `copia terminada (borg rc=0)` |
| Lista de copias | `ansible datos -b -m shell -a '. /etc/dsr-backup.env; borg list'` | Una copia por hora encendida |
| Seguridad entre VLAN | `ansible gestion,datos -b -m script -a 'scripts/dia25_pruebas.sh mgmt,db'` | `FALLOS=0` |
| Estado general | Como root en DSR-MGMT: `bash /home/ansible/nacho-proyecto/scripts/dia26_comprobaciones.sh` | node_exporter `active`, SSH sin contraseñas |

## 4. Copias de seguridad

- **Copia manual:** `ansible datos -b -a /usr/local/sbin/dsr-backup.sh`
  (o `web`).
- **Poda manual** (en DSR-MGMT, como root):
  `su borg -c /usr/local/sbin/dsr-borg-prune.sh`.
- **Restaurar un archivo** (en el servidor, como root):

  ```bash
  . /etc/dsr-backup.env
  borg list                                   # elegir la copia
  mkdir -p /var/tmp/restauracion && cd /var/tmp/restauracion
  borg extract ::dsr-db-AAAA-MM-DD_HHMM etc/hostname
  ```

- **Restaurar la base de datos** (DSR-DB, como root):

  ```bash
  borg extract ::<copia> var/backups/dsr/mysql-dsr.sql
  mysql < var/backups/dsr/mysql-dsr.sql
  ```

- **Prueba completa de restauración:**
  `ansible datos -b -m script -a scripts/dia24_prueba_restauracion.sh`
  (inserta un registro, hace copia, lo borra, lo recupera y limpia; termina
  con `RESTAURACION_OK`).

La frase de paso de cada repositorio está en `/root/.borg-passphrase` del
servidor y en `/home/ansible/.dsr-secretos/borg-<servidor>` de DSR-MGMT.
Guardar una copia fuera de las máquinas virtuales.

## 5. Problemas conocidos y soluciones

| Síntoma | Causa | Solución |
|---|---|---|
| `[FAILED] Failed to start prometheus-node-exporter` al arrancar DSR-MGMT | Arrancaba antes de que la VLAN tuviera IP | Corregido en el Día 26 (`10-dsr-red.conf`); si vuelve a pasar: `systemctl restart prometheus-node-exporter` |
| Copia con `ERROR en la copia (borg rc=2)` en el registro | DSR-MGMT estaba apagada en el minuto 15 | Normal; la siguiente copia con DSR-MGMT encendida sale bien |
| Grafana no responde justo después de instalarlo | Primer arranque: crea su base de datos (~1 min) | Esperar y comprobar `api/health` |
| DSR-MGMT no llega a las VLAN | Faltaba la ruta por la VLAN 10 | `nmcli con mod vlan10 ipv4.routes "10.10.0.0/16 10.10.10.1"` (Día 19) |
| Desde DSR-MGMT no carga `http://10.10.20.10` | pfSense solo deja 22/9100 desde gestión | Comprobar el portal desde el anfitrión (`localhost:8080`) |
| `Permission denied (publickey)` al entrar por SSH | Desde el Día 26 no se aceptan contraseñas | Usar claves; para una máquina nueva, copiar la clave por consola |
| `ansible ... UNREACHABLE` | La máquina está apagada | Encenderla o quitarla del `--limit` |

## 6. Añadir un servidor nuevo

1. Instalar Debian 13 con la VLAN que le toque (ver Días 12-14 del diario).
2. Crear el usuario `ansible` y copiar la clave pública de DSR-MGMT
   (`scripts/dia18_web.sh` sirve de guía); con SSH sin contraseñas, la clave
   se copia por consola o con un USB.
3. Añadirlo a `inventario/inventory.ini` en su grupo.
4. Abrir en pfSense solo los puertos que necesite.
5. `ansible-playbook playbooks/site.yml --limit gestion,<grupo>`.
