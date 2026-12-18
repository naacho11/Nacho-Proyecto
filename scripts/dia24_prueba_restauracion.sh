#!/bin/bash
# Día 24 - Prueba de restauración en DSR-DB (BorgBackup + MySQL)
# Uso desde DSR-MGMT (usuario ansible, raíz del repositorio):
#   ansible datos -b -m script -a scripts/dia24_prueba_restauracion.sh
#
# 1. Inserta un registro de prueba en dsr.contactos
# 2. Hace una copia con dsr-backup.sh
# 3. Simula la pérdida borrando el registro
# 4. Extrae el volcado de MySQL de la última copia y lo importa
# 5. Comprueba que el registro ha vuelto, verifica la copia y limpia
set -euo pipefail
. /etc/dsr-backup.env

MARCA="prueba-restauracion-$(date +%Y%m%d-%H%M%S)"
DESTINO=/var/tmp/dsr-restauracion
contar() { mysql -N dsr -e "SELECT COUNT(*) FROM contactos WHERE nombre='$MARCA'"; }

echo "1) Registro de prueba: $MARCA"
mysql dsr -e "INSERT INTO contactos (nombre, email, mensaje) VALUES ('$MARCA', 'prueba@dsr.lan', 'Prueba de restauracion Dia 24')"
echo "   En la base de datos: $(contar)"

echo "2) Copia de seguridad"
/usr/local/sbin/dsr-backup.sh | grep -E "^==|Archive name|Number of files"
ARCHIVO="$(borg list --last 1 --short)"
echo "   Ultima copia: $ARCHIVO"

echo "3) Simulo la perdida: borro el registro"
mysql dsr -e "DELETE FROM contactos WHERE nombre='$MARCA'"
echo "   En la base de datos: $(contar)"

echo "4) Restauro desde Borg"
rm -rf "$DESTINO"
install -d -m 0700 "$DESTINO"
cd "$DESTINO"
borg extract "::$ARCHIVO" var/backups/dsr/mysql-dsr.sql etc/hostname
ls -l "$DESTINO/var/backups/dsr/mysql-dsr.sql"
mysql < "$DESTINO/var/backups/dsr/mysql-dsr.sql"

echo "5) Comprobacion"
echo "   En la base de datos: $(contar)"
if [ "$(contar)" = "1" ]; then
  echo "   El registro ha vuelto: RESTAURACION_OK"
else
  echo "   El registro NO ha vuelto: RESTAURACION_FALLIDA"
  exit 1
fi
diff -q etc/hostname /etc/hostname && echo "   /etc/hostname restaurado identico al original"
borg check --archives-only --last 1 && echo "   borg check de la ultima copia: correcto"

echo "6) Limpieza"
mysql dsr -e "DELETE FROM contactos WHERE nombre='$MARCA'"
rm -rf "$DESTINO"
echo "   Registro de prueba y archivos temporales eliminados"
