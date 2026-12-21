# DataSafe Recovery (DSR)

Infraestructura de copias de seguridad, monitorización y recuperación ante
desastres para pequeñas y medianas empresas de la provincia de Valencia,
montada en VirtualBox, segmentada con VLAN 802.1Q, protegida por pfSense y
automatizada con Ansible.

**Alumno:** Nacho Herrero Llopis ·
**Ciclo:** 2.º CFGS Administración de Sistemas Informáticos en Red ·
**Código del proyecto:** IF_ASIR_02_NHL · **Curso:** 2026

---

## Qué hace la infraestructura

- Publica el **portal web de DSR** en una DMZ (Apache 2.4), visible desde
  fuera a través de pfSense.
- Guarda los datos en una **red aislada** (MySQL 8.4), a la que solo llega
  el servidor web por el puerto 3306.
- Hace **copias de seguridad cifradas** cada hora con BorgBackup hacia un
  repositorio en la red de gestión, en modo *solo añadir*, con poda
  automática y una **prueba de restauración** documentada.
- **Monitoriza** los servidores con Prometheus y un panel de Grafana.
- Controla el tráfico con **denegación por defecto** en dos capas: pfSense
  entre VLAN y `nftables` en cada servidor.
- Toda la configuración de los servidores está en **Ansible**: se puede
  reconstruir y volver a aplicar sin cambios (`site.yml` idempotente).

---

## Máquinas virtuales

| VM | Sistema | VLAN | IP | Función |
|---|---|---|---|---|
| DSR-FW | pfSense CE 2.9.2 | WAN + 10/20/30/40 | 10.10.x.1 | Firewall, router, DHCP (Kea) y DNS |
| DSR-MGMT | Debian 13 + Xfce | 10 Gestión | 10.10.10.10 | Ansible, Prometheus, Grafana y repositorio BorgBackup |
| DSR-WEB | Debian 13 | 20 DMZ | 10.10.20.10 | Apache 2.4 (portal), Docker y node_exporter en contenedor |
| DSR-DB | Debian 13 | 40 Datos | 10.10.40.10 | MySQL 8.4 LTS |

La VLAN 30 (Servicios, `10.10.30.0/24`) está creada y reservada para
servicios internos futuros. Detalles en
[documentacion/arquitectura.md](documentacion/arquitectura.md).

---

## Tecnologías

| Área | Tecnología |
|---|---|
| Virtualización | Oracle VirtualBox (red interna `dsr-trunk` con 802.1Q) |
| Sistema operativo | Debian 13 "trixie" |
| Firewall y VLAN | pfSense CE 2.9.2; `nftables` en cada servidor |
| Servidor web | Apache HTTP Server 2.4 |
| Base de datos | MySQL Community Server 8.4 LTS (repositorio oficial de Oracle) |
| Contenedores | Docker Engine y Docker Compose |
| Automatización | Ansible (core 2.19) y scripts Bash |
| Monitorización | Prometheus, node_exporter y Grafana 13 |
| Copias de seguridad | BorgBackup (cifrado `repokey-blake2`), cron y logrotate |
| Control de versiones | Git y GitHub |

---

## Estructura del repositorio

```text
Nacho-Proyecto/
├── ansible.cfg                  # Inventario y ruta de roles
├── inventario/inventory.ini     # Grupos gestion, web y datos (servidores)
├── variables/
│   ├── general.yml              # Redes, IP, nombres y puertos
│   └── vault.yml                # Marcadores de secretos (ver "Secretos")
├── playbooks/
│   ├── site.yml                 # Todo el proyecto en un solo playbook
│   ├── base.yml                 # seguridad + firewall
│   ├── servicios.yml            # servicios_web + base_datos
│   ├── monitorizacion.yml       # Prometheus y node_exporter
│   ├── grafana.yml              # Grafana y panel
│   └── backup.yml               # BorgBackup, cron y poda
├── roles/
│   ├── seguridad/               # SSH, actualizaciones automáticas, sysctl
│   ├── firewall/                # nftables por servidor (política drop)
│   ├── servicios_web/           # Apache, portal, Docker y Compose (DSR-WEB)
│   ├── base_datos/              # MySQL 8.4, base dsr y usuario dsr_app (DSR-DB)
│   ├── monitorizacion/          # Prometheus (DSR-MGMT) y node_exporter
│   ├── grafana/                 # Grafana con origen de datos y panel provisionados
│   └── backup/                  # Borg: repositorio, claves, script, cron y poda
├── plantillas/apache_dsr.conf.j2  # VirtualHost del portal
├── docker/web/docker-compose.yml  # node_exporter en DSR-WEB
├── web/index.html               # Portal de DataSafe Recovery
├── scripts/                     # Scripts de cada jornada y de pruebas (ver scripts/README.md)
├── documentacion/
│   ├── arquitectura.md          # Diseño final: red, reglas, copias, monitorización
│   ├── guia-operacion.md        # Cómo arrancar, desplegar, comprobar y restaurar
│   ├── diario.md                # Registro de las 27 jornadas
│   ├── planificacion.md         # Planificación de las 27 horas
│   └── capturas/                # Capturas para la memoria
└── Proyecto/                    # Documentos del proyecto intermodular
```

---

## Despliegue rápido

Ansible se ejecuta en **DSR-MGMT** como usuario `ansible`, desde la raíz del
repositorio, y entra con claves SSH en DSR-WEB y DSR-DB:

```bash
ansible all -m ping                         # comprobar la conexión
ansible-playbook playbooks/site.yml          # aplicar todo el proyecto
```

En el equipo de clase solo caben tres máquinas encendidas a la vez, así que
se aplica por parejas (DSR-MGMT siempre debe ir en el `--limit`, porque
tiene Prometheus, Grafana y el repositorio de copias):

```bash
ansible-playbook playbooks/site.yml --limit gestion,web
ansible-playbook playbooks/site.yml --limit gestion,datos
```

El procedimiento completo (orden de arranque, comprobaciones, restauración y
problemas conocidos) está en
[documentacion/guia-operacion.md](documentacion/guia-operacion.md).

---

## Seguridad

- **pfSense:** denegación por defecto entre VLAN. Gestión solo llega a los
  servidores por SSH (22) y métricas (9100); la DMZ solo llega a MySQL de
  DSR-DB y al SSH de DSR-MGMT para las copias; Datos solo al SSH de
  DSR-MGMT. Salida a Internet solo por 80/443.
- **nftables en cada servidor:** política `drop` con lo mínimo abierto
  (por ejemplo, MySQL solo acepta `10.10.20.10`).
- **SSH:** solo con claves, sin `root` y con `MaxAuthTries 3`. En DSR-MGMT,
  desde DSR-WEB y DSR-DB solo se admite el usuario `borg`, cuya clave solo
  puede ejecutar `borg serve --append-only` sobre su propio repositorio.
- **Servicios internos:** MySQL y node_exporter solo escuchan en la IP de su
  VLAN; Prometheus y Grafana solo en `127.0.0.1`.
- **Copias:** cifradas, deduplicadas y en modo solo añadir: un servidor
  comprometido no puede borrar el historial.

Las pruebas de seguridad del Día 25 y del Día 26 (40 comprobaciones de
conexiones entre VLAN) dieron **0 fallos**.

---

## Secretos

No hay contraseñas en el repositorio:

- `variables/vault.yml` solo contiene marcadores (`CAMBIAR`). Si se ponen
  valores reales, hay que cifrarlo antes con `ansible-vault encrypt` y
  ejecutar los playbooks con `--ask-vault-pass`.
- Mientras tanto, los roles generan los secretos en las propias máquinas:
  la contraseña de `dsr_app` en `/root/dsr_app.pass` (DSR-DB) y la frase de
  paso de Borg de cada servidor en `/home/ansible/.dsr-secretos/` (DSR-MGMT),
  fuera de Git. **Esa frase de paso debe guardarse también fuera de las
  máquinas virtuales**: sin ella las copias no se pueden leer.

---

## Estado final

Las 27 jornadas planificadas están completadas (ver
[documentacion/planificacion.md](documentacion/planificacion.md)). Mejoras
previstas para una siguiente fase:

- HTTPS (443) en el portal y formulario de contacto sobre la tabla `contactos`.
- Cifrar `vault.yml` con secretos reales.
- Tercera copia fuera de DSR-MGMT (regla 3-2-1), por ejemplo en el disco externo.
- Alertas en Grafana/Prometheus (`up == 0`, copia fallida).
- Quitar a DSR-MGMT la IP provisional de la LAN (`192.168.1.100`).
- Usar la VLAN 30 para servicios internos.

---

## Autor

Nacho Herrero Llopis — Proyecto DataSafe Recovery (DSR) — 2.º ASIR — 2026
