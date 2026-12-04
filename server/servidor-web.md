# Servidor WEB — Ubuntu Server 22.04

## Parámetros

| Parámetro | Valor |
|---|---|
| Sistema operativo | Ubuntu Server 22.04 |
| Interfaz | `eth0` |
| Dirección IPv4 | `10.7.1.66/27` |
| Gateway | `10.7.1.65` |
| DNS usado en el laboratorio | `8.8.8.8` |
| Servicios | OpenSSH, Apache HTTP y HTTPS |
| Puertos | TCP 22, 80 y 443 |

## Configuración de red de laboratorio

Los siguientes comandos aplican la configuración temporalmente a `eth0`:

```bash
ip addr flush dev eth0
ip addr add 10.7.1.66/27 dev eth0
ip link set eth0 up
ip route replace default via 10.7.1.65
printf 'nameserver 8.8.8.8\\n' > /etc/resolv.conf
```

> La configuración con `ip addr` puede perderse al reiniciar el contenedor. Si se requiere persistencia, configurar Netplan o el mecanismo de red propio de la imagen Docker/GNS3.

## Instalar y habilitar servicios

```bash
apt update
apt install -y apache2 openssh-server openssl
mkdir -p /run/sshd
service ssh start
service apache2 start
```

## HTTPS con certificado autofirmado

El laboratorio utiliza un certificado autofirmado para habilitar HTTPS:

```bash
mkdir -p /etc/ssl/web-lab
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \\
  -keyout /etc/ssl/web-lab/web.lab.local.key \\
  -out /etc/ssl/web-lab/web.lab.local.crt \\
  -subj "/CN=web.lab.local"
```

Crear un sitio HTTPS de Apache:

```bash
cat > /etc/apache2/sites-available/web-lab-ssl.conf <<'EOF'
<VirtualHost *:443>
    ServerName web.lab.local
    DocumentRoot /var/www/html
    SSLEngine on
    SSLCertificateFile /etc/ssl/web-lab/web.lab.local.crt
    SSLCertificateKeyFile /etc/ssl/web-lab/web.lab.local.key
</VirtualHost>
EOF

a2enmod ssl
a2ensite web-lab-ssl
service apache2 restart
```

## Verificación

```bash
ip addr
ip route
ss -tlnp | grep -E ':22|:80|:443'
```

Pruebas desde la LAN de usuarios:

```bash
ping 10.7.1.66
```

Desde un navegador:

- `http://10.7.1.66`
- `https://10.7.1.66`

Desde un equipo con cliente SSH:

```bash
ssh lgomez@10.7.1.66
```

La autenticación SSH depende de la cuenta y contraseña o llave configurada localmente. No publicar contraseñas, llaves privadas ni archivos de certificado privado en el repositorio.
