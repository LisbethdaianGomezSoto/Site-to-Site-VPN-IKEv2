<div align="center">

<img src="assets/banner.svg" alt="Lab Cisco VPN IKEv2 GNS3" width="100%">

# LABORATORIO CISCO — VPN SITE-TO-SITE IPsec IKEv2

**Lisbeth Gómez · Matrícula 2025-0701**

![Cisco IOS](https://img.shields.io/badge/Cisco-IOS-1BA0D7?style=for-the-badge&logo=cisco&logoColor=white)
![GNS3](https://img.shields.io/badge/GNS3-Laboratorio-4C9BD6?style=for-the-badge)
![IPsec](https://img.shields.io/badge/IPsec-IKEv2-8B5CF6?style=for-the-badge)
![VTI](https://img.shields.io/badge/Tunnel-VTI-34D9F5?style=for-the-badge)

## ▶ Video de demostración

<a href="https://youtu.be/ID_DEL_VIDEO"><img src="assets/video.svg" alt="Ver el video de la demostración en YouTube" width="75%"></a>

**[https://youtu.be/ID_DEL_VIDEO](https://youtu.be/ID_DEL_VIDEO)**

[Topología](#topología) · [Direccionamiento](#plan-de-direccionamiento) · [Implementación](#implementación) · [Hallazgo CEF](#hallazgo-técnico-reenvío-cef) · [Configuraciones](#configuraciones)

</div>

---

## Índice

| # | Tema | Contenido |
|---:|---|---|
| 1 | [Propósito del laboratorio](#propósito-del-laboratorio) | Objetivo general y alcance |
| 2 | [Topología](#topología) | Topología en GNS3, diagrama y componentes |
| 3 | [Plan de direccionamiento](#plan-de-direccionamiento) | Tabla de direcciones IP |
| 4 | [Implementación](#implementación) | Los cinco objetivos con sus evidencias |
| 4.1 | [Direccionamiento y conectividad base](#1-direccionamiento-y-conectividad-base) | Interfaces y pings al ISP |
| 4.2 | [Base de Internet](#2-base-de-internet-rutas-nat-dhcp-y-seguridad-de-acceso) | Rutas, NAT, DHCP, VLAN y Port Security |
| 4.3 | [VPN IKEv2 con VTI](#3-vpn-ikev2-con-vti) | Configuración criptográfica y SA |
| 4.4 | [Dependencia del túnel](#4-dependencia-del-túnel) | Ping y trace con el túnel arriba y abajo |
| 4.5 | [Prueba de cifrado con Wireshark](#5-prueba-de-cifrado-con-wireshark) | ESP frente a ICMP en el ISP |
| 5 | [Acceso al servidor](#acceso-al-servidor) | SSH, web y red del servidor |
| 6 | [Hallazgo técnico: reenvío CEF](#hallazgo-técnico-reenvío-cef) | Ajuste necesario en Dynamips |
| 7 | [Configuraciones](#configuraciones) | Archivos de cada equipo |
| 8 | [Comandos principales de validación](#comandos-principales-de-validación) | Comandos usados en las pruebas |
| 9 | [Estructura del repositorio](#estructura-del-repositorio) | Árbol de carpetas |
| 10 | [Nota de seguridad y alcance](#nota-de-seguridad-y-alcance) | Consideraciones finales |

---

## Propósito del laboratorio

Diseñar, configurar y validar una red de dos sedes conectadas mediante una VPN Site-to-Site IPsec con IKEv2 y una interfaz virtual de túnel (VTI), utilizando GNS3 y equipos Cisco IOS.

El laboratorio integra direccionamiento IPv4, conectividad entre LAN, rutas por defecto, NAT/PAT en ambas sedes, DHCP para la red de usuarios, segmentación mediante VLAN, Port Security en el switch y un servidor WEB con servicios HTTP, HTTPS y SSH. También se verifica que la comunicación entre sedes dependa del túnel IPsec y se compara el tráfico cifrado ESP con el tráfico ICMP hacia la red externa simulada.

## Topología

<div align="center">

<img src="imagenes/01-topologia-gns3.png" alt="Topología en GNS3" width="100%">

**Topología en GNS3**

</div>

La topología construida en GNS3 incluye el nombre y la matrícula de la estudiante. Se observan las dos sedes separadas por el ISP: a la izquierda la sede de usuarios (PC-usuarios, SW1 y R-1) y a la derecha la sede del servidor (R-2 y SERVIDOR-WEB). Cada enlace muestra las interfaces utilizadas.

<div align="center">

<img src="diagramas/01-topologia-general.svg" alt="Diagrama de topología general" width="100%">

</div>

### Componentes

- **R1-LGOMEZ-0701:** router de la sede de usuarios; DHCP, NAT/PAT, ruta por defecto y extremo VTI.
- **SW1-LGOMEZ-0701:** VLAN 10 para usuarios, enlace trunk hacia R1 y Port Security en el puerto de acceso.
- **R2-LGOMEZ-0701:** router de la sede del servidor; NAT/PAT, ruta por defecto y extremo VTI.
- **ISP-LGOMEZ-0701:** red de tránsito entre los routers y Loopback `8.8.8.8/32` para simular Internet. No contiene rutas hacia las LAN privadas.
- **PC-usuarios:** cliente VPCS que obtiene su dirección mediante DHCP.
- **Servidor WEB Ubuntu 22.04:** dirección `10.7.1.66/27`, gateway `10.7.1.65`; servicios SSH, HTTP y HTTPS.

## Plan de direccionamiento

| Equipo / interfaz | Dirección | Máscara / prefijo | Función |
|---|---:|---:|---|
| R1 Fa0/0.10 | 10.7.1.1 | /26 | Gateway VLAN 10 y DHCP |
| PC-usuarios | DHCP: 10.7.1.11 (observada) | /26 | LAN usuarios |
| R1 Fa0/1 | 200.7.1.2 | /30 | WAN hacia ISP |
| ISP Fa0/0 | 200.7.1.1 | /30 | WAN hacia R1 |
| ISP Fa0/1 | 200.7.1.5 | /30 | WAN hacia R2 |
| R2 Fa0/0 | 200.7.1.6 | /30 | WAN hacia ISP |
| R2 Fa0/1 | 10.7.1.65 | /27 | Gateway LAN servidor |
| Servidor WEB eth0 | 10.7.1.66 | /27 | Servidor WEB |
| R1 Tunnel0 | 10.7.1.97 | /30 | Extremo VTI |
| R2 Tunnel0 | 10.7.1.98 | /30 | Extremo VTI |
| ISP Loopback0 | 8.8.8.8 | /32 | Simulación de Internet |

> `8.8.8.8` es una Loopback del router ISP dentro de GNS3. En este laboratorio representa un destino externo simulado; no significa que el tráfico esté saliendo a Internet público.

## Implementación

### 1. Direccionamiento y conectividad base

Se asignaron direcciones basadas en la matrícula y hostnames identificables. La topología GNS3 muestra el nombre de la estudiante y la matrícula.

<div align="center">

<img src="imagenes/02-r1-interfaces.png" alt="Interfaces de R1">

**Interfaces de R1**

</div>

R1 tiene la subinterfaz `Fa0/0.10` con 10.7.1.1 (gateway de la VLAN 10), `Fa0/1` con 200.7.1.2 hacia el ISP y `Tunnel0` con 10.7.1.97. Todas están en estado `up/up`.

<div align="center">

<img src="imagenes/03-r2-interfaces.png" alt="Interfaces de R2">

**Interfaces de R2**

</div>

R2 usa `Fa0/0` con 200.7.1.6 hacia el ISP, `Fa0/1` con 10.7.1.65 hacia la LAN del servidor y `Tunnel0` con 10.7.1.98, todas operativas.

<div align="center">

<img src="imagenes/04-isp-interfaces.png" alt="Interfaces del ISP">

**Interfaces del ISP**

</div>

El ISP tiene `Fa0/0` con 200.7.1.1 hacia R1, `Fa0/1` con 200.7.1.5 hacia R2 y la Loopback0 8.8.8.8 que simula Internet.

<div align="center">

<img src="imagenes/05-r1-ping-isp.png" alt="Ping de R1 al ISP">

**Ping de R1 al ISP**

</div>

R1 alcanza 200.7.1.1 con 5 de 5 respuestas, lo que confirma la conectividad del enlace WAN.

<div align="center">

<img src="imagenes/06-r2-ping-isp.png" alt="Ping de R2 al ISP">

**Ping de R2 al ISP**

</div>

R2 alcanza 200.7.1.5 con 5 de 5 respuestas, lo que confirma la conectividad de su enlace WAN.

### 2. Base de Internet: rutas, NAT, DHCP y seguridad de acceso

- Ruta por defecto desde R1 hacia `200.7.1.1`.
- Ruta por defecto desde R2 hacia `200.7.1.5`.
- NAT/PAT en R1 para `10.7.1.0/26`.
- NAT/PAT en R2 para `10.7.1.64/27`.
- DHCP en R1 para la LAN de usuarios, excluyendo `10.7.1.1–10.7.1.10`.
- VLAN 10 para usuarios, trunk 802.1Q hacia R1 y Port Security sticky en SW1 Gi0/1.
- El ISP mantiene sus redes WAN conectadas y la Loopback de prueba; no se agregan rutas a las LAN privadas.

<div align="center">

<img src="diagramas/03-flujo-nat-internet.svg" alt="Diagrama de flujo NAT e Internet" width="100%">

</div>

<div align="center">

<img src="diagramas/06-vlan-port-security.svg" alt="Diagrama de VLAN y Port Security" width="100%">

</div>

#### Rutas por defecto y rutas hacia la otra sede

<div align="center">

<img src="imagenes/07-r1-rutas.png" alt="Tabla de rutas de R1">

**Tabla de rutas de R1**

</div>

La ruta `S*` es la ruta por defecto hacia 200.7.1.1. La ruta estática `10.7.1.64/27` por 10.7.1.98 envía hacia el túnel el tráfico destinado a la LAN del servidor. La LAN de usuarios aparece conectada por `Fa0/0.10`.

<div align="center">

<img src="imagenes/08-r2-rutas.png" alt="Tabla de rutas de R2">

**Tabla de rutas de R2**

</div>

La ruta por defecto sale hacia 200.7.1.5. La ruta estática `10.7.1.0/26` por 10.7.1.97 envía hacia el túnel el tráfico dirigido a la LAN de usuarios.

#### El ISP no conoce las redes privadas

<div align="center">

<img src="imagenes/09-isp-rutas.png" alt="Tabla de rutas del ISP">

**Tabla de rutas del ISP**

</div>

El ISP solo tiene las redes 200.7.1.0/30 y 200.7.1.4/30 y la Loopback 8.8.8.8. No existe ninguna ruta hacia 10.7.1.0, por lo que las redes privadas no son alcanzables a través de él sin el túnel.

#### DHCP en la LAN de usuarios

<div align="center">

<img src="imagenes/10-r1-dhcp-config.png" alt="Configuración DHCP en R1">

**Configuración DHCP en R1**

</div>

El pool `USUARIOS` entrega direcciones de 10.7.1.0/26 con gateway 10.7.1.1 y DNS 8.8.8.8. Las direcciones de 10.7.1.1 a 10.7.1.10 están excluidas.

<div align="center">

<img src="imagenes/11-r1-dhcp-binding.png" alt="Asignación DHCP">

**Asignación DHCP**

</div>

R1 asignó 10.7.1.11 al cliente por la interfaz `Fa0/0.10`, con estado `Active`.

<div align="center">

<img src="imagenes/12-pc-dhcp.png" alt="Configuración recibida por PC-usuarios" width="60%">

**Configuración recibida por PC-usuarios**

</div>

El PC obtuvo 10.7.1.11/26, gateway 10.7.1.1 y DNS 8.8.8.8, con 10.7.1.1 como servidor DHCP.

#### NAT/PAT en ambas sedes

<div align="center">

<img src="imagenes/13-r1-nat-config.png" alt="NAT en R1">

**NAT en R1**

</div>

La subinterfaz de usuarios está marcada como `inside`, la WAN como `outside`, y la regla traduce con sobrecarga a la dirección de `FastEthernet0/1`.

<div align="center">

<img src="imagenes/14-r1-acl-nat.png" alt="ACL NAT-LAN de R1">

**ACL NAT-LAN de R1**

</div>

La ACL `NAT-LAN` permite la red 10.7.1.0/26 y registra coincidencias, lo que indica que el tráfico de usuarios es traducido.

<div align="center">

<img src="imagenes/15-r1-nat-translations.png" alt="Traducciones NAT de R1">

**Traducciones NAT de R1**

</div>

El PC 10.7.1.11 sale hacia 8.8.8.8 con la dirección pública 200.7.1.2 y un puerto distinto por cada solicitud, que es el comportamiento de la sobrecarga.

<div align="center">

<img src="imagenes/16-r2-nat-config.png" alt="NAT en R2">

**NAT en R2**

</div>

En R2 la interfaz hacia el servidor es `inside`, la WAN es `outside`, y la traducción usa la dirección de `FastEthernet0/0`.

<div align="center">

<img src="imagenes/35-servidor-ping-internet.png" alt="Ping del servidor a 8.8.8.8" width="75%">

**Ping del servidor a 8.8.8.8**

</div>

El servidor alcanza la Loopback del ISP, lo que demuestra la salida hacia la red externa simulada desde la sede del servidor.

<div align="center">

<img src="imagenes/17-r2-nat-translations.png" alt="Traducciones NAT de R2">

**Traducciones NAT de R2**

</div>

La dirección del servidor 10.7.1.66 se traduce a 200.7.1.6 al salir hacia 8.8.8.8.

#### VLAN y Port Security

<div align="center">

<img src="imagenes/18-sw1-vlan.png" alt="VLAN 10 en SW1">

**VLAN 10 en SW1**

</div>

La VLAN 10 se llama `USUARIOS` y tiene asignado el puerto Gi0/1, donde se conecta el PC.

<div align="center">

<img src="imagenes/19-sw1-trunk.png" alt="Trunk hacia R1">

**Trunk hacia R1**

</div>

Gi0/0 opera como trunk 802.1Q y solo permite la VLAN 10.

<div align="center">

<img src="imagenes/20-sw1-port-security.png" alt="Port Security en Gi0/1">

**Port Security en Gi0/1**

</div>

Port Security está habilitado con un máximo de una dirección MAC, una MAC sticky aprendida, modo de violación `Shutdown` y contador de violaciones en 0.

<div align="center">

<img src="imagenes/21-sw1-port-security-mac.png" alt="MAC aprendida por Port Security">

**MAC aprendida por Port Security**

</div>

La MAC 0050.7966.6800 del PC quedó registrada como `SecureSticky` en Gi0/1 de la VLAN 10.

### 3. VPN IKEv2 con VTI

La VPN se implementó mediante `Tunnel0` en ambos routers, protegida con un perfil IPsec e IKEv2.

| Parámetro | Valor |
|---|---|
| Cifrado IKEv2 | AES-CBC-256 |
| Integridad IKEv2 | SHA-256 |
| Grupo Diffie-Hellman | 14 |
| Autenticación | Clave precompartida `Itla0701` |
| Transform-set IPsec | ESP-AES-256 / SHA-256-HMAC |
| R1 Tunnel0 | 10.7.1.97/30 |
| R2 Tunnel0 | 10.7.1.98/30 |

La clave precompartida sigue el formato exigido por la práctica: `Itla` seguido de los últimos cuatro dígitos de la matrícula.

<div align="center">

<img src="diagramas/02-flujo-vpn-ikev2.svg" alt="Diagrama de negociación y túnel VPN" width="100%">

</div>

<div align="center">

<img src="imagenes/22-r1-crypto.png" alt="Configuración criptográfica de R1">

**Configuración criptográfica de R1**

</div>

Se observan el proposal `PROP-0701`, la policy `POL-0701`, el keyring `KR-0701` con la llave del par R2, el profile `PROF-0701`, el transform-set `TS-0701` y el perfil IPsec `IPSEC-0701`.

<div align="center">

<img src="imagenes/24-r2-crypto.png" alt="Configuración criptográfica de R2">

**Configuración criptográfica de R2**

</div>

R2 usa los mismos parámetros que R1, con el keyring apuntando a 200.7.1.2 y el profile con identidades invertidas.

<div align="center">

<img src="imagenes/23-r1-ikev2-sa.png" alt="IKEv2 SA en R1">

**IKEv2 SA en R1**

</div>

La asociación entre 200.7.1.2 y 200.7.1.6 está en estado `READY`, con AES-CBC de 256 bits, SHA-256, grupo DH 14 y autenticación PSK.

<div align="center">

<img src="imagenes/25-r2-ikev2-sa.png" alt="IKEv2 SA en R2">

**IKEv2 SA en R2**

</div>

R2 muestra la misma asociación en estado `READY`, vista desde el extremo contrario.

<div align="center">

<img src="imagenes/26-r1-ipsec-sa.png" alt="IPsec SA en R1">

**IPsec SA en R1**

</div>

Las SA de entrada y salida están `ACTIVE`, con transform `esp-256-aes esp-sha256-hmac`. Los contadores de paquetes encapsulados, desencapsulados, cifrados y verificados avanzan y los errores de envío y recepción permanecen en 0.

<div align="center">

<img src="imagenes/27-r2-ipsec-sa.png" alt="IPsec SA en R2">

**IPsec SA en R2**

</div>

R2 también registra paquetes encapsulados y desencapsulados sin errores, lo que confirma que el tráfico cifrado circula en ambos sentidos.

### 4. Dependencia del túnel

La comunicación entre el PC de usuarios y el servidor remoto se valida con el túnel activo. Luego se deshabilita temporalmente `Tunnel0` en R1 y se repite la prueba para demostrar la interrupción. Finalmente, se restaura la interfaz y se confirma la recuperación.

<div align="center">

<img src="diagramas/04-dependencia-tunel.svg" alt="Diagrama de dependencia del túnel" width="100%">

</div>

<div align="center">

<img src="imagenes/30-ping-pc-servidor.png" alt="Ping del PC al servidor con el túnel activo" width="75%">

**Ping del PC al servidor con el túnel activo**

</div>

El PC alcanza 10.7.1.66 con 5 de 5 respuestas y TTL 63, lo que indica un salto de enrutamiento a través de R1.

<div align="center">

<img src="imagenes/31-trace-tunel-arriba.png" alt="Traceroute con el túnel activo" width="75%">

**Traceroute con el túnel activo**

</div>

El primer salto es el gateway 10.7.1.1 y el segundo es el propio servidor 10.7.1.66, que responde con `Destination port unreachable`, señal de que el destino fue alcanzado.

<div align="center">

<img src="imagenes/32-tunel-shutdown.png" alt="Tunnel0 deshabilitado en R1" width="75%">

**Tunnel0 deshabilitado en R1**

</div>

Se ejecuta `shutdown` en `Tunnel0`. Los mensajes del sistema confirman que la línea y el enlace pasaron a `down` y que ISAKMP quedó desactivado.

<div align="center">

<img src="imagenes/33-ping-falla-tunel-abajo.png" alt="Falla con el túnel abajo" width="75%">

**Falla con el túnel abajo**

</div>

Sin el túnel, el tráfico hacia 10.7.1.66 sigue la ruta por defecto hacia el ISP. El ISP responde `Destination host unreachable` desde 200.7.1.1 porque no conoce las redes privadas. Esto demuestra que el servidor solo es alcanzable con el túnel activo.

### 5. Prueba de cifrado con Wireshark

La captura se realiza en el enlace entre R1 y el ISP. Se genera tráfico hacia el servidor de la otra sede y hacia la Loopback `8.8.8.8`.

Filtro combinado:

```wireshark
esp || (icmp && ip.addr == 8.8.8.8)
```

- **ESP:** tráfico protegido por IPsec entre las direcciones WAN `200.7.1.2` y `200.7.1.6`.
- **ICMP hacia 8.8.8.8:** tráfico de prueba hacia la red externa simulada por el ISP.

<div align="center">

<img src="diagramas/05-cifrado-esp-vs-icmp.svg" alt="Comparación entre tráfico ESP e ICMP" width="100%">

</div>

<div align="center">

<img src="imagenes/37-wireshark-esp-icmp.png" alt="Captura de Wireshark en el enlace ISP–R1" width="100%">

**Captura de Wireshark en el enlace ISP–R1**

</div>

Las filas ESP corresponden al tráfico entre sedes: solo son visibles las direcciones WAN, el protocolo y el SPI, y el contenido interno aparece cifrado en el panel hexadecimal. Las filas ICMP, resaltadas en rosa, muestran los ping hacia 8.8.8.8 en claro, con origen 200.7.1.2 (dirección traducida por NAT), tipo de mensaje, identificador y secuencia legibles. La comparación evidencia que el tráfico entre las LAN viaja protegido y el tráfico hacia Internet no.

## Acceso al servidor

<div align="center">

<img src="imagenes/34-servidor-ip.png" alt="Configuración de red del servidor" width="75%">

**Configuración de red del servidor**

</div>

La interfaz `eth0` tiene la dirección 10.7.1.66/27 en la LAN del laboratorio.

<div align="center">

<img src="imagenes/36-ssh-puerto-22.png" alt="Servicio SSH desde R1" width="75%">

**Servicio SSH desde R1**

</div>

Desde R1 se abre una conexión al puerto 22 del servidor, que responde con el banner de OpenSSH sobre Ubuntu. Esto confirma que el servicio SSH es accesible a través del túnel.

## Hallazgo técnico: reenvío CEF

Con la VPN establecida, el tráfico generado por los routers atravesaba el túnel, pero el tráfico en tránsito entre las LAN y Tunnel0 no. El servidor recibía las solicitudes y respondía correctamente (verificado con `tcpdump`), por lo que se descartaron el servidor, ARP, NAT y las rutas.

El problema se resolvió deshabilitando CEF en las interfaces de entrada hacia el túnel, lo que fuerza el reenvío por proceso:

| Router | Interfaces con `no ip route-cache cef` |
|---|---|
| R1 | Fa0/0 y Tunnel0 |
| R2 | Fa0/1 |

No se determinó la causa exacta; es consistente con una limitación de la imagen IOS emulada en Dynamips. La VPN operó correctamente en todo momento, según las SA activas y los contadores de IPsec.

<div align="center">

<img src="imagenes/28-r1-parche-cef.png" alt="Ajuste CEF en R1">

**Ajuste CEF en R1**

</div>

El comando `no ip route-cache cef` aparece en `Tunnel0` y en `FastEthernet0/0`.

<div align="center">

<img src="imagenes/29-r2-parche-cef.png" alt="Ajuste CEF en R2">

**Ajuste CEF en R2**

</div>

El comando `no ip route-cache cef` aparece en `FastEthernet0/1`, la interfaz por la que llegan las respuestas del servidor.

## Configuraciones

Los archivos de configuración de los equipos están en [`configs/`](configs/):

- [R1-LGOMEZ-0701](configs/R1-LGOMEZ-0701.txt)
- [R2-LGOMEZ-0701](configs/R2-LGOMEZ-0701.txt)
- [ISP-LGOMEZ-0701](configs/ISP-LGOMEZ-0701.txt)
- [SW1-LGOMEZ-0701](configs/SW1-LGOMEZ-0701.txt)

La configuración del servidor Ubuntu y su script de preparación están en [`server/`](server/). La guía de pruebas está en [`docs/pruebas.md`](docs/pruebas.md).

## Comandos principales de validación

```cisco
show ip interface brief
show ip route
show ip dhcp binding
show ip dhcp pool
show ip nat translations
show ip nat statistics
show crypto ikev2 sa
show crypto ipsec sa
show interface tunnel0
```

En SW1:

```cisco
show vlan brief
show interfaces trunk
show port-security interface gi0/1
```

En Ubuntu:

```bash
ip addr
ip route
ss -tlnp | grep -E ':22|:80|:443'
```

## Estructura del repositorio

```text
Lab_Cisco_VPN_IKEv2_GNS3/
├── README.md
├── LICENSE
├── .gitignore
├── assets/
│   ├── banner.svg
│   └── video.svg
├── configs/
│   ├── R1-LGOMEZ-0701.txt
│   ├── R2-LGOMEZ-0701.txt
│   ├── ISP-LGOMEZ-0701.txt
│   └── SW1-LGOMEZ-0701.txt
├── diagramas/
│   ├── 01-topologia-general.svg
│   ├── 02-flujo-vpn-ikev2.svg
│   ├── 03-flujo-nat-internet.svg
│   ├── 04-dependencia-tunel.svg
│   ├── 05-cifrado-esp-vs-icmp.svg
│   └── 06-vlan-port-security.svg
├── docs/
│   └── pruebas.md
├── imagenes/
└── server/
    ├── servidor-web.md
    └── configurar-servidor.sh
```

## Nota de seguridad y alcance

Este proyecto es un laboratorio académico en GNS3. La llave precompartida `Itla0701` es la definida por la práctica y no se utiliza fuera del entorno de laboratorio. No se publican contraseñas de usuarios, llaves privadas ni tokens.

---

<div align="center">

**LABORATORIO ACADÉMICO · GNS3 · CISCO IOS · IPsec IKEv2**

Lisbeth Gómez · 2025-0701

</div>
