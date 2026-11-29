# Arquitectura - DataSafe Recovery (DSR)

## 1. Esquema general

```text
                         INTERNET
                             │
                    (NAT de VirtualBox)
                             │
                      ┌──────▼──────┐
                      │   DSR-FW    │
                      │  pfSense CE │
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
 │ Ansible   │   │  Apache   │                   │  MySQL 8  │
 │ Prometheus│   │  Docker   │                   │           │
 │ Grafana   │   │           │                   │           │
 │ Borg repo │   │           │                   │           │
 └───────────┘   └───────────┘                   └───────────┘
```

## 2. Máquinas virtuales

| VM | Sistema | VLAN | IP | Servicios | RAM | CPU | Disco |
|---|---|---|---|---|---|---|---|
| DSR-FW | pfSense CE | WAN + 10/20/30/40 | 10.10.x.1 | Firewall, router, DHCP | 1 GB | 1 | 10 GB |
| DSR-MGMT | Debian 13 | 10 | 10.10.10.10 | Ansible, Prometheus, Grafana, repositorio Borg | 2 GB | 2 | 25 GB |
| DSR-WEB | Debian 13 | 20 | 10.10.20.10 | Apache 2.4, Docker, Docker Compose | 2 GB | 2 | 20 GB |
| DSR-DB | Debian 13 | 40 | 10.10.40.10 | MySQL 8 | 2 GB | 1 | 20 GB |

Discos de tamaño dinámico. En el equipo de clase (ORI3) se trabajará con
un máximo de tres máquinas encendidas a la vez: DSR-FW más dos servidores.

## 3. Redes

| VLAN | Nombre | Red | Puerta de enlace | Uso |
|---|---|---|---|---|
| 10 | Gestión | 10.10.10.0/24 | 10.10.10.1 | Administración, automatización, monitorización y copias |
| 20 | DMZ | 10.10.20.0/24 | 10.10.20.1 | Servicios publicados (portal web) |
| 30 | Servicios | 10.10.30.0/24 | 10.10.30.1 | Reservada para servicios internos |
| 40 | Datos | 10.10.40.0/24 | 10.10.40.1 | Base de datos |

### Configuración de red en VirtualBox

- **DSR-FW**
  - Adaptador 1: NAT (WAN).
  - Adaptador 2: red interna `dsr-trunk`, modo promiscuo "Permitir todo".
    Sobre esta interfaz se crean en pfSense las VLAN 10, 20, 30 y 40.
- **Servidores Debian**: un adaptador en la red interna `dsr-trunk`.
  La etiqueta de VLAN se configura dentro de Debian (paquete `vlan`,
  interfaz del tipo `enp0s3.10`).

Se usa un trunk 802.1Q porque VirtualBox solo permite cuatro adaptadores
desde la interfaz gráfica y pfSense necesitaría cinco (WAN + 4 VLAN).

## 4. Reglas de firewall previstas (pfSense)

Política por defecto: **denegar todo** y permitir solo lo necesario.

| Origen | Destino | Puerto | Acción | Motivo |
|---|---|---|---|---|
| VLAN 10 Gestión | Todas las VLAN | 22 (SSH) | Permitir | Administración y Ansible |
| VLAN 10 Gestión | Todas las VLAN | 9100 | Permitir | Prometheus recoge métricas (node_exporter) |
| VLAN 10 Gestión | DSR-FW | 443 | Permitir | Panel web de pfSense |
| Internet (WAN) | DSR-WEB | 80/443 | Permitir | Acceso al portal web |
| DSR-WEB | DSR-DB | 3306 | Permitir | La web consulta MySQL |
| Servidores | DSR-MGMT | 22 | Permitir | Envío de copias a BorgBackup |
| Todas | Internet | 80/443/53 | Permitir | Actualizaciones y DNS |
| VLAN 20 DMZ | VLAN 10 Gestión | Cualquiera | **Bloquear** | La DMZ no puede llegar a gestión |
| VLAN 20 DMZ | VLAN 40 Datos | Distinto de 3306 | **Bloquear** | Solo MySQL hacia datos |
| Resto | Resto | Cualquiera | **Bloquear** | Denegación por defecto |

## 5. Copias de seguridad

```text
DSR-WEB (web y configuración) ──┐
                                ├──► BorgBackup (SSH) ──► DSR-MGMT:/srv/backups/borg
DSR-DB  (volcado de MySQL)    ──┘
```

Copias cifradas, deduplicadas e incrementales, programadas con cron y
con una prueba de restauración documentada.

## 6. Monitorización

Prometheus (DSR-MGMT) recoge métricas de `node_exporter` en cada
servidor: CPU, RAM, disco y disponibilidad. Grafana las muestra en un
panel de control.

## 7. Pruebas previstas

- Conectividad entre VLAN según las reglas permitidas.
- Aislamiento: la DMZ no puede acceder a la red de gestión.
- Acceso web al portal desde fuera.
- Conexión de la web a MySQL y bloqueo de otros orígenes.
- `ansible all -m ping` y ejecución de `site.yml`.
- Copia con BorgBackup y restauración de un archivo.
- Métricas visibles en Prometheus y Grafana.
