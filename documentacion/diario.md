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

---

## Día 4 — Instalación de pfSense CE

**Fecha:** 10/12/2026 · **Lugar:** clase (ORI3)

**Objetivo:** instalar pfSense en DSR-FW y comprobar que arranca con la
WAN y la LAN funcionando.

**Pasos realizados (Netgate Installer v1.2):**

1. Arranque de DSR-FW desde la ISO del Netgate Installer y aceptación del
   aviso de copyright.
2. Opción *Install pfSense*.
3. **WAN:** `em0` (MAC 08:00:27:64:fc:fd, adaptador 1 NAT), modo DHCP.
4. **LAN:** `em1` (MAC 08:00:27:07:bb:41, adaptador 2 `dsr-trunk`), IP
   estática 192.168.1.1/24 con DHCP 192.168.1.100–199. Se mantiene esta LAN
   sin etiquetar de forma provisional para acceder al panel web e instalar
   los servidores; las VLAN se crearán en los días 6 a 8.
5. Validación de suscripción: no hay pfSense Plus, se elige **Install CE**.
6. Sistema de archivos **ZFS**, esquema **GPT**, vdev *Stripe* sobre el disco
   `ada0` de 10 GB.
7. Versión instalada: **pfSense CE 2.9.2** (actual). El instalador descargó
   179 paquetes (unos 300 MB) desde Internet.
8. Al terminar se eligió *Halt*, se expulsó la ISO desde *Dispositius →
   Unitats òptiques* y se reinició la máquina para arrancar desde el disco.

**Resultado:** pfSense 2.9.2-RELEASE arranca correctamente:

```text
WAN (wan) -> em0 -> v4/DHCP4: 10.0.2.15/24
LAN (lan) -> em1 -> v4: 192.168.1.1/24
```

**Incidencias:**

- El ping a 8.8.8.8 desde la consola (opción 7) da 100 % de pérdida, aunque
  hay salida a Internet (la instalación descargó los paquetes por HTTPS).
  Motivo: el NAT de VirtualBox en Windows no reenvía ICMP sin permisos de
  administrador y/o la red del centro lo filtra. No afecta al proyecto; la
  conectividad se comprobará por HTTP/DNS.
- Al escribir texto en la consola de la máquina virtual con el teclado
  español, algunos caracteres no llegan bien. Hay que revisar la
  distribución de teclado de la consola.

**Capturas:**
- [ ] `dia04_wan_lan.png` — selección de interfaces en el instalador.
- [ ] `dia04_instalacion.png` — descarga e instalación de paquetes.
- [ ] `dia04_consola.png` — consola de pfSense con WAN y LAN.

---

## Día 4 (cont.) — Instalación de Debian 13 en DSR-MGMT

**Fecha:** 10/12/2026 · **Lugar:** clase (ORI3)

**Decisión de diseño:** DSR-MGMT actúa como **estación de administración**
de la VLAN 10 con un entorno gráfico mínimo (Xfce) y navegador. Desde ella
se gestiona el panel web de pfSense y, más adelante, Grafana. DSR-WEB y
DSR-DB se instalan sin entorno gráfico. Se descartó usar una máquina ajena
al proyecto para acceder al panel de pfSense.

**Preparación:** memoria de vídeo de DSR-MGMT ampliada de 16 a 128 MB.

**Instalación (modo texto):**

- Idioma español, ubicación España, teclado español.
- Red por DHCP desde la LAN provisional de pfSense: IP 192.168.1.100,
  puerta de enlace y DNS 192.168.1.1.
- Nombre de máquina `dsr-mgmt`, dominio `dsr.local`.
- Usuario `nacho` (Nacho Herrero) y contraseña de root establecidas por el
  alumno (no se registran en el repositorio).
- Zona horaria: Península.
- Particionado guiado con **LVM** en todo el disco (grupo `dsr-mgmt-vg`,
  volumen raíz ext4 y swap), todo en una partición.
- Réplica: deb.debian.org. Sin proxy. Sin popularity-contest.
- Programas: entorno de escritorio **Xfce**, **servidor SSH** y utilidades
  estándar.

**Incidencia — DNS:** el instalador no podía acceder a la réplica de Debian.
Diagnóstico desde el intérprete del instalador:

```text
ip r                      -> default via 192.168.1.1 (correcto)
cat /etc/resolv.conf      -> nameserver 192.168.1.1
wget http://deb.debian.org -> se queda en "Resolving deb.debian.org..."
```

**Causa:** el DNS Resolver de pfSense (Unbound) funciona por defecto en modo
resolución, consultando directamente a los servidores raíz, y la red del
centro bloquea esas consultas DNS salientes.

**Solución temporal:** usar como DNS el servidor DNS del NAT de VirtualBox
(10.0.2.3), alcanzable a través de pfSense. Se editó `/etc/resolv.conf` del
instalador y se copió a `/target/etc/resolv.conf`. Tras el cambio,
`wget http://deb.debian.org` devolvió `200 OK` y la instalación continuó.

**Solución definitiva (pendiente, día 5):** activar en pfSense el modo
reenvío (*forwarding*) del DNS Resolver para que use el DNS de la WAN.

**Final de la instalación:** GRUB instalado en `/dev/sda`. El instalador
expulsó la ISO automáticamente. DSR-MGMT arranca Debian 13 con el entorno
gráfico Xfce (pantalla de inicio de sesión LightDM).

**Capturas:**
- [ ] `dia04_mgmt_programas.png` — selección de programas (Xfce + SSH).
- [ ] `dia04_mgmt_dns.png` — diagnóstico del DNS en el intérprete.
- [ ] `dia04_mgmt_login.png` — pantalla de inicio de sesión de DSR-MGMT.
- [x] `dia04_mgmt_escritorio.png` — escritorio Xfce de DSR-MGMT con el usuario nacho.

---

## Día 5 — Panel web de pfSense, asistente inicial y DNS

**Fecha:** 10/12/2026 · **Lugar:** clase (ORI3)

**Objetivo:** acceder al panel web de pfSense desde DSR-MGMT, completar el
asistente inicial y dejar resuelto el problema de DNS.

**Acceso al panel:** desde Firefox en DSR-MGMT a `https://192.168.1.1`.
El navegador avisa de que el certificado es autofirmado
(`MOZILLA_PKIX_ERROR_SELF_SIGNED_CERT`), lo cual es normal en pfSense; se
acepta al tratarse del propio firewall en la red interna.

**Asistente inicial (Setup Wizard):**

| Paso | Valor |
|---|---|
| Hostname | `dsr-fw` |
| Dominio | `dsr.lan` |
| DNS | Sin servidores manuales; *Override DNS* activado (usa el DNS de la WAN) |
| Servidor de hora | `2.pfsense.pool.ntp.org` |
| Zona horaria | `Europe/Madrid` |
| WAN | DHCP (NAT de VirtualBox); *Block RFC1918* y *Block bogon* activados |
| LAN | 192.168.1.1/24 (provisional hasta crear las VLAN) |
| Usuario `admin` | Contraseña por defecto cambiada por el alumno |

**Cambio de dominio:** se sustituye `dsr.local` por **`dsr.lan`**. pfSense
desaconseja `.local` porque está reservado para mDNS (Avahi), que Debian con
escritorio instala por defecto, y provocaría conflictos de resolución.
Actualizado en `variables/general.yml`. DSR-MGMT se instaló con el dominio
`dsr.local`; se corregirá al configurar su red definitiva.

**Solución definitiva del DNS** (*Services → DNS Resolver*):

- **Enable Forwarding Mode:** activado. Unbound deja de consultar a los
  servidores raíz (bloqueados por la red del centro) y reenvía las consultas
  al DNS obtenido por la WAN (10.0.2.3, el DNS del NAT de VirtualBox).
- **DNSSEC:** desactivado, porque el DNS de reenvío puede no devolver los
  datos DNSSEC y las consultas fallarían.
- **Register DHCP leases in the DNS Resolver:** activado, para resolver por
  nombre los equipos que reciben IP por DHCP.

**Comprobación:** desde Firefox en DSR-MGMT se abre `www.debian.org` por
nombre correctamente.

**Pendiente:** pfSense avisa de que el servidor DHCP ISC ha llegado al final
de su vida útil. Se cambiará el motor DHCP a **Kea** (*System → Advanced →
Networking*) al configurar el DHCP de las VLAN.

**Capturas:**
- [ ] `dia05_wizard_general.png` — hostname y dominio.
- [ ] `dia05_dashboard.png` — Dashboard de pfSense con WAN y LAN.
- [ ] `dia05_dns_forwarding.png` — DNS Resolver con reenvío activado.
- [ ] `dia05_prueba_dns.png` — www.debian.org cargado en DSR-MGMT.

---

## Día 6 — VLAN 10 Gestión y DHCP en pfSense

**Fecha:** 16/12/2026 · **Lugar:** clase (ORI3)

**Objetivo:** crear la VLAN 10 (Gestión) en pfSense sobre el trunk
`dsr-trunk`, darle su interfaz con IP propia y un servidor DHCP.

**Máquinas encendidas:** DSR-FW y DSR-MGMT (esta última como estación de
administración, en la LAN provisional 192.168.1.0/24).

**Incidencia previa — DSR-FW inaccesible:** VirtualBox mostraba DSR-FW como
"No s'hi pot accedir" (`VERR_PATH_NOT_FOUND`). La máquina está registrada en
`E:\Maquinas proyecto\DSR-FW\DSR-FW.vbox` y la unidad E: no estaba conectada
al equipo. **Solución:** conectar la unidad E: y pulsar *Actualitza* en el
gestor de VirtualBox; la máquina volvió a estar disponible con su
configuración intacta (NAT + `dsr-trunk`, disco de 10 GB).

**1. Crear la VLAN** (*Interfaces → Assignments → VLANs → Add*):

| Campo | Valor |
|---|---|
| Parent Interface | `em1` (lan, trunk `dsr-trunk`) |
| VLAN Tag | `10` |
| Descripción | `Gestion` |

El desplegable propone por defecto `em0` (WAN); hay que cambiarlo a `em1`,
porque el trunk está en el adaptador 2.

**2. Asignar la VLAN como interfaz** (*Interface Assignments → Add*): la
VLAN 10 aparece como `OPT1` (`em1.10`). Se configura así:

| Campo | Valor |
|---|---|
| Enable | activado |
| Descripción | `GESTION` |
| IPv4 Configuration Type | Static IPv4 |
| IPv4 Address | `10.10.10.1/24` |
| IPv4 Upstream gateway | None (es una red interna) |

Tras *Save* y *Apply Changes*, pfSense confirma que los cambios se aplicaron.

**3. DHCP con Kea** (pendiente del Día 5): en *System → Advanced →
Networking* se cambia el *Server Backend* de ISC DHCP (obsoleto) a **Kea
DHCP**.

En *Services → DHCP Server → GESTION*:

- Servidor DHCP activado en la interfaz GESTION.
- Rango de direcciones: `10.10.10.100` – `10.10.10.199`.
- Puerta de enlace y DNS por defecto: `10.10.10.1` (la propia interfaz).
- Las IP de los servidores del diseño (DSR-MGMT `10.10.10.10`) quedan fuera
  del rango DHCP.

**Comprobación** (*Status → Interfaces*):

```text
GESTION Interface (opt1, em1.10)
Status: up
IPv4 Address: 10.10.10.1
Subnet mask IPv4: 255.255.255.0
```

La LAN provisional (`em1`, 192.168.1.1/24) sigue funcionando: el panel web
se mantiene accesible desde DSR-MGMT.

**Estado y pendiente:**

- La interfaz GESTION todavía no tiene reglas de firewall, por lo que pfSense
  bloquea de momento el tráfico entrante por ella. Las reglas se crean en el
  Día 9.
- DSR-MGMT continúa en la LAN provisional hasta el Día 11, cuando se
  configurará su interfaz `enp0s3.10` en la VLAN 10.
- Las VLAN 20, 30 y 40 se crean en los Días 7 y 8.

**Capturas:**
- [ ] `dia06_vlan_creada.png` — lista de VLAN con la VLAN 10 sobre `em1`.
- [ ] `dia06_interfaz_gestion.png` — configuración de la interfaz GESTION.
- [ ] `dia06_dhcp_kea.png` — Server Backend con Kea DHCP.
- [ ] `dia06_dhcp_gestion.png` — servidor DHCP de GESTION con el rango.
- [ ] `dia06_estado_interfaces.png` — Status → Interfaces con GESTION up.

## Día 7 — VLAN 20 DMZ en pfSense

**Fecha:** 16/12/2026 · **Lugar:** clase (ORI3)

**Objetivo:** crear la VLAN 20 (DMZ) en pfSense sobre el trunk `dsr-trunk`,
con su interfaz, su IP y un servidor DHCP, igual que se hizo con la VLAN 10.

**Máquinas encendidas:** DSR-FW y DSR-MGMT (estación de administración, en
la LAN provisional 192.168.1.0/24).

**1. Crear la VLAN** (*Interfaces → Assignments → VLANs → Add*):

| Campo | Valor |
|---|---|
| Parent Interface | `em1` (lan, trunk `dsr-trunk`) |
| VLAN Tag | `20` |
| Descripción | `DMZ` |

Como el desplegable vuelve a proponer `em0` (WAN), hay que cambiarlo a
`em1`. La lista de VLAN muestra ahora la VLAN 10 (`Gestion`) y la VLAN 20
(`DMZ`), las dos sobre `em1`.

**2. Asignar la VLAN como interfaz** (*Interface Assignments → Add*): la
VLAN 20 aparece como `OPT2` (`em1.20`). Se configura así:

| Campo | Valor |
|---|---|
| Enable | activado |
| Descripción | `DMZ` |
| IPv4 Configuration Type | Static IPv4 |
| IPv4 Address | `10.10.20.1/24` |
| IPv4 Upstream gateway | None (es una red interna) |

Tras *Save* y *Apply Changes*, pfSense confirma que los cambios se aplicaron.

**3. DHCP con Kea** (*Services → DHCP Server → DMZ*):

- Servidor DHCP activado en la interfaz DMZ (backend Kea DHCP, ya elegido
  en el Día 6).
- Subred `10.10.20.0/24`.
- Rango de direcciones: `10.10.20.100` – `10.10.20.199`.
- Puerta de enlace y DNS por defecto: `10.10.20.1` (la propia interfaz).
- La IP de DSR-WEB según el diseño (`10.10.20.10`) queda fuera del rango
  DHCP.

Tras *Save* y *Apply Changes*, pfSense confirma que los cambios se aplicaron.

**Comprobación** (*Status → Interfaces*):

```text
DMZ Interface (opt2, em1.20)
Status: up
IPv4 Address: 10.10.20.1
Subnet mask IPv4: 255.255.255.0
```

**Estado y pendiente:**

- La interfaz DMZ todavía no tiene reglas de firewall, por lo que pfSense
  bloquea de momento el tráfico entrante por ella. Las reglas se crean en el
  Día 9.
- DSR-WEB no está encendida ni configurada todavía; no se ha probado el
  DHCP con ningún cliente de la VLAN 20.
- Las VLAN 30 y 40 se crean en el Día 8.

**Capturas:**
- [ ] `dia07_vlan_creada.png` — lista de VLAN con la VLAN 20 sobre `em1`.
- [ ] `dia07_interfaz_dmz.png` — configuración de la interfaz DMZ.
- [ ] `dia07_dhcp_dmz.png` — servidor DHCP de DMZ con el rango.
- [ ] `dia07_estado_interfaces.png` — Status → Interfaces con DMZ up.

## Día 8 — VLAN 30 Servicios y VLAN 40 Datos en pfSense

**Fecha:** 16/12/2026 · **Lugar:** clase (ORI3)

**Objetivo:** crear las dos VLAN que faltan (30 Servicios y 40 Datos) sobre
el trunk `dsr-trunk`, con su interfaz, su IP y su servidor DHCP, siguiendo el
mismo procedimiento de los Días 6 y 7.

**Máquinas encendidas:** DSR-FW y DSR-MGMT (estación de administración, en
la LAN provisional 192.168.1.0/24).

**1. Crear las VLAN** (*Interfaces → Assignments → VLANs → Add*), con
Parent Interface `em1` (el desplegable vuelve a proponer `em0`, hay que
cambiarlo):

| VLAN Tag | Descripción |
|---|---|
| `30` | `Servicios` |
| `40` | `Datos` |

La lista de VLAN muestra ahora las cuatro VLAN del diseño (10, 20, 30 y 40)
sobre `em1`.

**2. Asignar las VLAN como interfaces** (*Interface Assignments → Add*):
la VLAN 30 aparece como `OPT3` (`em1.30`) y la VLAN 40 como `OPT4`
(`em1.40`). Configuración de cada una:

| Campo | SERVICIOS (OPT3) | DATOS (OPT4) |
|---|---|---|
| Enable | activado | activado |
| Descripción | `SERVICIOS` | `DATOS` |
| IPv4 Configuration Type | Static IPv4 | Static IPv4 |
| IPv4 Address | `10.10.30.1/24` | `10.10.40.1/24` |
| IPv4 Upstream gateway | None | None |

Tras *Save* y *Apply Changes* en cada una, pfSense confirma que los cambios
se aplicaron.

**3. DHCP con Kea** (*Services → DHCP Server*), en cada interfaz:

| Interfaz | Subred | Rango DHCP |
|---|---|---|
| SERVICIOS | `10.10.30.0/24` | `10.10.30.100` – `10.10.30.199` |
| DATOS | `10.10.40.0/24` | `10.10.40.100` – `10.10.40.199` |

Servidor DHCP activado en ambas, con puerta de enlace y DNS por defecto en
la propia interfaz (`10.10.30.1` y `10.10.40.1`). La IP de DSR-DB según el
diseño (`10.10.40.10`) queda fuera del rango DHCP. Tras *Save* y *Apply
Changes* pfSense confirma que los cambios se aplicaron.

**Comprobación** (*Status → Interfaces*):

```text
SERVICIOS Interface (opt3, em1.30)   Status: up   IPv4: 10.10.30.1   Mask: 255.255.255.0
DATOS Interface (opt4, em1.40)       Status: up   IPv4: 10.10.40.1   Mask: 255.255.255.0
```

**Estado y pendiente:**

- Las cuatro VLAN (GESTION, DMZ, SERVICIOS y DATOS) ya existen en pfSense
  con su IP y su DHCP. Ninguna tiene todavía reglas de firewall, por lo que
  pfSense bloquea el tráfico entrante por ellas. Las reglas entre VLAN se
  crean en el Día 9.
- DSR-WEB y DSR-DB no están encendidas ni configuradas; el DHCP de las
  VLAN 20, 30 y 40 no se ha probado con ningún cliente.

**Capturas:**
- [ ] `dia08_vlans_creadas.png` — lista de VLAN con las cuatro sobre `em1`.
- [ ] `dia08_asignacion_interfaces.png` — Interface Assignments con las cinco interfaces.
- [ ] `dia08_dhcp_servicios_datos.png` — servidores DHCP de SERVICIOS y DATOS con sus rangos.
- [ ] `dia08_estado_interfaces.png` — Status → Interfaces con SERVICIOS y DATOS up.

---

## Día 9 — Reglas de firewall entre VLAN

**Fecha:** 16/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** crear las reglas de firewall de las cuatro VLAN según la tabla
de `arquitectura.md` §4, con política de denegar por defecto.
**Máquinas encendidas:** DSR-FW, DSR-MGMT (para acceder al panel).

**1. Alias** (*Firewall → Aliases*), para que las reglas sean legibles:

| Alias | Tipo | Valor |
|---|---|---|
| `DSR_MGMT` | Host | `10.10.10.10` |
| `DSR_WEB` | Host | `10.10.20.10` |
| `DSR_DB` | Host | `10.10.40.10` |
| `VLANS_INTERNAS` | Network | `10.10.10.0/24`, `10.10.20.0/24`, `10.10.30.0/24`, `10.10.40.0/24` |
| `PUERTOS_WEB` | Port | `80`, `443` |

**2. Reglas por interfaz** (*Firewall → Rules*). pfSense evalúa las reglas en
la interfaz por la que entra el tráfico, gana la primera que coincide y el
resto se bloquea.

GESTION (VLAN 10), todas *Pass*:

| # | Proto | Destino | Puerto | Descripción |
|---|---|---|---|---|
| 1 | TCP | `VLANS_INTERNAS` | 22 | SSH a las VLAN |
| 2 | TCP | `VLANS_INTERNAS` | 9100 | métricas 9100 a las VLAN |
| 3 | TCP | This Firewall (self) | 443 | panel web 443 |
| 4 | TCP/UDP | This Firewall (self) | 53 | DNS al firewall |
| 5 | TCP | `!VLANS_INTERNAS` (invertido) | `PUERTOS_WEB` | internet 80 443 |

DMZ (VLAN 20):

| # | Acción | Origen → Destino | Puerto | Descripción |
|---|---|---|---|---|
| 1 | Pass TCP | `DSR_WEB` → `DSR_DB` | 3306 | web a mysql |
| 2 | Pass TCP | `DSR_WEB` → `DSR_MGMT` | 22 | web a mgmt ssh (Borg) |
| 3 | Block | cualquiera → GESTION subnets | — | bloquear dmz a gestion |
| 4 | Block | cualquiera → DATOS subnets | — | bloquear dmz a datos |
| 5 | Pass TCP/UDP | cualquiera → This Firewall | 53 | DNS al firewall |
| 6 | Pass TCP | cualquiera → `!VLANS_INTERNAS` | `PUERTOS_WEB` | internet 80 443 |

SERVICIOS (VLAN 30):

| # | Acción | Destino | Puerto | Descripción |
|---|---|---|---|---|
| 1 | Pass TCP/UDP | This Firewall | 53 | DNS al firewall |
| 2 | Pass TCP | `!VLANS_INTERNAS` | `PUERTOS_WEB` | internet 80 443 |

DATOS (VLAN 40):

| # | Acción | Origen → Destino | Puerto | Descripción |
|---|---|---|---|---|
| 1 | Pass TCP | `DSR_DB` → `DSR_MGMT` | 22 | db a mgmt ssh (Borg) |
| 2 | Pass TCP/UDP | cualquiera → This Firewall | 53 | DNS al firewall |
| 3 | Pass TCP | cualquiera → `!VLANS_INTERNAS` | `PUERTOS_WEB` | internet 80 443 |

Tras *Apply Changes* pfSense confirma que los cambios se aplicaron y las
reglas se recargan.

**Decisiones:**

- "Internet" se implementa como destino invertido `!VLANS_INTERNAS`
  (cualquier destino que no sea una VLAN interna) con los puertos 80/443.
- Se añade DNS (53) hacia el propio firewall porque los clientes usan
  pfSense como DNS; no estaba en la tabla original.
- Las reglas Block de DMZ van antes de las de salida a Internet, y lo que no
  coincide con ninguna regla queda bloqueado por la denegación por defecto.
- La regla WAN → `DSR_WEB` (80/443) y su NAT se dejan para los Días 12-13.
- Las reglas de LAN (192.168.1.0/24, provisional) no se tocan: DSR-MGMT
  administra pfSense por ahí hasta el Día 11.

**Estado y pendiente:**

- Reglas creadas y aplicadas, pero **sin probar**: DSR-WEB y DSR-DB todavía
  no están configuradas, así que no hay tráfico real que las ejercite.
- La comprobación funcional (SSH desde MGMT, MySQL desde WEB, bloqueo
  DMZ → GESTION) se hará cuando las máquinas estén en sus VLAN.

**Capturas:**
- [ ] `dia09_alias.png` — Firewall → Aliases con los cinco alias.
- [ ] `dia09_reglas_gestion.png` — reglas de GESTION.
- [ ] `dia09_reglas_dmz.png` — reglas de DMZ.
- [ ] `dia09_reglas_servicios_datos.png` — reglas de SERVICIOS y DATOS.

---

## Día 11 — DSR-MGMT: VLAN en Debian, usuario `ansible` y SSH con claves

**Fecha:** 16/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** dejar DSR-MGMT en la VLAN 10 con su IP definitiva y preparar el
usuario `ansible` con acceso SSH por clave.
**Máquinas encendidas:** DSR-FW, DSR-MGMT.

**1. VLAN 10 en Debian.** DSR-MGMT gestiona la red con NetworkManager
(`/etc/network/interfaces` solo contiene `lo`) y `enp0s3` tenía únicamente la
IP provisional `192.168.1.100/24` de la LAN. Se añade la VLAN 10 sobre
`enp0s3` sin tocar la conexión LAN:

```bash
nmcli con add type vlan con-name vlan10 ifname enp0s3.10 dev enp0s3 id 10 \
  ip4 10.10.10.10/24 gw4 10.10.10.1
nmcli con mod vlan10 ipv4.dns 10.10.10.1
nmcli con up vlan10
```

| Parámetro | Valor |
|---|---|
| Interfaz | `enp0s3.10` (VLAN 10 sobre `enp0s3`) |
| IP | `10.10.10.10/24` |
| Puerta de enlace y DNS | `10.10.10.1` (pfSense, interfaz GESTION) |

La conexión queda guardada en NetworkManager, así que persiste tras reiniciar.

**Comprobación:**

```text
enp0s3        UP   192.168.1.100/24
enp0s3.10@enp0s3  UP   10.10.10.10/24
```

- `ping 10.10.10.1` **no responde**, y es lo esperado: las reglas de GESTION
  (Día 9) solo permiten TCP, no ICMP.
- `https://10.10.10.1` desde Firefox de DSR-MGMT conecta con el panel de
  pfSense (solo aparece el aviso de certificado autofirmado), lo que confirma
  que la VLAN 10 y la regla del puerto 443 funcionan.
- `http://10.10.10.1` (puerto 80) no conecta, como corresponde a las reglas.

**2. Usuario `ansible`.** El usuario `nacho` no tiene `sudo` en DSR-MGMT (el
instalador solo definió la contraseña de root), así que el usuario se crea
desde `root` con `su -`:

```bash
adduser --disabled-password --gecos "" ansible
```

Sin contraseña: solo se podrá entrar con clave SSH.

**3. Clave SSH.** Desde `root`, como `ansible`:

```bash
install -d -m 700 -o ansible -g ansible /home/ansible/.ssh
su -s /bin/bash ansible -c 'ssh-keygen -t ed25519 -N "" -C ansible-dsr-mgmt \
  -f /home/ansible/.ssh/id_ed25519'
install -m 600 -o ansible -g ansible /home/ansible/.ssh/id_ed25519.pub \
  /home/ansible/.ssh/authorized_keys
```

Clave `ed25519` sin frase de paso (para que Ansible pueda usarla sin
intervención). La clave pública se autoriza en la propia DSR-MGMT para probar.

**Comprobación:**

```text
su -s /bin/bash ansible -c 'ssh -o BatchMode=yes -l ansible localhost hostname'
dsr-mgmt
```

Entra sin contraseña (`BatchMode=yes` impide pedirla), por lo que la
autenticación por clave funciona.

**Estado y pendiente:**

- La IP provisional `192.168.1.100` sigue activa y no se ha retirado: se
  conserva mientras DSR-MGMT administre pfSense por la LAN. Cuando se
  confirme que todo funciona por la VLAN 10 se podrá retirar.
- `ansible` aún no existe en DSR-WEB ni DSR-DB (se creará al instalarlas) y su
  clave pública hay que copiarla allí. `ansible` tampoco tiene `sudo` todavía:
  se configurará en los días de Ansible (18-20).

**Capturas:**
- [ ] `dia11_nmcli_vlan10.png` — creación de la conexión `vlan10` y `ip -br a` con `enp0s3.10`.
- [ ] `dia11_pfsense_por_vlan.png` — panel de pfSense abierto en `https://10.10.10.1` desde DSR-MGMT.
- [ ] `dia11_ssh_clave.png` — prueba SSH de `ansible` a localhost con `hostname`.

---

## Día 12 — DSR-WEB: instalación de Debian 13

**Fecha:** 16/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** instalar Debian 13 en DSR-WEB, sin entorno gráfico.
**Máquinas encendidas:** DSR-FW y DSR-WEB (DSR-MGMT se apagó antes de
empezar, según la planificación).

**Instalación (modo texto, ISO `debian-13.8.0-amd64-netinst.iso`):**

- Idioma español, ubicación España, teclado español.
- Red por DHCP desde la LAN provisional de pfSense (`dsr-trunk` sin etiquetar),
  como en DSR-MGMT.
- Nombre de máquina `dsr-web`, dominio `dsr.local`.
- Contraseña de root y usuario `nacho` (Nacho Herrero) establecidos por el
  alumno (no se registran en el repositorio).
- Particionado guiado con **LVM** en todo el disco de 20 GB (grupo
  `dsr-web-vg`, volumen raíz ext4 y swap, y `/boot` aparte), todo en una
  partición.
- Réplica: España, `deb.debian.org`. Sin proxy. Sin popularity-contest.
- Programas: solo **servidor SSH** y utilidades estándar del sistema. Se
  desmarcaron el entorno de escritorio y GNOME, que venían marcados por
  defecto. No se marcó "web server": Apache se instala a mano en el Día 13.
- GRUB instalado en `/dev/sda`. Tras reiniciar, DSR-WEB arranca Debian 13 y
  muestra el login de consola `dsr-web tty1`.

**Nota:** esta vez la descarga desde la réplica funcionó a la primera, sin
cambiar el DNS del instalador. Confirma que el reenvío DNS de pfSense
(Día 5) resuelve el problema que hubo al instalar DSR-MGMT.

**Estado y pendiente:**

- DSR-WEB sigue en la red provisional (sin VLAN 20) y su IP la dio el DHCP de
  la LAN. No se ha iniciado sesión todavía, así que falta comprobar la IP.
- Pendiente de los días siguientes: poner la VLAN 20 con la IP definitiva
  `10.10.20.10`, crear el usuario `ansible` con su clave y comprobar las reglas
  del Día 9 (MySQL, SSH a MGMT y bloqueos).

**Capturas:**
- [ ] `dia12_web_particionado.png` — resumen del particionado LVM.
- [ ] `dia12_web_programas.png` — selección de programas (solo SSH y utilidades).
- [ ] `dia12_web_login.png` — consola de DSR-WEB con el login `dsr-web`.

---

## Día 13 — Apache 2.4 y portal web de DSR

**Fecha:** 17/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** instalar Apache 2.4 en DSR-WEB, publicar el portal de DSR y
dejar la máquina en la VLAN 20 (DMZ) con su IP definitiva.
**Máquinas encendidas:** DSR-FW y DSR-WEB (arrancadas desde el disco
externo, `E:\Maquinas proyecto`); DSR-MGMT para el panel de pfSense en el paso 4.

**0. Máquinas en el disco externo.** Las cuatro VM (DSR-FW, DSR-MGMT,
DSR-WEB y DSR-DB) están ahora en `E:\Maquinas proyecto\<VM>` (movidas con
*Máquina → Mover…* de VirtualBox), para poder trabajar con el mismo disco en
clase y en casa.

**1. Portal y script en el repositorio.** Para no teclear ficheros largos en
la consola, se añaden al repositorio:

| Fichero | Contenido |
|---|---|
| `web/index.html` | Portal de DSR (servicios, cómo trabajamos, contacto) con la paleta y tipografías del manual de identidad |
| `scripts/dia13_dsr_web.sh` | Pasos del día: paquete `vlan`, portal, VirtualHost, Apache y red de la VLAN 20 |

**2. Instalación de Apache** (como root, aún por la red provisional):

```bash
apt-get update && apt-get install -y apache2 wget
```

Versión instalada: Apache 2.4.72.

**3. Script del día.** Se descarga desde GitHub, se comprueba con `md5sum`
que coincide con el del repositorio y se ejecuta:

```bash
wget -q -O d13.sh https://raw.githubusercontent.com/naacho11/Nacho-Proyecto/dia13-apache-portal/scripts/dia13_dsr_web.sh
md5sum d13.sh && bash d13.sh
```

Lo que hace:

| Paso | Detalle |
|---|---|
| Paquete `vlan` | Etiquetado 802.1Q con ifupdown |
| Portal | `/var/www/dsr/index.html`, propietario `root:www-data`, permisos 644 |
| VirtualHost | `/etc/apache2/sites-available/dsr.conf` a partir de `plantillas/apache_dsr.conf.j2` (`www.dsr.lan`, `/var/www/dsr`, sin listado de directorios, cabeceras `nosniff` y `SAMEORIGIN`, logs `dsr_*.log`) |
| Ocultar versión | `ServerTokens Prod` y `ServerSignature Off` |
| Apache | `a2enmod headers`, `a2ensite dsr`, `a2dissite 000-default`, `configtest` y recarga |
| Red | `enp0s3` sin IP (trunk) y `enp0s3.20` con `10.10.20.10/24`, puerta de enlace y DNS `10.10.20.1` |

`/etc/network/interfaces` resultante:

```text
auto enp0s3
iface enp0s3 inet manual
    up ip link set dev enp0s3 up

auto enp0s3.20
iface enp0s3.20 inet static
    address 10.10.20.10/24
    gateway 10.10.20.1
    vlan-raw-device enp0s3
```

**Problema y solución:** con `inet manual`, ifupdown no levanta el enlace y
`enp0s3` quedó en `DOWN`, así que la VLAN 20 no tenía enlace
(`LOWERLAYERDOWN`). Se añadió `up ip link set dev enp0s3 up` a la interfaz
y se levantó a mano; el script del repositorio ya incluye la corrección.

**Comprobación:**

| Prueba | Resultado |
|---|---|
| `ip -br a` | `enp0s3` UP sin IP, `enp0s3.20` UP con `10.10.20.10/24` |
| `apache2ctl -S` | `*:80 www.dsr.lan (/etc/apache2/sites-enabled/dsr.conf)` |
| `wget -S http://10.10.20.10/` | `HTTP/1.1 200 OK`, `Server: Apache` (sin versión), `X-Content-Type-Options: nosniff`, `X-Frame-Options: SAMEORIGIN` |
| DNS y salida a Internet desde la DMZ | `getent hosts deb.debian.org` resuelve y `wget --spider https://deb.debian.org` funciona |
| DMZ → GESTION (`https://10.10.10.1`) | Falla (`RC=4`): la regla de bloqueo del Día 9 funciona |

**4. Publicación del portal hacia fuera (WAN → DSR-WEB).** Se enciende
también DSR-MGMT para entrar al panel de pfSense (tres máquinas, el máximo
en clase).

| Dónde | Cambio |
|---|---|
| VirtualBox, DSR-FW, adaptador 1 (NAT) | Reenvío de puertos `web-dsr`: TCP `127.0.0.1:8080` del PC → puerto 80 de la WAN de pfSense |
| pfSense, *Interfaces → WAN* | Desmarcado **Block private networks** (la NAT de VirtualBox usa `10.0.2.0/24`, que es privada y se bloqueaba). *Block bogon networks* sigue activo |
| pfSense, *Firewall → NAT → Port Forward* | WAN, TCP, destino *WAN address* puerto HTTP (80) → `DSR_WEB` puerto 80, descripción "wan a web http 80", con regla de firewall asociada creada automáticamente |

Solo se publica el 80: Apache todavía no tiene HTTPS, así que el 443 se
publicará cuando haya certificado.

**Comprobación:** desde el navegador de Windows, `http://localhost:8080`
muestra el portal de DSR. El recorrido es PC → NAT de VirtualBox → WAN de
pfSense → port forward → DSR-WEB (VLAN 20).

**Estado y pendiente:**

- DSR-WEB ya no usa la red provisional 192.168.1.0/24.
- HTTPS (443) en Apache y su publicación: pendiente.
- Usuario `ansible` y su clave en DSR-WEB: pendiente (días de Ansible).

**Capturas:**
- [ ] `dia13_apache_instalado.png` — fin de `apt-get install apache2`.
- [ ] `dia13_script_salida.png` — salida del script con `apache2ctl -S` y `HTTP/1.1 200 OK`.
- [ ] `dia13_red_vlan20.png` — `ip -br a` con `enp0s3.20` y la prueba `INTERNET_OK`.
- [ ] `dia13_bloqueo_dmz_gestion.png` — prueba a `10.10.10.1` con `RC=4`.
- [ ] `dia13_nat_port_forward.png` — regla de Port Forward en pfSense.
- [ ] `dia13_portal_navegador.png` — portal abierto en `http://localhost:8080` desde Windows.

---

## Día 14 — DSR-DB: instalación de Debian 13

**Fecha:** 17/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** instalar Debian 13 en DSR-DB, sin entorno gráfico.
**Máquinas encendidas:** DSR-FW y DSR-DB (DSR-MGMT y DSR-WEB se apagaron
antes de empezar, según la planificación).

**Instalación (modo texto, ISO `debian-13.8.0-amd64-netinst.iso`):**

- Idioma español, ubicación España, teclado español.
- Red por DHCP desde la LAN provisional de pfSense (`dsr-trunk` sin
  etiquetar), igual que DSR-WEB en el Día 12.
- Nombre de máquina `dsr-db`, dominio `dsr.local`.
- Contraseña de root y usuario `nacho` (Nacho Herrero) puestas por el
  alumno (no se registran en el repositorio).
- Particionado guiado con **LVM** en todo el disco de 20 GB (grupo
  `dsr-db-vg`, volumen raíz ext4 y swap, `/boot` ext4 en `sda1`), todo en
  una partición.
- Réplica España, `deb.debian.org`, sin proxy y sin popularity-contest.
- Programas: solo **servidor SSH** y utilidades estándar. Se desmarcaron el
  entorno de escritorio y GNOME, que venían marcados por defecto.
- GRUB en `/dev/sda`. Tras reiniciar, DSR-DB arranca Debian 13 y muestra el
  login de consola `dsr-db tty1`.

**Estado y pendiente:**

- DSR-DB sigue en la red provisional, sin VLAN 40. Se pasará a la VLAN 40
  con `10.10.40.10` al preparar MySQL (Día 15), igual que se hizo con
  DSR-WEB en el Día 13.
- Usuario `ansible` y su clave: pendiente (días de Ansible).

**Capturas:**
- [ ] `dia14_db_particionado.png` — resumen del particionado LVM (`dsr-db-vg`).
- [ ] `dia14_db_programas.png` — selección de programas (solo SSH y utilidades).
- [ ] `dia14_db_login.png` — consola de DSR-DB con el login `dsr-db`.

---

## Día 15 — MySQL 8.4 LTS: base de datos, usuario y acceso solo desde DSR-WEB

**Fecha:** 17/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** instalar MySQL 8.4 LTS en DSR-DB, crear la base de datos del
portal y un usuario que solo pueda entrar desde DSR-WEB, y pasar DSR-DB a la
VLAN 40 (Datos).
**Máquinas encendidas:** DSR-FW, DSR-DB y DSR-WEB (para las pruebas).

**1. Script del día.** Igual que en el Día 13, los pasos están en
`scripts/dia15_dsr_db.sh`. Se descarga desde GitHub, se comprueba con
`md5sum` y se ejecuta como root (entrando con `nacho` y `su -`):

```bash
wget -q -O d15.sh https://raw.githubusercontent.com/naacho11/Nacho-Proyecto/dia15-mysql/scripts/dia15_dsr_db.sh
md5sum d15.sh && bash d15.sh
```

| Paso | Detalle |
|---|---|
| Repositorio de MySQL | Debian 13 solo trae MariaDB, así que se añade el repositorio oficial de Oracle (`repo.mysql.com/apt/debian trixie mysql-8.4-lts`), firmado con sus claves 2023 y 2025 en `/usr/share/keyrings/mysql.gpg` |
| Instalación | `mysql-server` **8.4.13** (MySQL Community Server). El root de MySQL entra por socket desde el root del sistema, sin contraseña |
| Escucha | `/etc/mysql/mysql.conf.d/zz-dsr.cnf`: `bind-address = 10.10.40.10` y `mysqlx = OFF` (sin el puerto 33060) |
| Base de datos | `dsr` (utf8mb4) con la tabla `contactos` (id, nombre, email, mensaje, creado) para el formulario del portal |
| Usuario | `dsr_app@10.10.20.10` con `SELECT, INSERT, UPDATE, DELETE` solo sobre `dsr.*`. Su contraseña se genera al azar y queda en `/root/dsr_app.pass` (permisos 600, no se sube al repositorio) |
| Red | Igual que DSR-WEB: `enp0s3` sin IP (trunk) y `enp0s3.40` con `10.10.40.10/24`, puerta de enlace y DNS `10.10.40.1` |

**Comprobación en DSR-DB:**

| Prueba | Resultado |
|---|---|
| `mysql --version` | `Ver 8.4.13 for Linux on x86_64 (MySQL Community Server - GPL)` |
| `ss -ltnp` | Solo `10.10.40.10:3306` (mysqld); el 33060 no escucha |
| `SHOW GRANTS FOR 'dsr_app'@'10.10.20.10'` | `USAGE ON *.*` y `SELECT, INSERT, UPDATE, DELETE ON dsr.*` |
| `SHOW TABLES FROM dsr` | `contactos` |
| `ip -br a` y DNS | `enp0s3.40` UP con `10.10.40.10/24`; `DNS_OK` |

**Comprobación desde DSR-WEB** (con `netcat-openbsd`):

| Prueba | Resultado | Por qué |
|---|---|---|
| `nc -zv 10.10.40.10 3306` | `succeeded` | Regla DMZ "web a mysql 3306" del Día 9 |
| `nc -zv 10.10.40.10 22` | `timed out` | Regla DMZ "bloquear dmz a datos" |
| `nc -zv 10.10.40.10 33060` | `timed out` | Bloqueado por pfSense y además X Protocol apagado |

**Estado y pendiente:**

- El acceso real con `dsr_app` (cliente MySQL desde DSR-WEB) queda para
  cuando el portal use la base de datos: la contraseña está en
  `/root/dsr_app.pass` de DSR-DB y habrá que llevarla a la configuración de
  la web (o a `variables/vault.yml` cifrado con Ansible Vault).
- La contraseña de `dsr_app` no está en el repositorio.
- Usuario `ansible` en DSR-DB: pendiente (días de Ansible).

**Capturas:**
- [ ] `dia15_mysql_instalado.png` — `mysql --version` y fin de la instalación.
- [ ] `dia15_mysql_grants.png` — salida del script con el usuario, los permisos y la tabla.
- [ ] `dia15_red_vlan40.png` — `ip -br a` con `enp0s3.40` y `ss` con el 3306.
- [ ] `dia15_pruebas_desde_web.png` — `nc` desde DSR-WEB: 3306 sí, 22 y 33060 no.

---

## Día 16 — Docker Engine en DSR-WEB

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** instalar Docker Engine y Docker Compose en DSR-WEB para
desplegar servicios en contenedores (Día 17).
**Máquinas encendidas:** DSR-FW y DSR-WEB.

**1. Script del día.** Los pasos están en `scripts/dia16_docker_web.sh`. Se
descarga desde GitHub, se comprueba con `md5sum` y se ejecuta como root:

```bash
wget -q -O d16.sh https://raw.githubusercontent.com/naacho11/Nacho-Proyecto/dia16-docker/scripts/dia16_docker_web.sh
md5sum d16.sh && bash d16.sh
```

| Paso | Detalle |
|---|---|
| Limpieza | Se quitan, si existen, los paquetes de Debian que chocan con Docker (`docker.io`, `podman-docker`, `containerd`, `runc`…) |
| Repositorio | Repositorio oficial de Docker para Debian 13: `https://download.docker.com/linux/debian trixie stable`, firmado con `/etc/apt/keyrings/docker.asc` |
| Paquetes | `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin`, `docker-compose-plugin` |
| Servicio | `systemctl enable --now docker` (arranca con el sistema) |

La descarga desde `download.docker.com` (HTTPS) funciona desde la DMZ gracias
a la regla "internet 80 443" del Día 9.

**Comprobación:**

| Prueba | Resultado |
|---|---|
| `docker version` | Cliente 29.10.2 / Servidor 29.10.2 |
| `docker compose version` | Docker Compose v5.8.1 |
| `systemctl is-active docker` | `active` |
| `docker run --rm hello-world` | Descarga la imagen de Docker Hub y muestra "Hello from Docker!" |
| `ip -br a` | Aparece `docker0` con `172.17.0.1/16`; `enp0s3.20` sigue con `10.10.20.10/24` |
| `curl -sI http://10.10.20.10/` | `HTTP/1.1 200 OK`: Apache sigue funcionando |

**Notas:**

- La red interna de Docker (`172.17.0.0/16`) no se solapa con las VLAN del
  proyecto (`10.10.x.0/24`).
- Docker añade sus propias reglas de iptables/nftables en DSR-WEB. El control
  de tráfico entre VLAN sigue en pfSense.
- No se ha añadido `nacho` al grupo `docker` (equivale a dar root): Docker se
  usa como root o, más adelante, desde Ansible.

**Estado y pendiente:**

- Día 17: servicios con Docker Compose.

**Capturas:**
- [ ] `dia16_docker_repo.png` — `apt-get update` leyendo `download.docker.com ... trixie`.
- [ ] `dia16_docker_version.png` — versiones de Docker y Docker Compose.
- [ ] `dia16_hello_world.png` — salida de `docker run hello-world` y `ip -br a` con `docker0`.

---

## Día 17 — Servicios con Docker Compose

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** desplegar con Docker Compose el primer servicio en contenedor
de DSR-WEB.
**Máquinas encendidas:** DSR-FW y DSR-WEB.

**Decisión:** el servicio elegido es **node_exporter** (métricas del sistema
para Prometheus). Usa el puerto 9100, que ya está permitido desde la VLAN 10
(regla "métricas 9100 a las VLAN" del Día 9), y deja preparado el Día 21.

**1. `docker/web/docker-compose.yml`** (en el repositorio; se instala en
`/opt/dsr/docker-compose.yml`):

| Opción | Valor | Motivo |
|---|---|---|
| Imagen | `prom/node-exporter:v1.13.1` | Versión fijada (al desplegar se usó `latest`, que era la 1.13.1) |
| `network_mode` | `host` | Métricas de red reales de DSR-WEB |
| `pid` | `host` | Ve los procesos del host |
| Volumen | `/:/host:ro,rslave` + `--path.rootfs=/host` | Lee el sistema de archivos del host en solo lectura |
| `--web.listen-address` | `10.10.20.10:9100` | Escucha solo en la IP de la VLAN 20 |
| `restart` | `unless-stopped` | Arranca solo con Docker |

**2. Script del día** (`scripts/dia17_compose_web.sh`), descargado desde
GitHub, comprobado con `md5sum` y ejecutado como root:

```bash
wget -q -O d17.sh https://raw.githubusercontent.com/naacho11/Nacho-Proyecto/dia17-compose/scripts/dia17_compose_web.sh
md5sum d17.sh && bash d17.sh
```

Crea `/opt/dsr` (permisos 750), descarga el `docker-compose.yml`, lo valida
con `docker compose config`, y ejecuta `docker compose pull` y
`docker compose up -d`.

**Comprobación:**

| Prueba | Resultado |
|---|---|
| `docker compose ps` | `node-exporter` con estado `Up` |
| `node_exporter --version` | `version 1.13.1` |
| `ss -ltnp` | `10.10.20.10:9100` (proceso `node_exporter`) |
| `curl http://10.10.20.10:9100/metrics` | Devuelve métricas, p. ej. `node_uname_info{...nodename="dsr-web"...}` y `node_memory_MemTotal_bytes` |
| `curl -sI http://10.10.20.10/` | `HTTP/1.1 200 OK`: Apache sigue funcionando |

**Estado y pendiente:**

- La consulta de las métricas desde DSR-MGMT (VLAN 10) se probará con
  Prometheus en el Día 21.
- Pendiente para más adelante: formulario de contacto que use la tabla
  `contactos` de DSR-DB.

**Capturas:**
- [ ] `dia17_compose_yml.png` — `cat /opt/dsr/docker-compose.yml`.
- [ ] `dia17_compose_ps.png` — `docker compose ps` con node-exporter `Up`.
- [ ] `dia17_metricas.png` — `curl` a `:9100/metrics` con `node_uname_info`.

---

## Día 18 — Ansible: instalación, inventario y `ansible all -m ping`

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** instalar Ansible en DSR-MGMT (nodo de control), preparar
DSR-WEB para que Ansible la gestione y comprobar la conexión con
`ansible all -m ping`.
**Máquinas encendidas:** DSR-FW, DSR-MGMT y DSR-WEB.

**1. DSR-MGMT** (`scripts/dia18_mgmt.sh`, ejecutado como root con `su -`):

| Paso | Detalle |
|---|---|
| Paquetes | `ansible` 12.0.0 (ansible-core **2.19.11**), `git`, `sudo` |
| sudo | `/etc/sudoers.d/ansible`: `ansible ALL=(ALL) NOPASSWD:ALL` (validado con `visudo -c`) |
| Repositorio | Clonado como `ansible` en `/home/ansible/nacho-proyecto` (rama `dia18-ansible`), así `ansible.cfg` e `inventario/` se usan tal cual |
| known_hosts | `ssh-keyscan` de la huella ed25519 de DSR-WEB (se mantiene `host_key_checking = True`) |
| Clave pública | `scp` de `/home/ansible/.ssh/id_ed25519.pub` a `nacho@10.10.20.10:/tmp/ansible.pub` (contraseña de `nacho` puesta por el alumno) |

**2. DSR-WEB** (`scripts/dia18_web.sh`, como root):

| Paso | Detalle |
|---|---|
| sudo | Instalado (no venía en la instalación mínima) |
| Usuario `ansible` | Sin contraseña (`adduser --disabled-password`): solo entra con clave |
| `authorized_keys` | La clave `ssh-ed25519 ... ansible-dsr-mgmt` copiada desde `/tmp`, permisos 700/600; se borra el fichero de `/tmp` |
| sudo | `/etc/sudoers.d/ansible` igual que en DSR-MGMT |

**3. Inventario.** Se cambia en `inventario/inventory.ini` la clave privada
a `~/.ssh/id_ed25519` (la que se generó en el Día 11). Grupos: `gestion`
(dsr-mgmt, conexión local), `web` (dsr-web) y `datos` (dsr-db), todos dentro
de `servidores`, con `ansible_user=ansible`.

**Comprobación** (como `ansible` en DSR-MGMT, desde la raíz del repositorio):

```text
$ ansible all -m ping
dsr-mgmt | SUCCESS => { "ping": "pong" }
dsr-web  | SUCCESS => { "ping": "pong" }
dsr-db   | UNREACHABLE! => ... connect to host 10.10.40.10 port 22: Connection timed out

$ ansible web -b -m command -a id
dsr-web | CHANGED | rc=0 >>
uid=0(root) gid=0(root) grupos=0(root)
```

- DSR-MGMT y DSR-WEB responden: la conexión SSH por clave a través de pfSense
  (regla GESTION → VLAN puerto 22) funciona.
- `-b` (become) da root en DSR-WEB: sudo sin contraseña funciona.
- DSR-DB sale como `UNREACHABLE` porque está apagada (en clase se trabaja
  con un máximo de tres máquinas) y aún no tiene el usuario `ansible`.

**Incidencia:** durante la instalación de Ansible en DSR-MGMT, la consola de
DSR-WEB mostró `watchdog: BUG: soft lockup - CPU#1 stuck for 203s!
[containerd-shim]`. Fue un parón de la máquina virtual por la carga del PC
con tres VM a la vez; después `uptime` daba carga 0 y todo siguió
funcionando.

**Estado y pendiente:**

- Preparar DSR-DB igual (usuario `ansible`, clave y sudo) cuando esté
  encendida junto a DSR-MGMT (Día 20).
- DSR-MGMT sigue teniendo también la IP provisional `192.168.1.100`.

**Capturas:**
- [ ] `dia18_ansible_version.png` — `ansible --version` en DSR-MGMT.
- [ ] `dia18_inventario.png` — `ansible-inventory --graph`.
- [ ] `dia18_ping.png` — `ansible all -m ping` con mgmt y web en verde.
- [ ] `dia18_become.png` — `ansible web -b -m command -a id` con `uid=0(root)`.

---

## Día 19 — Ansible: roles `seguridad` y `firewall`

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** escribir los primeros roles de Ansible (endurecimiento básico y
firewall local con nftables) y aplicarlos a DSR-MGMT y DSR-WEB.
**Máquinas encendidas:** DSR-FW, DSR-MGMT y DSR-WEB.

**0. Problema previo: DSR-MGMT salía por la LAN.** Antes de crear el
firewall se comprobó por dónde sale DSR-MGMT hacia los servidores:

```text
$ ip route get 10.10.20.10
10.10.20.10 via 192.168.1.1 dev enp0s3 src 192.168.1.100
```

Salía por la LAN provisional (ruta por defecto con métrica 100), así que las
reglas de GESTION del Día 9 no se estaban usando y un firewall que solo
admita SSH desde `10.10.10.0/24` habría dejado a Ansible fuera. Se añade una
ruta estática a la conexión `vlan10`:

```bash
nmcli con mod vlan10 ipv4.routes "10.10.0.0/16 10.10.10.1"
nmcli con up vlan10
```

Resultado: `10.10.20.10 via 10.10.10.1 dev enp0s3.10 src 10.10.10.10`. Todo
el tráfico hacia las VLAN sale ya desde la VLAN 10 y pasa por las reglas de
GESTION de pfSense.

**1. Rol `seguridad`** (`roles/seguridad/`):

| Tarea | Detalle |
|---|---|
| Paquetes | `unattended-upgrades`, `apt-listchanges`, `needrestart` |
| Actualizaciones automáticas | `/etc/apt/apt.conf.d/20auto-upgrades` |
| Zona horaria | `Europe/Madrid` (`community.general.timezone`) |
| SSH | `/etc/ssh/sshd_config.d/10-dsr.conf`: `PermitRootLogin no`, `MaxAuthTries 3`, `LoginGraceTime 30`, `X11Forwarding no`, `ClientAliveInterval 300`. Handler: `sshd -t` antes de reiniciar |
| sysctl | `/etc/sysctl.d/90-dsr.conf`: sin redirecciones ICMP ni *source routing*, `log_martians`, `tcp_syncookies` |

`PasswordAuthentication` se deja en `yes` (variable
`ssh_password_authentication`) porque aún hay que copiar la clave a DSR-DB
con la contraseña de `nacho`. Se cambiará a `false` cuando todas las
máquinas usen solo claves.

**2. Rol `firewall`** (`roles/firewall/`): nftables con una tabla propia
`inet dsr_filtro`, cadena `entrada` con política **drop**:

| Máquina | Permitido (además de conexiones establecidas, `lo` e ICMP) |
|---|---|
| Todas | SSH (22) y node_exporter (9100) solo desde `10.10.10.0/24` |
| DSR-MGMT | SSH desde DSR-WEB y DSR-DB (BorgBackup) y DHCP (68) de la LAN provisional |
| DSR-WEB | 80 y 443 desde cualquier origen |
| DSR-DB | 3306 solo desde `10.10.20.10` |

Decisiones:

- **Sin `flush ruleset`:** el fichero borra y vuelve a crear solo la tabla
  `dsr_filtro`, para no borrar las reglas que crea Docker en DSR-WEB.
- **Recarga con `nft -f`:** el handler no usa `systemctl restart nftables`,
  porque al parar el servicio se hace `nft flush ruleset`.
- **Validación:** la plantilla se comprueba con `nft -c -f` antes de
  instalarla.

**3. Playbook `playbooks/base.yml`** (roles `seguridad` y `firewall` para el
grupo `servidores`), ejecutado como `ansible` en DSR-MGMT:

```bash
ansible-playbook playbooks/base.yml --limit gestion,web
```

**Comprobación:**

| Prueba | Resultado |
|---|---|
| Primera ejecución | `dsr-mgmt` y `dsr-web`: `ok=11 changed=8 failed=0` |
| Segunda ejecución (idempotencia) | `ok=9 changed=0 failed=0` en las dos |
| `nft list table inet dsr_filtro` en DSR-WEB | Reglas cargadas, política `drop`, contador de descartes |
| `docker ps` en DSR-WEB | `node-exporter` sigue `Up`: Docker no se ha visto afectado |
| Métricas desde DSR-MGMT (`:9100/metrics`) | `METRICAS_OK` (pfSense GESTION 9100 + nftables) |
| Portal desde Windows (`http://localhost:8080`) | Se ve el portal (NAT de pfSense + nftables puerto 80) |
| Portal desde DSR-MGMT (puerto 80) | No responde: pfSense solo deja ir de GESTION a las VLAN por 22 y 9100 (correcto) |

**Estado y pendiente:**

- Aplicar `base.yml` a DSR-DB en el Día 20, después de crear allí el
  usuario `ansible`.
- Desactivar `PasswordAuthentication` cuando todas las máquinas estén con
  claves.

**Capturas:**
- [ ] `dia19_ruta_vlan10.png` — `ip route get 10.10.20.10` antes y después.
- [ ] `dia19_playbook.png` — PLAY RECAP de la primera ejecución.
- [ ] `dia19_idempotencia.png` — PLAY RECAP con `changed=0`.
- [ ] `dia19_nft_web.png` — `nft list table inet dsr_filtro` en DSR-WEB.

---

## Día 20 — Ansible: roles `servicios_web` y `base_datos`

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** convertir en roles de Ansible lo que se hizo a mano en DSR-WEB
(Días 13, 16 y 17) y en DSR-DB (Día 15), y dejar DSR-DB gestionada por
Ansible como el resto de servidores.
**Máquinas encendidas:** DSR-FW y DSR-MGMT todo el día; DSR-WEB al
principio y DSR-DB después (nunca más de tres a la vez).

**1. Rol `servicios_web`** (`roles/servicios_web/`):

| Bloque | Tareas |
|---|---|
| Apache y portal (Día 13) | `apache2`, `/var/www/dsr` con `web/index.html`, VirtualHost desde `plantillas/apache_dsr.conf.j2`, `ServerTokens Prod` y `ServerSignature Off`, módulo `headers`, `a2ensite dsr` y `a2dissite 000-default`. Handler: `apache2ctl configtest` y `reload` |
| Docker (Día 16) | Clave y repositorio oficial de Docker (`trixie stable`), paquetes `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin` y `docker-compose-plugin`, servicio activo |
| Compose (Día 17) | `/opt/dsr/docker-compose.yml` desde `docker/web/` y `docker compose up -d` (solo cuenta como cambio si crea o reinicia contenedores) |

**2. Rol `base_datos`** (`roles/base_datos/`):

| Bloque | Tareas |
|---|---|
| Repositorio | Claves de Oracle 2023 y 2025 en `/usr/share/keyrings/mysql.gpg` y repositorio `mysql-8.4-lts` para trixie |
| MySQL | `mysql-server` 8.4 sin preguntas (`DEBIAN_FRONTEND=noninteractive`), `zz-dsr.cnf` desde plantilla (`bind-address 10.10.40.10`, `mysqlx = OFF`), servicio activo. Handler: reiniciar MySQL |
| Contraseña de `dsr_app` | Usa `vault_mysql_app_password` si en `vault.yml` hay un valor real; si no, la lee de `/root/dsr_app.pass` en DSR-DB (o la genera si no existe). Tareas con `no_log` |
| Base de datos y usuario | `community.mysql`: base `dsr` (utf8mb4), usuario `dsr_app@10.10.20.10` con `SELECT, INSERT, UPDATE, DELETE` en `dsr.*` (`update_password: on_create`) y tabla `contactos` |

Las tareas de MySQL entran por el socket como root (autenticación
`auth_socket`), así que no hace falta guardar la contraseña de root de MySQL.

**3. Playbook `playbooks/servicios.yml`:** dos plays, `web` →
`servicios_web` y `datos` → `base_datos`.

**4. DSR-WEB** (antes de apagarla), como `ansible` en DSR-MGMT:

| Ejecución | Resultado |
|---|---|
| `ansible-playbook playbooks/servicios.yml --limit web` | `ok=19 changed=4 failed=0`: cabecera del VirtualHost, `docker-compose.yml` con la imagen fijada a `v1.13.1`, contenedor recreado y recarga de Apache |
| Segunda ejecución | `ok=18 changed=0` (idempotente) |
| `ansible web -b -m community.general.shutdown` | DSR-WEB apagada desde Ansible |

**5. DSR-DB gestionada por Ansible.** Igual que DSR-WEB en el Día 18:

- En DSR-MGMT, `scripts/dia20_mgmt.sh` guarda la huella SSH de DSR-DB y copia
  la clave de `ansible` con `scp` (contraseña de `nacho` puesta por el
  alumno).
- En DSR-DB, `scripts/dia18_web.sh` (el mismo script) instala `sudo`, crea
  `ansible` sin contraseña con la clave y le da sudo.

| Ejecución (como `ansible` en DSR-MGMT) | Resultado |
|---|---|
| `ansible datos -m ping` | `pong` |
| `ansible-playbook playbooks/base.yml --limit datos` | Roles `seguridad` y `firewall` aplicados sin fallos |
| `ansible-playbook playbooks/servicios.yml --limit datos` | `ok=14 changed=4 failed=0`: conector `python3-pymysql`, `zz-dsr.cnf` con cabecera de Ansible y reinicio de MySQL |
| Segunda ejecución | `ok=13 changed=0` (idempotente) |
| `ansible datos -b -a 'ss -ltn'` | MySQL solo en `10.10.40.10:3306` y SSH en 22 |

**Incidencia:** `community.mysql.mysql_user` avisaba de que cambiará el
valor por defecto de `column_case_sensitive`. Se fija a `true` en el rol y
el aviso desaparece.

**Estado y pendiente:**

- Los tres servidores ya se gestionan con Ansible y se pueden reconstruir
  con `base.yml` y `servicios.yml`.
- La contraseña de `dsr_app` sigue en `/root/dsr_app.pass`. Para usar
  `vault.yml` hay que poner allí la contraseña real y cifrarlo con
  `ansible-vault encrypt variables/vault.yml`.
- Comprobar MySQL desde DSR-WEB con el firewall local activo en las dos
  máquinas (Día 25, pruebas de seguridad).

**Capturas:**
- [ ] `dia20_servicios_web.png` — PLAY RECAP de `servicios.yml --limit web`.
- [ ] `dia20_ping_db.png` — `ansible datos -m ping`.
- [ ] `dia20_base_datos.png` — PLAY RECAP de `servicios.yml --limit datos` con `changed=0`.
- [ ] `dia20_puertos_db.png` — `ss -ltn` de DSR-DB.

---

## Día 21 — Prometheus y node_exporter

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** centralizar las métricas en DSR-MGMT con Prometheus y tener
node_exporter en los tres servidores, todo desplegado con Ansible.
**Máquinas encendidas:** DSR-FW y DSR-MGMT todo el día; DSR-DB al principio
y DSR-WEB después (nunca más de tres a la vez).

**1. Rol `monitorizacion`** (`roles/monitorizacion/`):

| Bloque | Tareas |
|---|---|
| node_exporter | Paquete `prometheus-node-exporter` de Debian en DSR-MGMT y DSR-DB. En DSR-WEB no se instala: ya va en el contenedor de Docker Compose (Día 17) |
| Escucha | `/etc/default/prometheus-node-exporter` con `--web.listen-address={{ ansible_host }}:9100`, para escuchar solo en la IP de la VLAN y no en todas |
| Prometheus | Paquete `prometheus` solo en el grupo `gestion`; `prometheus.yml` desde plantilla, validado con `promtool check config` antes de copiarlo |
| Opciones | `/etc/default/prometheus`: escucha en `127.0.0.1:9090` (no se publica) y retención de 15 días |
| Handlers | Reiniciar node_exporter y recargar o reiniciar Prometheus |

Los destinos están en `node_exporter_destinos` (variables por defecto del rol)
con dos etiquetas por máquina, `servidor` y `vlan`, para poder filtrar luego
en Grafana. Intervalo de recogida: 15 s.

**2. Playbook `playbooks/monitorizacion.yml`:** `servidores` → rol
`monitorizacion`.

**3. Ejecución** (como `ansible` en DSR-MGMT):

| Ejecución | Resultado |
|---|---|
| `ansible-playbook playbooks/monitorizacion.yml --limit gestion,datos` | `dsr-mgmt ok=11 changed=8`, `dsr-db ok=5 changed=3`, `failed=0` |
| `ansible datos -b -m community.general.shutdown` | DSR-DB apagada desde Ansible para encender DSR-WEB |
| `ansible-playbook playbooks/monitorizacion.yml --limit gestion,web` | `dsr-mgmt ok=8 changed=0`, `dsr-web ok=1 changed=0` (idempotente) |

**Comprobación:** consulta a la API de Prometheus desde DSR-MGMT:

```
wget -qO- 'http://127.0.0.1:9090/api/v1/query?query=up'
```

| Destino | `up` |
|---|---|
| `dsr-mgmt` (10.10.10.10:9100) | 1 |
| `dsr-db` (10.10.40.10:9100) | 1 con DSR-DB encendida; 0 al apagarla |
| `dsr-web` (10.10.20.10:9100) | 0 con DSR-WEB apagada; 1 al encenderla |
| `prometheus` (127.0.0.1:9090) | 1 |

Al apagar una máquina, su `up` pasa a 0 y al encenderla vuelve a 1 sin tocar
nada: ya sirve para detectar caídas. El tráfico al puerto 9100 pasa por las
reglas de pfSense del Día 9 (GESTION → VLANs, puerto 9100) y por el
`nftables` de cada servidor (Día 19).

**Estado y pendiente:**

- Prometheus solo escucha en local. Grafana (Día 22) irá en DSR-MGMT y lo
  leerá desde `127.0.0.1:9090`.
- La planificación ponía también DSR-FW: pfSense no se gestiona con Ansible.
  Sus métricas se pueden añadir con el paquete `node_exporter` de pfSense
  si da tiempo.
- Pendiente: reglas de alerta (por ejemplo, `up == 0` durante 2 minutos).

**Capturas:**
- [ ] `dia21_playbook.png` — PLAY RECAP de `monitorizacion.yml`.
- [ ] `dia21_up.png` — resultado de la consulta `up` con los cuatro destinos.
- [ ] `dia21_idempotencia.png` — segunda ejecución con `changed=0`.

---

## Día 22 — Grafana: panel de monitorización

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** ver las métricas de Prometheus en un panel de Grafana en
DSR-MGMT, instalado y configurado entero con Ansible.
**Máquinas encendidas:** DSR-FW, DSR-MGMT y DSR-WEB (DSR-DB apagada desde el
Día 21).

**1. Rol `grafana`** (`roles/grafana/`, solo en el grupo `gestion`):

| Bloque | Tareas |
|---|---|
| Repositorio | Clave `https://apt.grafana.com/gpg.key` en `/etc/apt/keyrings/grafana.asc` y repositorio `apt.grafana.com stable main` |
| Paquete | `grafana` (se instaló la versión 13.4.0) |
| `grafana.ini` | `community.general.ini_file`: escucha en `127.0.0.1:3000`, sin registro de usuarios, sin acceso anónimo y sin envío de estadísticas ni búsqueda de actualizaciones |
| Origen de datos | `provisioning/datasources/dsr.yml`: Prometheus en `http://127.0.0.1:9090` con `uid: prometheus-dsr`, por defecto y no editable |
| Paneles | `provisioning/dashboards/dsr.yml` lee `/var/lib/grafana/dashboards/dsr` y los pone en la carpeta **DSR** |
| Panel | `files/dsr-servidores.json` → panel **DSR - Servidores** |
| Handler | Reiniciar `grafana-server` |

Con el *provisioning* no hay que configurar nada a mano en la web: al
reconstruir DSR-MGMT, Grafana sale ya conectado a Prometheus y con el panel.

**2. Panel "DSR - Servidores"** (variable `Servidor` para filtrar, refresco
cada 30 s):

| Panel | Consulta (resumen) |
|---|---|
| Estado de los servidores | `up{job="node"}` → ACTIVO (verde) / CAÍDO (rojo) |
| Tiempo encendido | `time() - node_boot_time_seconds` |
| Uso de CPU (%) | `100 - avg(rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100` |
| Uso de RAM (%) | `(1 - MemAvailable / MemTotal) * 100` |
| Disco / usado (%) | Sistema de archivos `/` (indicador verde, naranja desde 70 %, rojo desde 90 %) |
| Red: tráfico recibido | `rate(node_network_receive_bytes_total)` de las interfaces de VLAN (`enp0s3.10`, `.20`, `.40`) |

**3. Playbook `playbooks/grafana.yml`** (`gestion` → `grafana`). También se
añade a `site.yml`.

| Ejecución (como `ansible` en DSR-MGMT) | Resultado |
|---|---|
| `ansible-playbook playbooks/grafana.yml` | `ok=12 changed=10 failed=0` |
| Segunda ejecución | `ok=11 changed=0` (idempotente) |

**Comprobación:**

- `wget -qO- http://127.0.0.1:3000/api/health` → `"database": "ok"`,
  `"version": "13.4.0"`.
- `ss -ltnp` → Grafana solo en `127.0.0.1:3000`.
- Firefox en DSR-MGMT: el alumno entra con `admin` y cambia la contraseña por
  defecto en el primer inicio de sesión.
- El panel muestra dsr-mgmt y dsr-web **ACTIVO** y dsr-db **CAÍDO** (estaba
  apagada), y las gráficas de CPU, RAM, disco y red con datos.

**Incidencia:** la primera vez Grafana tarda alrededor de un minuto en
escuchar en el puerto 3000 porque crea su base de datos interna
(migraciones). No es un error: basta con esperar.

**Estado y pendiente:**

- Grafana no se publica fuera de DSR-MGMT. Si hiciera falta verlo desde otro
  equipo, se haría con un túnel SSH, no abriendo el puerto.
- Pendiente opcional: alerta en Grafana cuando `up` valga 0 durante 2 minutos.

**Capturas:**
- [ ] `dia22_playbook.png` — PLAY RECAP de `grafana.yml` con `changed=0`.
- [ ] `dia22_health.png` — `api/health` y `ss -ltnp` del puerto 3000.
- [ ] `dia22_panel.png` — panel DSR - Servidores (estado, CPU y RAM).
- [ ] `dia22_panel_disco_red.png` — parte inferior (disco y red).

---

## Día 23 — BorgBackup: repositorio y primera copia

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** montar el repositorio de copias en DSR-MGMT, preparar DSR-DB
como cliente y hacer la primera copia (configuración y volcado de MySQL),
todo con Ansible.
**Máquinas encendidas:** DSR-FW, DSR-MGMT y DSR-DB (DSR-WEB apagada con
`ansible web -b -m community.general.shutdown`).

**1. Diseño**

```text
DSR-DB (root) ──SSH, clave id_borg──► borg@DSR-MGMT ──► /srv/backups/borg/dsr-db
                (solo "borg serve", solo su carpeta, solo añadir)
```

- **Cifrado:** `repokey-blake2`. La clave va dentro del repositorio, protegida
  con una frase de paso que solo conoce el cliente.
- **Compresión y deduplicación:** `zstd,6`. Cada copia nueva solo guarda lo
  que ha cambiado.
- **Solo añadir (append-only):** la clave SSH de DSR-DB lleva
  `command="borg serve --restrict-to-path /srv/backups/borg/dsr-db --append-only",restrict`.
  Si un atacante o un ransomware entrara en DSR-DB, podría añadir copias pero
  no borrar las antiguas, ni abrir una consola en DSR-MGMT, ni leer los
  repositorios de otros servidores.
- **Usuario `borg` en DSR-MGMT:** sin contraseña (cuenta bloqueada) y dueño
  de `/srv/backups/borg` (permisos 700).
- El puerto 22 de DSR-DB/DSR-WEB → DSR-MGMT ya estaba permitido en pfSense
  (Día 9) y en `nftables` (Día 19).

**2. Rol `backup`** (`roles/backup/`):

| Dónde | Tareas |
|---|---|
| Todos | Paquete `borgbackup` |
| DSR-MGMT | Usuario `borg` (home `/srv/backups`), carpeta `/srv/backups/borg` y `.ssh` |
| Clientes | Clave `ed25519` en `/root/.ssh/id_borg` (`community.crypto.openssh_keypair`) |
| Clientes → DSR-MGMT | Clave autorizada al usuario `borg` con las restricciones de arriba (`delegate_to`) |
| Clientes | Huella SSH de DSR-MGMT en `known_hosts` de root (leída de `/etc/ssh/ssh_host_ed25519_key.pub`) |
| Clientes | Frase de paso en `/root/.borg-passphrase` (600, `no_log`) |
| Clientes | `/etc/dsr-backup.env` (600) con `BORG_REPO`, `BORG_RSH` y `BORG_PASSCOMMAND` |
| Clientes | Script `/usr/local/sbin/dsr-backup.sh` |
| Clientes | `borg init --encryption=repokey-blake2` solo si el repositorio no existe |

**Frase de paso:** si `vault_borg_passphrase` sigue en `CAMBIAR`, Ansible la
genera con `lookup('password')` y la guarda en el nodo de control, en
`/home/ansible/.dsr-secretos/borg-<servidor>` (fuera del repositorio Git).
Sin esa frase las copias no se pueden leer, así que también hay que guardarla
fuera de las máquinas virtuales.

**3. Script `dsr-backup.sh`** (generado desde plantilla según el grupo):

| Servidor | Qué copia |
|---|---|
| DSR-DB | `mysqldump --single-transaction --routines --events --databases dsr` → `/var/backups/dsr/mysql-dsr.sql`, más `/etc` |
| DSR-WEB (preparado) | `/etc`, `/var/www/dsr` y `/opt/dsr` |

Cada copia se llama `<servidor>-AAAA-MM-DD_HHMM`. `mysqldump` entra como root
por el socket, así que no hace falta guardar la contraseña de root de MySQL.

**4. Ejecución** (como `ansible` en DSR-MGMT):

| Ejecución | Resultado |
|---|---|
| `ansible-playbook playbooks/backup.yml --limit gestion,datos` | `dsr-db ok=10 changed=8`, `dsr-mgmt ok=6 changed=4`, `failed=0`; repositorio creado |
| `ansible datos -b -a /usr/local/sbin/dsr-backup.sh` | Primera copia `dsr-db-2026-12-18_1633`: 614 archivos, 2,01 MB → 615 kB tras comprimir y deduplicar, en 3 s |
| Segunda ejecución del playbook | `changed=0` en las dos (idempotente) |

**Comprobación:**

| Prueba | Resultado |
|---|---|
| `ls /srv/backups/borg/dsr-db` (DSR-MGMT) | `config data hints index integrity nonce README transactions`: repositorio Borg |
| `borg list` desde DSR-DB | Aparece `dsr-db-2026-12-18_1633` |
| `ssh -i /root/.ssh/id_borg -l borg 10.10.10.10 id` desde DSR-DB | No ejecuta `id`: el servidor fuerza `borg serve` y responde con la ayuda de Borg. La clave no sirve para entrar en DSR-MGMT |

En `config` aparece `append_only = 0`: es normal. El modo solo-añadir lo
impone `borg serve --append-only` en la clave de cada cliente; desde
DSR-MGMT (acceso local) sí se podrán borrar copias antiguas con `borg prune`.

**Estado y pendiente (Día 24):**

- Programar `dsr-backup.sh` con cron.
- Poda de copias antiguas (`borg prune` + `borg compact`) desde DSR-MGMT.
- Prueba de restauración de un archivo y del volcado de MySQL.
- Aplicar el rol a DSR-WEB cuando esté encendida.
- Guardar la frase de paso de `dsr-db` fuera de las máquinas (o pasarla a
  `vault.yml` cifrado).

**Capturas:**
- [ ] `dia23_playbook.png` — PLAY RECAP de `backup.yml` (primera ejecución).
- [ ] `dia23_primera_copia.png` — salida de `dsr-backup.sh` con las estadísticas de Borg.
- [ ] `dia23_repositorio.png` — `ls` del repositorio y `borg list`.
- [ ] `dia23_restriccion_ssh.png` — intento de `ssh … id` rechazado (ayuda de Borg).
- [ ] `dia23_idempotencia.png` — segunda ejecución con `changed=0`.

---

## Día 24 — Scripts Bash, cron y prueba de restauración

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** automatizar las copias de BorgBackup (cron, registro y poda) y
demostrar que se pueden restaurar.
**Máquinas encendidas:** DSR-FW, DSR-MGMT y DSR-DB.

**1. Programación**

Las máquinas virtuales solo están encendidas en clase, así que una copia de
madrugada no se haría nunca. Por eso la copia se hace **cada hora**. Gracias a
la deduplicación, una copia sin cambios apenas ocupa espacio.

| Dónde | Usuario | Cuándo | Qué |
|---|---|---|---|
| DSR-DB (y DSR-WEB) | root | Minuto 15 de cada hora | `/usr/local/sbin/dsr-backup.sh >> /var/log/dsr-backup.log 2>&1` |
| DSR-MGMT | borg | Minuto 45 de cada hora | `/usr/local/sbin/dsr-borg-prune.sh >> /var/log/dsr-borg-prune.log 2>&1` |

Los dos registros rotan cada semana con logrotate (4 semanas comprimidas).

**2. Cambios en el rol `backup`**

| Cambio | Detalle |
|---|---|
| Paquetes | `cron` y `logrotate`, además de `borgbackup` |
| `dsr-backup.sh` | Distingue los códigos de Borg: 0 = correcto, 1 = aviso (copia válida), 2 o más = error (el script sale con error) |
| Cron | Módulo `ansible.builtin.cron` (entradas `#Ansible: dsr-backup` y `#Ansible: dsr-borg-prune`) |
| Poda | Script `dsr-borg-prune.sh` en DSR-MGMT: recorre `/srv/backups/borg/*` y ejecuta `borg prune` + `borg compact` en local como usuario `borg` |
| Frases para la poda | `/srv/backups/.frases/<servidor>` (dueño `borg`, 600): la poda necesita la frase porque el repositorio está cifrado |

**Retención:** `--keep-hourly 24 --keep-daily 7 --keep-weekly 4 --keep-monthly 6`.

**¿Por qué la poda se hace en DSR-MGMT?** Los clientes solo pueden añadir
copias (`borg serve --append-only`, Día 23), así que no pueden borrar las
antiguas. Así un DSR-DB comprometido no puede destruir el historial.

**3. Prueba de restauración** (`scripts/dia24_prueba_restauracion.sh`)

Se lanza desde DSR-MGMT con
`ansible datos -b -m script -a scripts/dia24_prueba_restauracion.sh`:

| Paso | Resultado |
|---|---|
| 1. Insertar un registro de prueba en `dsr.contactos` | En la base de datos: 1 |
| 2. Copia con `dsr-backup.sh` | Copia `dsr-db-2026-12-18_1641` (borg rc=0) |
| 3. Simular la pérdida: borrar el registro | En la base de datos: 0 |
| 4. `borg extract` del volcado y de `etc/hostname`, e importar el volcado en MySQL | `mysql-dsr.sql` (2,4 kB) restaurado en `/var/tmp/dsr-restauracion` |
| 5. Comprobación | En la base de datos: 1 → **RESTAURACION_OK**; `/etc/hostname` idéntico al original; `borg check --archives-only --last 1` correcto |
| 6. Limpieza | Registro de prueba y archivos temporales eliminados |

**4. Prueba de la poda** (en DSR-MGMT): `su borg -c /usr/local/sbin/dsr-borg-prune.sh`

```
== 2026-12-18 16:43:16 poda de dsr-db
Keeping archive (rule: hourly #1):        dsr-db-2026-12-18_1641
Keeping archive (rule: hourly[oldest] #2): dsr-db-2026-12-18_1633
== 2026-12-18 16:43:17 poda terminada (estado=0)
```

Se conservan las dos copias porque están dentro de la regla de 24 por hora.

**5. Ejecución del playbook** (`backup.yml --limit gestion,datos`)

| Ejecución | Resultado |
|---|---|
| Primera | `dsr-db ok=12 changed=3`, `dsr-mgmt ok=12 changed=6`, `failed=0` |
| Segunda | `changed=0` en las dos (idempotente) |

`crontab -l` muestra las dos tareas: la de `borg` en DSR-MGMT y la de `root`
en DSR-DB.

**Estado y pendiente:**

- Las copias de DSR-DB ya funcionan solas mientras la máquina esté encendida.
- Al encender DSR-WEB: `ansible-playbook playbooks/backup.yml --limit gestion,web`
  (crea su repositorio y su cron).
- Comprobar en la siguiente clase que `/var/log/dsr-backup.log` tiene copias
  hechas por cron.
- Copia fuera de DSR-MGMT (regla 3-2-1): por ejemplo, sincronizar
  `/srv/backups/borg` con el disco externo. Queda como mejora.

**Capturas:**
- [ ] `dia24_playbook.png` — PLAY RECAP de `backup.yml`.
- [ ] `dia24_restauracion.png` — salida de la prueba de restauración (`RESTAURACION_OK`).
- [ ] `dia24_poda_cron.png` — poda y `crontab -l` de las dos máquinas.
- [ ] `dia24_idempotencia.png` — segunda ejecución con `changed=0`.

---

## Día 25 — Pruebas de seguridad: aislamiento, puertos y reglas

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** comprobar que las reglas de pfSense (Día 9) y el `nftables` de
cada servidor (Día 19) dejan pasar solo lo previsto entre las VLAN.
**Máquinas encendidas:** DSR-FW siempre y, como solo puede haber tres a la
vez, los servidores por parejas en tres tandas.

**1. Script `scripts/dia25_pruebas.sh`**

Desde la máquina donde se lanza, intenta abrir conexiones TCP (`/dev/tcp`
con 3 s de espera) y compara el resultado con lo esperado:

| Estado | Significado |
|---|---|
| ABIERTO | La conexión se establece |
| FILTRADO | No hay respuesta: un firewall descarta el paquete |
| RECHAZADO | Llega, pero no hay servicio |

Una prueba "bloqueado" es correcta si el estado no es ABIERTO. Recibe las
máquinas encendidas (`mgmt,db`, `mgmt,web`, `web,db`) y omite las pruebas
contra las apagadas, para no dar por bloqueado algo que solo está apagado.
Al final muestra los puertos en escucha y el resumen.

**2. Tandas**

| Tanda | Encendidas | Cómo se lanzó | Resultado |
|---|---|---|---|
| 1 | MGMT + DB | `ansible gestion,datos -b -m script -a 'scripts/dia25_pruebas.sh mgmt,db'` | MGMT 6 OK, DB 7 OK, 0 fallos |
| 2 | MGMT + WEB | `ansible gestion,web -b -m script -a 'scripts/dia25_pruebas.sh mgmt,web'` | MGMT 6 OK, WEB 8 OK, 0 fallos |
| 3 | WEB + DB | En la consola de cada una (MGMT apagada): `wget` del script desde GitHub y `bash d25.sh web,db` | WEB 7 OK, DB 6 OK, 0 fallos |

Las 29 pruebas distintas se ejecutaron al menos una vez: **40 comprobaciones,
0 fallos**.

**3. Matriz de resultados**

Desde DSR-MGMT (VLAN 10, GESTION):

| Destino | Esperado | Resultado |
|---|---|---|
| DSR-WEB 22 (SSH) | abierto | ABIERTO |
| DSR-WEB 9100 (métricas) | abierto | ABIERTO |
| DSR-WEB 80 (HTTP) | bloqueado | FILTRADO (gestión solo 22/9100) |
| DSR-DB 22 (SSH) | abierto | ABIERTO |
| DSR-DB 9100 (métricas) | abierto | ABIERTO |
| DSR-DB 3306 (MySQL) | bloqueado | FILTRADO |
| pfSense 443 (panel) y 53 (DNS) | abierto | ABIERTO |
| Internet 443 | abierto | ABIERTO |

Desde DSR-WEB (VLAN 20, DMZ):

| Destino | Esperado | Resultado |
|---|---|---|
| DSR-DB 3306 (MySQL) | abierto | ABIERTO |
| DSR-DB 22 y 9100 | bloqueado | FILTRADO |
| DSR-MGMT 22 (Borg) | abierto | ABIERTO |
| DSR-MGMT 9100, 9090 (Prometheus) y 3000 (Grafana) | bloqueado | FILTRADO |
| pfSense 443 por la IP de GESTION y por la de DMZ | bloqueado | FILTRADO |
| Internet 443 | abierto | ABIERTO |
| Internet 22 (github.com) | bloqueado | FILTRADO |

Desde DSR-DB (VLAN 40, DATOS):

| Destino | Esperado | Resultado |
|---|---|---|
| DSR-MGMT 22 (Borg) | abierto | ABIERTO |
| DSR-MGMT 9100 y 3000 | bloqueado | FILTRADO |
| DSR-WEB 80 y 22 | bloqueado | FILTRADO |
| pfSense 443 por la IP de GESTION y por la de DATOS | bloqueado | FILTRADO |
| Internet 443 | abierto | ABIERTO |
| Internet 22 (github.com) | bloqueado | FILTRADO |

Todo lo bloqueado sale FILTRADO (se descarta en silencio), nunca RECHAZADO:
el bloqueo lo hace el firewall, no la falta de servicio.

**4. Puertos en escucha**

| Máquina | Puertos |
|---|---|
| DSR-MGMT | 22 (todas), 9100 en `10.10.10.10`; 3000, 9090 y 631 (CUPS) solo en `127.0.0.1` |
| DSR-WEB | 22 (todas), 80 (todas), 9100 en `10.10.20.10` |
| DSR-DB | 22 (todas), 3306 y 9100 en `10.10.40.10` |

MySQL y node_exporter solo escuchan en la IP de su VLAN, y Prometheus y
Grafana solo en local.

**5. Mejora detectada**

DSR-WEB y DSR-DB pueden conectar al puerto 22 de DSR-MGMT (lo necesitan
para Borg). Sus claves solo permiten `borg serve` (Día 23), pero si una de
esas máquinas estuviera comprometida podría intentar adivinar contraseñas
de otros usuarios de DSR-MGMT, porque `PasswordAuthentication` sigue en
`yes`. Para el Día 26: desactivar las contraseñas en SSH
(`ssh_password_authentication: false`) o limitar con `Match Address` en
DSR-MGMT que desde esas IP solo entre el usuario `borg`.

**Otros:** DSR-WEB ya tiene su rol de copias aplicado
(`backup.yml --limit gestion,web`: `ok=12 changed=10 failed=0`) y su primera
copia `dsr-web-2026-12-18_1656` (752 archivos, 1,93 MB → 636 kB).

**Incidencia:** a mitad de la tanda 2 se activó el bloqueo de mayúsculas
del teclado y el comando se escribió en mayúsculas (`CLEAR: orden no
encontrada`). Se desactivó y se repitió.

**Capturas:**
- [ ] `dia25_tanda1.png` — resultados de DSR-MGMT y DSR-DB (tanda 1).
- [ ] `dia25_tanda2.png` — resultados de DSR-MGMT y DSR-WEB (tanda 2).
- [ ] `dia25_web.png` — consola de DSR-WEB (tanda 3): MySQL ABIERTO.
- [ ] `dia25_db.png` — consola de DSR-DB (tanda 3).
- [ ] `dia25_copia_web.png` — primera copia de DSR-WEB.

---

## Día 26 — Pruebas completas y corrección de errores

**Fecha:** 18/12/2026 · **Lugar:** clase (ORI3)
**Objetivo:** corregir lo detectado en el Día 25 y en el arranque, volver a
pasar todos los playbooks y repetir las pruebas.
**Máquinas encendidas:** DSR-FW y DSR-MGMT; DSR-WEB primero y DSR-DB después.

### Corrección 1 — SSH sin contraseñas y solo `borg` desde los servidores

**Problema (Día 25):** DSR-WEB y DSR-DB pueden llegar al puerto 22 de
DSR-MGMT (lo necesitan para Borg). Con `PasswordAuthentication yes`, un
servidor comprometido podría intentar adivinar contraseñas de otros usuarios
de DSR-MGMT.

**Solución (rol `seguridad`):**

| Cambio | Detalle |
|---|---|
| `ssh_password_authentication: false` | Los tres servidores solo aceptan claves (ya todos las usan) |
| `/etc/ssh/sshd_config.d/90-dsr-borg.conf` (solo DSR-MGMT) | `Match Address 10.10.20.10,10.10.40.10` → `AllowUsers borg` |

El handler hace `sshd -t` antes de reiniciar SSH, así que una configuración
mal escrita no deja la máquina sin acceso.

**Comprobación** (`scripts/dia26_comprobaciones.sh`, con `sshd -T`):

| Usuario | Origen | AllowUsers | Contraseñas |
|---|---|---|---|
| nacho | 10.10.10.10 (gestión) | (todos) | no |
| nacho | 10.10.20.10 (WEB) | borg | no |
| ansible | 10.10.40.10 (DB) | borg | no |
| borg | 10.10.20.10 / 10.10.40.10 | borg | no |

Prueba real desde DSR-WEB y DSR-DB con la clave de Borg y el usuario `nacho`:
`Permission denied (publickey)`, y en el registro de DSR-MGMT:
`User nacho from 10.10.20.10 not allowed because not listed in AllowUsers`
(igual desde `10.10.40.10`). Las copias de Borg siguen funcionando.

### Corrección 2 — node_exporter no arrancaba en DSR-MGMT

**Problema:** al encender DSR-MGMT apareció
`[FAILED] Failed to start prometheus-node-exporter.service`. En el registro:

```
listen tcp 10.10.10.10:9100: bind: cannot assign requested address
prometheus-node-exporter.service: Start request repeated too quickly.
```

node_exporter arrancaba antes de que NetworkManager levantara la VLAN 10,
fallaba al escuchar en `10.10.10.10` y, tras 6 intentos seguidos, systemd lo
dejaba parado. Grafana mostraba DSR-MGMT como **CAÍDO** aunque la máquina
estuviera encendida. En DSR-DB no pasaba: `ifupdown` levanta la red antes.

**Solución (rol `monitorizacion`):**
`/etc/systemd/system/prometheus-node-exporter.service.d/10-dsr-red.conf`

```ini
[Unit]
Wants=network-online.target
After=network-online.target
StartLimitIntervalSec=0

[Service]
Restart=on-failure
RestartSec=5s
```

Espera a que la red esté lista y, si aun así falla, lo reintenta cada 5 s sin
rendirse. Se aplica en DSR-MGMT y DSR-DB (en DSR-WEB va en Docker con
`restart: unless-stopped`).

**Prueba de reinicio:** tras `systemctl reboot` de DSR-MGMT, node_exporter
queda `active` con `NRestarts=0` (arrancó a la primera, a las 18:53:55) y
Prometheus marca `up=1` para dsr-mgmt y dsr-db. Ya no aparece el `[FAILED]`.

### Revisión — copias por cron

En DSR-WEB no existía `/var/log/dsr-backup.log`. No era un fallo:
`journalctl --list-boots` muestra que DSR-WEB se apagó a las 17:01 y volvió a
arrancar a las 18:27, así que nunca estuvo encendida en un minuto 15. En
DSR-DB el cron sí se ejecutó a las 17:15 y registró
`ERROR en la copia (borg rc=2)` porque DSR-MGMT estaba apagada: el script
detecta el fallo y lo deja en el registro, como debe.

### Pruebas completas

| Prueba | Resultado |
|---|---|
| `base.yml` + `monitorizacion.yml --limit gestion,web` | `dsr-mgmt changed=7`, `dsr-web changed=2`, `failed=0` |
| `site.yml --limit gestion,web` (todos los roles) | `dsr-mgmt ok=42 changed=0`, `dsr-web ok=39 changed=0` |
| `site.yml --limit gestion,datos` | Primera: `dsr-db changed=5` (correcciones); segunda: `changed=0` en las dos |
| node_exporter en DSR-MGMT tras la corrección | `active`, 0 reinicios |
| Prometheus `up` | dsr-mgmt 1, dsr-web 1, dsr-db 1, prometheus 1 (cada uno con su máquina encendida) |
| Portal (`curl` en DSR-WEB) | HTTP 200 |
| Pruebas del Día 25 (`mgmt,web` y `mgmt,db`) | MGMT 6+6, WEB 8, DB 7: **0 fallos** |

`site.yml` es idempotente en las tres máquinas: la infraestructura completa
se puede volver a aplicar sin cambios.

**Capturas:**
- [ ] `dia26_node_exporter_error.png` — registro con `bind: cannot assign requested address`.
- [ ] `dia26_comprobaciones.png` — salida de `dia26_comprobaciones.sh` (node_exporter y SSH).
- [ ] `dia26_ssh_allowusers.png` — `not allowed because not listed in AllowUsers`.
- [ ] `dia26_site_idempotente.png` — PLAY RECAP de `site.yml` con `changed=0`.
- [ ] `dia26_reinicio_mgmt.png` — node_exporter `active`, `NRestarts=0` y `up` tras reiniciar DSR-MGMT.

**Pendiente:** comprobar en `/var/log/dsr-backup.log` de DSR-DB que la copia
del cron de las 19:15 termina con `borg rc=0` (con DSR-MGMT encendida).

---

## Día 27 — Documentación final, Git y entrega

**Fecha:** 21/12/2026
**Objetivo:** dejar el repositorio listo para entregar: documentación al día
con el estado real, sin secretos y con la versión final marcada en Git.
**Máquinas encendidas:** ninguna.

**1. Revisión del repositorio**

| Comprobación | Resultado |
|---|---|
| Contraseñas en los ficheros | Ninguna: `vault.yml` solo tiene marcadores `CAMBIAR` |
| Contraseñas en el historial de Git | Ninguna |
| Secretos generados | Fuera de Git: `/root/dsr_app.pass` (DSR-DB), `/root/.borg-passphrase` (servidores), `/home/ansible/.dsr-secretos/` (DSR-MGMT) |

**2. Documentación actualizada**

| Fichero | Cambio |
|---|---|
| `README.md` | Reescrito con el estado final: funciones, estructura real (roles `grafana`, `docker/`, `web/`, `scripts/`), despliegue por parejas, seguridad, secretos y mejoras futuras. Se corrige que `vault.yml` estuviera "cifrado": solo tiene marcadores |
| `documentacion/arquitectura.md` | De "previsto" a "final": publicación del portal, reglas reales de pfSense, nftables, SSH, copias (retención, cron, append-only), monitorización y tabla de pruebas realizadas |
| `documentacion/guia-operacion.md` | **Nuevo:** encendido del laboratorio, despliegue, comprobaciones, copias y restauración, problemas conocidos y alta de un servidor nuevo |
| `scripts/README.md` | **Nuevo:** para qué sirve cada script y cuáles se siguen usando |
| `playbooks/site.yml` | Comentario de uso actualizado |
| `documentacion/planificacion.md` | Día 27 ✅: las 27 jornadas completadas |

**3. Git**

- Cada jornada tiene su rama `diaN-...`, fusionada en `main` al terminarla.
- La versión de entrega se marca con la etiqueta `v1.0`.

**Resumen del proyecto**

| Bloque | Días | Resultado |
|---|---|---|
| Diseño y VirtualBox | 1-3 | 4 VM, trunk 802.1Q `dsr-trunk` |
| pfSense | 4-9 | 4 VLAN, DHCP Kea, alias y reglas con denegación por defecto |
| Servidores | 10-17 | Debian 13, Apache con el portal, MySQL 8.4, Docker y Compose |
| Ansible | 18-20 | Roles `seguridad`, `firewall`, `servicios_web` y `base_datos` idempotentes |
| Monitorización | 21-22 | Prometheus y Grafana con panel provisionado |
| Copias | 23-24 | Borg cifrado, solo añadir, cada hora, poda y restauración probada |
| Pruebas | 25-26 | 40 comprobaciones entre VLAN sin fallos; 2 errores corregidos (SSH y node_exporter) |
| Entrega | 27 | Documentación final y versión `v1.0` |

**Pendiente para una siguiente fase:** HTTPS en el portal, formulario de
contacto, cifrar `vault.yml` con secretos reales, copia 3-2-1 fuera de
DSR-MGMT, alertas, quitar la IP provisional de la LAN de DSR-MGMT y
comprobar en `/var/log/dsr-backup.log` una copia por cron con
`borg rc=0`.
