# Arquitectura - DataSafe Recovery (DSR)

Estado final de la infraestructura (Día 27). Las decisiones y las pruebas de
cada parte están en [diario.md](diario.md).

## 1. Esquema general

```text
                          INTERNET
                              │
        Equipo anfitrión: http://localhost:8080
                              │  (NAT de VirtualBox: 127.0.0.1:8080 → WAN:80)
                       ┌──────▼──────┐
                       │   DSR-FW    │  pfSense CE 2.9.2
                       │  WAN (NAT)  │  Port forward WAN:80 → DSR-WEB:80
                       └──────┬──────┘
                              │  Trunk 802.1Q (red interna "dsr-trunk")
        ┌───────────────┬─────┴─────────┬───────────────┐
        │               │               │               │
    VLAN 10         VLAN 20         VLAN 30         VLAN 40
    GESTIÓN           DMZ          SERVICIOS          DATOS
 10.10.10.0/24   10.10.20.0/24   10.10.30.0/24   10.10.40.0/24
        │               │          (reservada)          │
  ┌─────▼─────┐   ┌─────▼─────┐                   ┌─────▼─────┐
  │ DSR-MGMT  │   │  DSR-WEB  │                   │  DSR-DB   │
  │ Ansible   │   │ Apache 2.4│──── 3306 ────────►│ MySQL 8.4 │
  │ Prometheus│   │ Docker    │                   │           │
  │ Grafana   │   │ node_exp. │                   │ node_exp. │
  │ Borg repo │◄──┤ (cont.)   │                   │           │
  └─────┬─────┘   └───────────┘                   └─────┬─────┘
        ▲  SSH 22 (solo usuario borg, borg serve --append-only)
        └───────────────────────────────────────────────┘
```

## 2. Máquinas virtuales

| VM | Sistema | VLAN | IP | Servicios | RAM | CPU | Disco |
|---|---|---|---|---|---|---|---|
| DSR-FW | pfSense CE 2.9.2 | WAN + 10/20/30/40 | 10.10.x.1 | Firewall, router, DHCP (Kea), DNS | 1 GB | 1 | 10 GB |
| DSR-MGMT | Debian 13 + Xfce | 10 | 10.10.10.10 | Ansible, Prometheus, Grafana, repositorio Borg, node_exporter | 2 GB | 2 | 25 GB |
| DSR-WEB | Debian 13 | 20 | 10.10.20.10 | Apache 2.4, Docker, node_exporter (contenedor) | 2 GB | 2 | 20 GB |
| DSR-DB | Debian 13 | 40 | 10.10.40.10 | MySQL 8.4 LTS, node_exporter | 2 GB | 1 | 20 GB |

Discos dinámicos guardados en el disco externo (`E:\Maquinas proyecto`) para
trabajar en casa y en clase. En el equipo de clase (ORI3) caben como máximo
tres máquinas encendidas: DSR-FW más dos servidores.

## 3. Redes

| VLAN | Nombre | Red | Puerta de enlace | Uso |
|---|---|---|---|---|
| 10 | Gestión | 10.10.10.0/24 | 10.10.10.1 | Administración, automatización, monitorización y copias |
| 20 | DMZ | 10.10.20.0/24 | 10.10.20.1 | Portal web publicado |
| 30 | Servicios | 10.10.30.0/24 | 10.10.30.1 | Reservada para servicios internos |
| 40 | Datos | 10.10.40.0/24 | 10.10.40.1 | Base de datos |

**VirtualBox:**

- **DSR-FW:** adaptador 1 en NAT (WAN) con la regla `web-dsr`
  (TCP `127.0.0.1:8080` → `80`); adaptador 2 en la red interna `dsr-trunk`
  en modo promiscuo "Permitir todo", con las VLAN 10/20/30/40 de pfSense.
- **Servidores Debian:** un adaptador en `dsr-trunk`; la etiqueta de VLAN se
  pone dentro de Debian (`enp0s3.10`, `enp0s3.20`, `enp0s3.40`).
  DSR-MGMT usa NetworkManager (con la ruta `10.10.0.0/16` por la VLAN 10);
  DSR-WEB y DSR-DB usan `ifupdown`.

Se usa un trunk 802.1Q porque VirtualBox solo ofrece cuatro adaptadores desde
la interfaz gráfica y pfSense necesitaría cinco (WAN + 4 VLAN).

## 4. Publicación del portal

```text
Navegador del anfitrión → localhost:8080 → NAT de VirtualBox → WAN de pfSense:80
  → port forward "wan a web http 80" → DSR-WEB 10.10.20.10:80 (Apache)
```

En la WAN de pfSense está desmarcado *Block private networks*, porque la red
NAT de VirtualBox usa direcciones privadas.

## 5. Reglas de firewall (pfSense)

Política por defecto: **denegar**. Alias: `DSR_MGMT`, `DSR_WEB`, `DSR_DB`,
`VLANS_INTERNAS` (las cuatro redes) y `PUERTOS_WEB` (80, 443).

| Interfaz | Regla | Puerto |
|---|---|---|
| GESTION | Pass → `VLANS_INTERNAS` | 22 (SSH) |
| GESTION | Pass → `VLANS_INTERNAS` | 9100 (métricas) |
| GESTION | Pass → This Firewall | 443 (panel) y 53 (DNS) |
| GESTION | Pass → `!VLANS_INTERNAS` | 80, 443 (Internet) |
| DMZ | Pass `DSR_WEB` → `DSR_DB` | 3306 (MySQL) |
| DMZ | Pass `DSR_WEB` → `DSR_MGMT` | 22 (copias Borg) |
| DMZ | Block → GESTION y DATOS | Cualquiera |
| DMZ | Pass → This Firewall | 53 (DNS) |
| DMZ | Pass → `!VLANS_INTERNAS` | 80, 443 (Internet) |
| SERVICIOS | Pass → This Firewall / `!VLANS_INTERNAS` | 53 / 80, 443 |
| DATOS | Pass `DSR_DB` → `DSR_MGMT` | 22 (copias Borg) |
| DATOS | Pass → This Firewall / `!VLANS_INTERNAS` | 53 / 80, 443 |
| WAN | Port forward → `DSR_WEB` | 80 |

## 6. Firewall local (nftables, rol `firewall`)

Tabla propia `inet dsr_filtro` con política `drop` en entrada (no borra las
reglas de Docker).

| Servidor | Entrada permitida |
|---|---|
| Todos | 22 y 9100 desde `10.10.10.0/24` |
| DSR-MGMT | 22 desde `10.10.20.10` y `10.10.40.10` (Borg) |
| DSR-WEB | 80 y 443 |
| DSR-DB | 3306 solo desde `10.10.20.10` |

## 7. SSH (rol `seguridad`)

- Solo claves (`PasswordAuthentication no`), `PermitRootLogin no`,
  `MaxAuthTries 3`.
- En DSR-MGMT: `Match Address 10.10.20.10,10.10.40.10` → `AllowUsers borg`.
- El usuario `ansible` (sudo sin contraseña) entra en los servidores con la
  clave `~/.ssh/id_ed25519` de DSR-MGMT.

## 8. Copias de seguridad (rol `backup`)

```text
DSR-WEB  /etc, /var/www/dsr, /opt/dsr ───────────────┐
                                                      ├─► SSH (usuario borg) ─► DSR-MGMT
DSR-DB   /etc + mysqldump de la base dsr ────────────┘    /srv/backups/borg/<servidor>
```

| Aspecto | Configuración |
|---|---|
| Herramienta | BorgBackup, cifrado `repokey-blake2`, compresión `zstd,6`, deduplicación |
| Acceso | Clave `/root/.ssh/id_borg` de cada servidor, restringida a `borg serve --restrict-to-path <su repositorio> --append-only` |
| Programación | Cada hora en el minuto 15 (`/usr/local/sbin/dsr-backup.sh`, cron de root) |
| Poda | Cada hora en el minuto 45 en DSR-MGMT como `borg` (`dsr-borg-prune.sh`): `--keep-hourly 24 --keep-daily 7 --keep-weekly 4 --keep-monthly 6` + `borg compact` |
| Registros | `/var/log/dsr-backup.log` y `/var/log/dsr-borg-prune.log`, rotados con logrotate (4 semanas) |
| Restauración | Probada con `scripts/dia24_prueba_restauracion.sh` (registro borrado y recuperado: `RESTAURACION_OK`) |

La copia es cada hora porque las máquinas solo se encienden en clase. Los
clientes solo pueden **añadir** copias; las antiguas se podan desde DSR-MGMT.

## 9. Monitorización (roles `monitorizacion` y `grafana`)

| Componente | Dónde | Escucha |
|---|---|---|
| node_exporter | DSR-MGMT y DSR-DB (paquete), DSR-WEB (Docker) | IP de su VLAN, puerto 9100 |
| Prometheus | DSR-MGMT | `127.0.0.1:9090`, intervalo 15 s, retención 15 días |
| Grafana 13 | DSR-MGMT | `127.0.0.1:3000` |

Panel **DSR - Servidores** (provisionado): estado ACTIVO/CAÍDO, tiempo
encendido, CPU, RAM, disco y tráfico de red de las VLAN, con filtro por
servidor. node_exporter espera a `network-online.target` y se reintenta cada
5 s (corrección del Día 26).

## 10. Pruebas realizadas

| Prueba | Día | Resultado |
|---|---|---|
| VLAN, DHCP y reglas de pfSense | 6-9 | Correcto |
| Portal desde el anfitrión (`localhost:8080`) | 13 | HTTP 200 |
| Web → MySQL y bloqueo de otros orígenes | 15 y 25 | Correcto |
| `ansible all -m ping` y playbooks idempotentes | 18-26 | `changed=0` en la segunda ejecución |
| Métricas en Prometheus y Grafana | 21-22 | `up=1` en los servidores encendidos |
| Copia con Borg y restauración | 23-24 | `RESTAURACION_OK` |
| Aislamiento entre VLAN (40 comprobaciones) | 25 | 0 fallos |
| SSH sin contraseñas y solo `borg` desde los servidores | 26 | `not allowed because not listed in AllowUsers` |
| `site.yml` completo en las tres máquinas | 26 | `changed=0` |
| Reinicio de DSR-MGMT (node_exporter) | 26 | `active`, 0 reinicios |
