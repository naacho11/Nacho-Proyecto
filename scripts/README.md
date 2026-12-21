# Scripts del proyecto

Hay dos tipos de scripts:

- **Scripts de montaje (Días 13-20):** los pasos de instalación que se
  hicieron a mano antes de tener Ansible. Hoy los roles hacen lo mismo de
  forma idempotente; estos scripts se conservan como registro de cómo se
  montó cada máquina. No hace falta volver a ejecutarlos.
- **Scripts de pruebas (Días 24-26):** se usan en el día a día para
  comprobar que la infraestructura funciona.

| Script | Día | Dónde | Para qué |
|---|---|---|---|
| `dia13_dsr_web.sh` | 13 | DSR-WEB (root) | Portal, VirtualHost de Apache y paso a la VLAN 20 |
| `dia15_dsr_db.sh` | 15 | DSR-DB (root) | MySQL 8.4, base `dsr`, usuario `dsr_app` y paso a la VLAN 40 |
| `dia16_docker_web.sh` | 16 | DSR-WEB (root) | Docker Engine y Compose desde el repositorio oficial |
| `dia17_compose_web.sh` | 17 | DSR-WEB (root) | node_exporter con Docker Compose |
| `dia18_mgmt.sh` | 18 | DSR-MGMT (root) | Ansible, clon del repositorio y envío de la clave a DSR-WEB |
| `dia18_web.sh` | 18, 20 | DSR-WEB / DSR-DB (root) | Usuario `ansible` con clave SSH y sudo |
| `dia20_mgmt.sh` | 20 | DSR-MGMT (root) | Huella SSH de DSR-DB y envío de la clave |
| `dia24_prueba_restauracion.sh` | 24 | DSR-DB, vía Ansible | Copia, borrado y restauración de un registro de MySQL (`RESTAURACION_OK`) |
| `dia25_pruebas.sh` | 25 | Cada servidor, vía Ansible o consola | Matriz de conexiones permitidas/bloqueadas entre VLAN |
| `dia26_comprobaciones.sh` | 26 | DSR-MGMT (root) | node_exporter, SSH efectivo (`sshd -T`), Prometheus y registros de copias |

Uso de los scripts de pruebas (desde DSR-MGMT, usuario `ansible`, raíz del
repositorio):

```bash
ansible datos -b -m script -a scripts/dia24_prueba_restauracion.sh
ansible gestion,datos -b -m script -a 'scripts/dia25_pruebas.sh mgmt,db'
ansible gestion,web -b -m script -a 'scripts/dia25_pruebas.sh mgmt,web'
```

`dia25_pruebas.sh` recibe la lista de máquinas encendidas y omite las
pruebas contra las apagadas.
