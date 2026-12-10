# Diario del proyecto - DataSafe Recovery (DSR)

Registro de lo realizado en cada jornada: objetivo, pasos, comandos,
problemas encontrados, soluciones y capturas. Sirve de base para la
memoria final.

Las capturas se guardan en `documentacion/capturas/` con el formato
`diaXX_descripcion.png`.

---

## Día 1 — Preparación y diseño definitivo

**Fecha:** 29/11/2026 · **Lugar:** casa

**Objetivo:** definir qué se va a construir antes de instalar nada.

**Decisiones tomadas:**

- Se parte de la arquitectura de la Tarea 10 (VLAN 10/20/30/40) y de la
  tabla de tecnologías definitivas: VirtualBox, Debian 13, pfSense CE,
  Apache 2.4, MySQL 8, Docker y Docker Compose, Ansible y Bash,
  Prometheus y Grafana, BorgBackup y Git.
- Se reduce el laboratorio a **4 máquinas virtuales** para que sea viable
  en el equipo de clase (ORI3), con un máximo de 3 encendidas a la vez:
  - **DSR-FW** (pfSense): firewall, router y VLAN.
  - **DSR-MGMT** (Debian 13, VLAN 10, 10.10.10.10): Ansible, Prometheus,
    Grafana y repositorio de BorgBackup.
  - **DSR-WEB** (Debian 13, VLAN 20, 10.10.20.10): Apache y Docker.
  - **DSR-DB** (Debian 13, VLAN 40, 10.10.40.10): MySQL.
- Apache y MySQL se separan en máquinas distintas para que la DMZ y la red
  de datos estén realmente aisladas por el firewall, como indica el diseño
  de la Tarea 10. Las copias se guardan en DSR-MGMT, fuera del servidor
  de datos.
- La VLAN 30 se crea en pfSense y queda reservada.
- Red en VirtualBox: pfSense con un adaptador NAT (WAN) y otro en la red
  interna `dsr-trunk`, por la que viajan las 4 VLAN etiquetadas (802.1Q).
  Motivo: VirtualBox solo permite 4 adaptadores desde la interfaz gráfica
  y harían falta 5 (WAN + 4 VLAN).
- Se valoraron alternativas a pfSense (OPNsense, Debian con nftables) y se
  mantiene pfSense por estar ya documentado y por su gestión web.
- MySQL 8.0 no tiene paquetes para Debian 13; se utilizará **MySQL 8.4
  LTS** desde el repositorio APT oficial de MySQL.

**Equipo de trabajo en casa:** Windows 10, 16 GB de RAM, SSD de 500 GB
(60 GB libres) y HDD de 1 TB. VirtualBox instalado y virtualización
habilitada. Las máquinas virtuales se guardan en el HDD
(`D:\DSR-Lab\VMs`) y las ISO en `D:\DSR-Lab\ISO`.

**Capturas:**
- [ ] `dia01_arquitectura.png` — esquema y tabla de máquinas.
- [ ] `dia01_isos.png` — carpeta con las ISO descargadas.

---

## Día 2 — Repositorio Git

**Fecha:** 29/11/2026 · **Lugar:** casa

**Objetivo:** organizar el repositorio con el diseño definitivo.

**Trabajo realizado:**

- Revisión del repositorio de la Tarea 12: tenía la estructura de carpetas
  pero los archivos estaban vacíos y el README nombraba tecnologías
  descartadas (Proxmox, Debian 12, Nextcloud, PostgreSQL).
- Actualización del README con las tecnologías y máquinas definitivas.
- Inventario de Ansible con los grupos `gestion`, `web` y `datos`.
- Playbook `site.yml` organizado por grupos y roles.
- Variables comunes (`general.yml`) y sensibles (`vault.yml`, pendiente de
  cifrar con Ansible Vault).
- Plantilla de Apache (`apache_dsr.conf.j2`) en lugar de la de Nginx.
- Nuevos roles `base_datos` y `backup`.
- `ansible.cfg` en la raíz para que Ansible encuentre el inventario y los
  roles.

**Problema encontrado:** al comprobar el playbook con
`ansible-playbook playbooks/site.yml --syntax-check`, Ansible no
encontraba los roles porque busca la carpeta `roles/` junto al playbook.
**Solución:** archivo `ansible.cfg` con `roles_path = roles`.

**Comprobación:**

```bash
ansible-playbook playbooks/site.yml --syntax-check
ansible-inventory --graph
```

**Capturas:**
- [ ] `dia02_repositorio.png` — página principal del repositorio.
- [ ] `dia02_commits.png` — historial de commits.
- [ ] `dia02_readme.png` — README con la tabla de máquinas.

---

## Día 3 — Creación de las máquinas virtuales en VirtualBox

**Fecha:** 10/12/2026 · **Lugar:** clase (equipo ORI3-FP-54221)

**Objetivo:** crear en VirtualBox las cuatro máquinas del laboratorio y su
red interna.

**Equipo de clase:** Windows 11, 16 GB de RAM, disco C: con unos 85 GB
libres, VirtualBox 7.2. Con 16 GB de RAM se pueden encender las cuatro
máquinas a la vez (unos 7 GB en total).

**Máquinas creadas** (en `C:\Users\ignherllo\VirtualBox VMs\VMs FP\`):

| VM | Tipo en VirtualBox | RAM | CPU | Disco (VDI dinámico) | Red |
|---|---|---|---|---|---|
| DSR-FW | BSD / FreeBSD (64-bit) | 1024 MB | 1 | 10 GB | Adaptador 1: NAT · Adaptador 2: red interna `dsr-trunk` |
| DSR-MGMT | Linux / Debian 12 (64-bit) | 2048 MB | 2 | 25 GB | Adaptador 1: red interna `dsr-trunk` |
| DSR-WEB | Linux / Debian 12 (64-bit) | 2048 MB | 2 | 20 GB | Adaptador 1: red interna `dsr-trunk` |
| DSR-DB | Linux / Debian 12 (64-bit) | 2048 MB | 1 | 20 GB | Adaptador 1: red interna `dsr-trunk` |

- Todos los adaptadores son Intel PRO/1000 MT Desktop.
- Los adaptadores de la red interna `dsr-trunk` tienen el modo promiscuo en
  "Permetre-ho tot" para que pasen las tramas etiquetadas 802.1Q.
- EFI desactivado en todas las máquinas.

**Incidencia:** VirtualBox 7.2 no tiene todavía un perfil "Debian 13".
**Solución:** se usa el perfil "Debian 12 Bookworm (64-bit)", que solo
define el hardware virtual recomendado y es válido para instalar Debian 13.

**ISO montadas en el lector óptico de cada máquina:**

- DSR-FW: `netgate-installer-v1.2-RELEASE-amd64.iso` (instalador de pfSense).
  Se descargó comprimido (`.iso.gz`) y se descomprimió con "Extraer todo"
  del Explorador de Windows, ya que el equipo no tiene 7-Zip ni WinRAR.
- DSR-MGMT, DSR-WEB y DSR-DB: `debian-13.8.0-amd64-netinst.iso`.

**Capturas:**
- [ ] `dia03_vms_creadas.png` — lista de máquinas en VirtualBox.
- [ ] `dia03_fw_red.png` — red de DSR-FW (NAT + `dsr-trunk`).
- [ ] `dia03_resumen_vm.png` — detalle de una máquina Debian.
