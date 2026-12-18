#!/bin/bash
# Día 26 - Comprobaciones después de las correcciones (ejecutar como root en DSR-MGMT)
#   bash /home/ansible/nacho-proyecto/scripts/dia26_comprobaciones.sh
# Las pruebas con Ansible solo se hacen contra los servidores que respondan.

REPO=/home/ansible/nacho-proyecto
ans() { su - ansible -c "cd $REPO && $*"; }

echo "== 1. node_exporter en DSR-MGMT"
echo "   Estado: $(systemctl is-active prometheus-node-exporter)"
echo "   Reinicios desde el arranque del servicio: $(systemctl show -p NRestarts --value prometheus-node-exporter)"
echo "   Ajuste de arranque (10-dsr-red.conf):"
grep -E '^(Wants|After|StartLimitIntervalSec|Restart|RestartSec)=' \
  /etc/systemd/system/prometheus-node-exporter.service.d/10-dsr-red.conf | sed 's/^/     /'

echo
echo "== 2. Configuración efectiva de SSH en DSR-MGMT (sshd -T)"
printf '   %-8s %-13s %-12s %s\n' USUARIO ORIGEN ALLOWUSERS CONTRASENAS
for caso in "nacho 10.10.10.10" "nacho 10.10.20.10" "ansible 10.10.40.10" "borg 10.10.20.10" "borg 10.10.40.10"; do
  set -- $caso
  cfg="$(sshd -T -C "user=$1,addr=$2,host=prueba,laddr=10.10.10.10,lport=22")"
  allow="$(awk '/^allowusers /{print $2}' <<<"$cfg")"
  pass="$(awk '/^passwordauthentication /{print $2}' <<<"$cfg")"
  printf '   %-8s %-13s %-12s %s\n' "$1" "$2" "${allow:-(todos)}" "$pass"
done

echo
echo "== 3. Prueba real: entrar en DSR-MGMT desde los servidores con la clave de Borg"
for grupo in web datos; do
  if ans "ansible $grupo -m ping -o" > /dev/null 2>&1; then
    echo "   [$grupo] como nacho (debe fallar):"
    ans "ansible $grupo -b -a 'ssh -i /root/.ssh/id_borg -o BatchMode=yes -o ConnectTimeout=5 -l nacho 10.10.10.10 true'" 2>&1 \
      | grep -E 'Permission denied|rc=' | sed 's/^/     /'
  else
    echo "   [$grupo] apagado: se omite"
  fi
done
sleep 1
echo "   Registro de SSH en DSR-MGMT (último minuto):"
journalctl -u ssh --since "-1min" -o cat --no-pager | grep -E 'not allowed|Accepted' | tail -n 4 | sed 's/^/     /'

echo
echo "== 4. Prometheus: estado de los destinos (up)"
wget -qO- 'http://127.0.0.1:9090/api/v1/query?query=up' | python3 -c '
import json, sys
for r in json.load(sys.stdin)["data"]["result"]:
    m = r["metric"]
    print("   %-11s %-20s up=%s" % (m.get("servidor", m.get("job")), m["instance"], r["value"][1]))
'

echo
echo "== 5. Servicios y copias en los servidores encendidos"
if ans "ansible web -m ping -o" > /dev/null 2>&1; then
  echo "   [web] portal: HTTP $(ans "ansible web -a 'curl -s -o /dev/null -w %{http_code} http://localhost/'" 2>/dev/null | tail -n 1)"
  echo "   [web] últimas líneas de /var/log/dsr-backup.log:"
  ans "ansible web -b -a 'tail -n 6 /var/log/dsr-backup.log'" 2>/dev/null | tail -n 6 | sed 's/^/     /'
fi
if ans "ansible datos -m ping -o" > /dev/null 2>&1; then
  echo "   [datos] últimas líneas de /var/log/dsr-backup.log:"
  ans "ansible datos -b -a 'tail -n 6 /var/log/dsr-backup.log'" 2>/dev/null | tail -n 6 | sed 's/^/     /'
fi
echo "== Fin de las comprobaciones"
