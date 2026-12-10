# Planificación del proyecto - 27 horas

| Día | Tarea | Máquinas encendidas | Estado |
|---|---|---|---|
| 1 | Diseño definitivo: máquinas, VLAN, IP y tecnologías | — | ✅ |
| 2 | Repositorio Git actualizado con el diseño | — | ✅ |
| 3 | VirtualBox: creación de las 4 VM y red interna `dsr-trunk` | — | ✅ |
| 4 | Instalación de pfSense CE 2.9.2 | FW | ✅ |
| 5 | Panel web de pfSense, asistente inicial y DNS | FW + MGMT | ✅ |
| 6 | VLAN 10 Gestión y DHCP | FW | ⬜ |
| 7 | VLAN 20 DMZ | FW | ⬜ |
| 8 | VLAN 30 Servicios y VLAN 40 Datos | FW | ⬜ |
| 9 | Reglas de firewall entre VLAN | FW | ⬜ |
| 10 | DSR-MGMT: instalación de Debian 13 (con Xfce) | FW + MGMT | ✅ |
| 11 | DSR-MGMT: VLAN en Debian, usuario `ansible` y SSH con claves | FW + MGMT | ⬜ |
| 12 | DSR-WEB: instalación de Debian 13 | FW + WEB | ⬜ |
| 13 | Apache 2.4 y portal web de DSR | FW + WEB | ⬜ |
| 14 | DSR-DB: instalación de Debian 13 | FW + DB | ⬜ |
| 15 | MySQL 8.4 LTS: base de datos, usuario y acceso solo desde DSR-WEB | FW + WEB + DB | ⬜ |
| 16 | Docker Engine en DSR-WEB | FW + WEB | ⬜ |
| 17 | Servicios con Docker Compose | FW + WEB | ⬜ |
| 18 | Ansible: instalación, inventario y `ansible all -m ping` | FW + MGMT + WEB | ⬜ |
| 19 | Ansible: roles `seguridad` y `firewall` | FW + MGMT + WEB | ⬜ |
| 20 | Ansible: roles `servicios_web` y `base_datos` | FW + MGMT + DB | ⬜ |
| 21 | Prometheus y node_exporter | FW + MGMT + WEB | ⬜ |
| 22 | Grafana: panel de monitorización | FW + MGMT + WEB | ⬜ |
| 23 | BorgBackup: repositorio y primera copia | FW + MGMT + DB | ⬜ |
| 24 | Scripts Bash, cron y prueba de restauración | FW + MGMT + DB | ⬜ |
| 25 | Pruebas de seguridad: aislamiento, puertos y reglas | FW + WEB + DB | ⬜ |
| 26 | Pruebas completas y corrección de errores | Según prueba | ⬜ |
| 27 | Documentación final, Git y entrega | — | ⬜ |

En el equipo de clase (ORI3) se respeta el máximo de tres máquinas
encendidas a la vez. En casa (16 GB de RAM) pueden estar las cuatro.
