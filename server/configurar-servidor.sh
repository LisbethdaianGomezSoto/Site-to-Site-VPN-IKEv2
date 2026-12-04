#!/usr/bin/env bash
# Configuración base del servidor WEB Ubuntu 22.04 para el laboratorio GNS3.
# Ejecutar como root. Ajustar la interfaz si en otra imagen no se llama eth0.
# La dirección de red se aplica temporalmente y puede requerir persistencia en Netplan.

set -e

ip addr flush dev eth0
ip addr add 10.7.1.66/27 dev eth0
ip link set eth0 up
ip route replace default via 10.7.1.65
printf 'nameserver 8.8.8.8\n' > /etc/resolv.conf

apt update
DEBIAN_FRONTEND=noninteractive apt install -y apache2 openssh-server openssl

mkdir -p /run/sshd
service ssh start
service apache2 start

mkdir -p /etc/ssl/web-lab
if [ ! -f /etc/ssl/web-lab/web.lab.local.key ] || [ ! -f /etc/ssl/web-lab/web.lab.local.crt ]; then
  openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/ssl/web-lab/web.lab.local.key \
    -out /etc/ssl/web-lab/web.lab.local.crt \
    -subj "/CN=web.lab.local"
fi

cat > /etc/apache2/sites-available/web-lab-ssl.conf <<'EOF'
<VirtualHost *:443>
    ServerName web.lab.local
    DocumentRoot /var/www/html
    SSLEngine on
    SSLCertificateFile /etc/ssl/web-lab/web.lab.local.crt
    SSLCertificateKeyFile /etc/ssl/web-lab/web.lab.local.key
</VirtualHost>
EOF

cat > /var/www/html/index.html <<'EOF'
<!doctype html>
<html lang="es">
<head><meta charset="utf-8"><title>Servidor WEB - Laboratorio VPN</title></head>
<body>
  <h1>Servidor WEB operativo</h1>
  <p>Laboratorio GNS3 - VPN Site-to-Site IPsec IKEv2</p>
  <p>Servidor: 10.7.1.66</p>
</body>
</html>
EOF

a2enmod ssl
a2ensite web-lab-ssl
service apache2 restart

echo "Configuración aplicada. Verifique con: ss -tlnp | grep -E ':22|:80|:443'"
