#!/bin/bash
# Día 25 - Pruebas de seguridad: aislamiento entre VLAN, puertos y reglas
#
# Comprueba desde la máquina donde se ejecuta qué conexiones TCP están
# permitidas y cuáles bloqueadas, y lo compara con lo esperado según las
# reglas de pfSense (Día 9) y el nftables de cada servidor (Día 19).
#
# Uso: dia25_pruebas.sh <máquinas encendidas>
#   dia25_pruebas.sh mgmt,db      (las pruebas contra máquinas apagadas se omiten)
# Desde DSR-MGMT con Ansible:
#   ansible gestion,datos -b -m script -a "scripts/dia25_pruebas.sh mgmt,db"
#
# Estados:
#   ABIERTO    la conexión se establece
#   FILTRADO   no hay respuesta en 3 s (un firewall descarta el paquete)
#   RECHAZADO  llega pero se rechaza (no hay servicio, o el nombre no resuelve)
# Una prueba "bloqueado" es correcta si el estado no es ABIERTO.

set -u
ENCENDIDAS=",${1:-mgmt,web,db},"
YO="$(hostname -s)"
ok=0; fallos=0; omitidas=0

MGMT=10.10.10.10; WEB=10.10.20.10; DB=10.10.40.10

probar() {
  # probar <máquina destino|-> <ip o nombre> <puerto> <abierto|bloqueado> <descripción>
  local maq="$1" ip="$2" puerto="$3" esperado="$4" desc="$5" estado rc res
  if [ "$maq" != "-" ] && [[ "$ENCENDIDAS" != *",$maq,"* ]]; then
    printf '%-6s %-9s %-9s %-21s %s\n' "-" "$esperado" "-" "$ip:$puerto" "$desc (OMITIDA: $maq apagada)"
    omitidas=$((omitidas + 1))
    return
  fi
  timeout 3 bash -c "exec 3<>/dev/tcp/$ip/$puerto" 2>/dev/null
  rc=$?
  case $rc in
    0) estado=ABIERTO ;;
    124) estado=FILTRADO ;;
    *) estado=RECHAZADO ;;
  esac
  if { [ "$esperado" = abierto ] && [ "$estado" = ABIERTO ]; } ||
     { [ "$esperado" = bloqueado ] && [ "$estado" != ABIERTO ]; }; then
    res=OK; ok=$((ok + 1))
  else
    res=FALLO; fallos=$((fallos + 1))
  fi
  printf '%-6s %-9s %-9s %-21s %s\n' "$res" "$esperado" "$estado" "$ip:$puerto" "$desc"
}

echo "== Pruebas de seguridad desde $YO ($(date '+%F %T'))"
printf '%-6s %-9s %-9s %-21s %s\n' "RES" "ESPERADO" "ESTADO" "DESTINO" "PRUEBA"

case "$YO" in
  dsr-mgmt)
    # VLAN 10 GESTION: solo SSH y métricas hacia las VLAN
    probar web  $WEB 22   abierto   "SSH a DSR-WEB"
    probar web  $WEB 9100 abierto   "node_exporter de DSR-WEB"
    probar web  $WEB 80   bloqueado "HTTP de DSR-WEB (gestion solo 22/9100)"
    probar db   $DB  22   abierto   "SSH a DSR-DB"
    probar db   $DB  9100 abierto   "node_exporter de DSR-DB"
    probar db   $DB  3306 bloqueado "MySQL de DSR-DB (solo desde WEB)"
    probar -    10.10.10.1 443 abierto "Panel de pfSense"
    probar -    10.10.10.1 53  abierto "DNS de pfSense"
    probar -    deb.debian.org 443 abierto "Internet HTTPS"
    ;;
  dsr-web)
    # VLAN 20 DMZ: MySQL a DB, SSH (Borg) a MGMT, internet 80/443
    probar db   $DB  3306 abierto   "MySQL de DSR-DB"
    probar db   $DB  22   bloqueado "SSH a DSR-DB"
    probar db   $DB  9100 bloqueado "node_exporter de DSR-DB"
    probar mgmt $MGMT 22   abierto   "SSH a DSR-MGMT (Borg)"
    probar mgmt $MGMT 9100 bloqueado "node_exporter de DSR-MGMT"
    probar mgmt $MGMT 9090 bloqueado "Prometheus de DSR-MGMT"
    probar mgmt $MGMT 3000 bloqueado "Grafana de DSR-MGMT"
    probar -    10.10.10.1 443 bloqueado "Panel pfSense (IP de GESTION)"
    probar -    10.10.20.1 443 bloqueado "Panel pfSense (IP de DMZ)"
    probar -    deb.debian.org 443 abierto   "Internet HTTPS"
    probar -    github.com 22      bloqueado "Internet SSH (solo 80/443)"
    ;;
  dsr-db)
    # VLAN 40 DATOS: solo SSH (Borg) a MGMT e internet 80/443
    probar mgmt $MGMT 22   abierto   "SSH a DSR-MGMT (Borg)"
    probar mgmt $MGMT 9100 bloqueado "node_exporter de DSR-MGMT"
    probar mgmt $MGMT 3000 bloqueado "Grafana de DSR-MGMT"
    probar web  $WEB 80   bloqueado "HTTP de DSR-WEB"
    probar web  $WEB 22   bloqueado "SSH a DSR-WEB"
    probar -    10.10.10.1 443 bloqueado "Panel pfSense (IP de GESTION)"
    probar -    10.10.40.1 443 bloqueado "Panel pfSense (IP de DATOS)"
    probar -    deb.debian.org 443 abierto   "Internet HTTPS"
    probar -    github.com 22      bloqueado "Internet SSH (solo 80/443)"
    ;;
  *)
    echo "Máquina no prevista: $YO"
    exit 2
    ;;
esac

echo "Puertos en escucha: $(ss -Htln | awk '{print $4}' | sort -u | tr '\n' ' ')"
echo "RESULTADO $YO: OK=$ok FALLOS=$fallos OMITIDAS=$omitidas"
[ "$fallos" -eq 0 ]
