# DataSafe Recovery (DSR)

## Descripción del proyecto

DataSafe Recovery (DSR) es un proyecto de infraestructura destinado a
ofrecer servicios de copias de seguridad, replicación, monitorización y
recuperación ante desastres para pequeñas y medianas empresas de la
provincia de Valencia.

El proyecto plantea una infraestructura virtualizada con VirtualBox,
segmentada mediante VLAN 802.1Q y protegida por un firewall pfSense.
La configuración de los servidores se automatiza con Ansible y todo el
código y la documentación se versionan con Git.

**Alumno:** Nacho Herrero Llopis

**Ciclo:** 2.º CFGS Administración de Sistemas Informáticos en Red

**Código del proyecto:** IF_ASIR_02_NHL

---

## Objetivo de la infraestructura

Diseñar y montar una infraestructura segura, automatizada y preparada
para la continuidad del negocio, que permita:

- Publicar el portal web de DSR de forma segura en una DMZ.
- Almacenar los datos de la empresa en una red aislada.
- Realizar copias de seguridad cifradas y comprobar su restauración.
- Monitorizar el estado de los servidores y servicios.
- Controlar el tráfico entre redes con una política de denegación por defecto.
- Automatizar la configuración de los servidores con Ansible.
- Mantener un historial de cambios de toda la infraestructura con Git.

---

## Máquinas virtuales

| VM | Sistema | VLAN | IP | Función |
|---|---|---|---|---|
| DSR-FW | pfSense CE | WAN + todas | 10.10.x.1 | Firewall, router y VLAN |
| DSR-MGMT | Debian 13 | 10 Gestión | 10.10.10.10 | Ansible, Prometheus, Grafana y repositorio BorgBackup |
| DSR-WEB | Debian 13 | 20 DMZ | 10.10.20.10 | Apache 2.4, Docker y Docker Compose |
| DSR-DB | Debian 13 | 40 Datos | 10.10.40.10 | MySQL 8 |

La VLAN 30 (Servicios internos, 10.10.30.0/24) queda creada y reservada
para servicios internos futuros.

---

## Tecnologías utilizadas

| Área | Tecnología |
|---|---|
| Virtualización | Oracle VM VirtualBox |
| Sistema operativo | Debian 13 |
| Firewall y VLAN | pfSense Community Edition, VLAN 802.1Q |
| Servidor web | Apache HTTP Server 2.4 |
| Base de datos | MySQL Community Server 8.4 LTS (repositorio APT oficial de MySQL) |
| Contenedores | Docker Engine y Docker Compose |
| Automatización | Ansible y scripts Bash |
| Monitorización | Prometheus y Grafana |
| Copias de seguridad | BorgBackup, scripts Bash y cron |
| Control de versiones | Git y GitHub |

---

## Estructura del repositorio

```text
Nacho-Proyecto/
│
├── playbooks/
│   └── site.yml                  # Playbook principal de Ansible
│
├── roles/
│   ├── seguridad/                # SSH, usuarios, actualizaciones
│   ├── firewall/                 # Firewall local nftables de cada servidor
│   ├── servicios_web/            # Apache y Docker (DSR-WEB)
│   ├── base_datos/               # MySQL (DSR-DB)
│   ├── monitorizacion/           # Prometheus, Grafana y node_exporter
│   └── backup/                   # BorgBackup y scripts de copia
│
├── variables/
│   ├── general.yml               # Variables comunes (red, nombres, puertos)
│   └── vault.yml                 # Variables sensibles (cifradas con Ansible Vault)
│
├── plantillas/
│   └── apache_dsr.conf.j2        # VirtualHost de Apache del portal DSR
│
├── inventario/
│   └── inventory.ini             # Servidores gestionados por Ansible
│
├── documentacion/
│   ├── arquitectura.md           # Diseño de red, máquinas y reglas
│   ├── diario.md                 # Registro de cada jornada de trabajo
│   ├── capturas/                 # Capturas para la memoria
│   └── planificacion.md          # Planificación de las 27 horas
│
├── Proyecto/                     # Documentos del proyecto intermodular
│
├── ansible.cfg                   # Configuración de Ansible (inventario y roles)
└── README.md
```

---

## Automatización

Ansible se ejecuta desde **DSR-MGMT** (VLAN 10) y se conecta por SSH
con claves a DSR-WEB y DSR-DB. pfSense se configura desde su panel web
y su configuración se exporta a `documentacion/` como copia.

Prueba básica de conexión:

```bash
ansible all -m ping
```

Ejecución del playbook principal:

```bash
ansible-playbook playbooks/site.yml --ask-vault-pass
```

Las contraseñas no se guardan en claro en el repositorio: el archivo
`variables/vault.yml` se cifra con `ansible-vault encrypt`.

---

## Seguridad

- Política de denegación por defecto en pfSense entre todas las VLAN.
- El servidor web está en la DMZ y no tiene acceso a la red de gestión.
- MySQL solo acepta conexiones desde DSR-WEB por el puerto 3306.
- Acceso administrativo solo desde la VLAN de gestión, mediante SSH con claves.
- Sin acceso SSH directo desde Internet.
- Copias de seguridad cifradas y almacenadas fuera del servidor de datos.

---

## Autor

Nacho Herrero Llopis — Proyecto DataSafe Recovery (DSR) — 2.º ASIR — 2026
