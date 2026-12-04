# Guía rápida de pruebas

## DHCP y conectividad

PC-usuarios:
```text
show ip
ping 10.7.1.1
ping 8.8.8.8
```

R1:
```cisco
show ip dhcp binding
show ip dhcp pool
show ip nat translations
show ip nat statistics
```

## NAT de la sede servidor

Servidor Ubuntu:
```bash
ping -c 5 8.8.8.8
```

R2:
```cisco
show ip nat translations
show ip nat statistics
```

## IKEv2 / IPsec / VTI

En ambos routers:
```cisco
show interface tunnel0
show crypto ikev2 sa
show crypto ipsec sa
```

## VLAN y Port Security

SW1:
```cisco
show vlan brief
show interfaces trunk
show port-security interface gi0/1
```

## Dependencia del túnel

Con el túnel activo, desde PC-usuarios:
```text
ping 10.7.1.66
trace 10.7.1.66
```

En R1, bajar temporalmente:
```cisco
configure terminal
interface Tunnel0
shutdown
end
```

Desde PC-usuarios, comprobar que falla:
```text
ping 10.7.1.66
```

Restaurar inmediatamente:
```cisco
configure terminal
interface Tunnel0
no shutdown
end
```

Confirmar recuperación:
```text
ping 10.7.1.66
```

## Wireshark

Capturar el enlace R1–ISP. Generar desde PC-usuarios:
```text
ping 10.7.1.66
ping 8.8.8.8
```

Filtro:
```wireshark
esp || (icmp && ip.addr == 8.8.8.8)
```
