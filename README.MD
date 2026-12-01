# Scripts de administración para Ubuntu
 
Colección de dos scripts en Bash con menús interactivos para administrar un sistema Ubuntu desde la terminal, sin tener que recordar la sintaxis de cada comando.
 
| Script | Descripción |
|---|---|
| `gestor_ubuntu.sh` | Gestor general: usuarios, grupos, contraseñas, permisos, propietarios, firewall, red y DNS. |
| `admn_IPv4.sh` | Gestor de múltiples direcciones IPv4 persistentes mediante NetworkManager (Grupo 6). |
 
---
 
## Requisitos
 
- Ubuntu (o derivada) con **Bash**.
- Ejecución como **root** (ambos scripts comprueban el `EUID` y se detienen si no lo eres).
- Herramientas utilizadas:
  - `gestor_ubuntu.sh`: `useradd`, `userdel`, `usermod`, `gpasswd`, `passwd`, `chage`, `chmod`, `chown`, `openssl`, `ufw`, `ip`, `ping` y `dig`/`nslookup`/`resolvectl` (con alternativas si alguna falta).
  - `admn_IPv4.sh`: `ip` y `nmcli` (**NetworkManager**).
## Instalación y uso
 
```bash
# Dar permisos de ejecución
chmod +x gestor_ubuntu.sh admn_IPv4.sh
 
# Gestor general
sudo ./gestor_ubuntu.sh
 
# Gestor de direcciones IPv4
sudo ./admn_IPv4.sh
```
 
---
 
## `gestor_ubuntu.sh`
 
Menú principal con submenús. Cada submenú tiene la opción `0` para volver.
 
### 1. Usuarios
- Crear usuario (con directorio `/home/<usuario>`, shell `/bin/bash` y solicitud de contraseña).
- Eliminar usuario (con opción de borrar o conservar su directorio personal).
- Consultar información de un usuario (`id` y entrada en `/etc/passwd`).
- Listar usuarios del sistema con UID ≥ 1000.
### 2. Grupos
- Crear grupo.
- Añadir un usuario a un grupo.
- Quitar un usuario de un grupo.
- Consultar los grupos de un usuario.
### 3. Contraseñas y políticas
- Generar contraseñas seguras con OpenSSL (Base64 y Hex).
- Bloquear / desbloquear la contraseña de un usuario.
- Consultar el estado de la contraseña y su caducidad (`passwd -S` y `chage -l`).
- Modificar los días máximos de validez de la contraseña (`-1` desactiva la caducidad).
### 4. Permisos
- Consultar permisos de un archivo o directorio (formato octal y simbólico).
- Modificar permisos en modo octal (ej. `755`).
- Modificar permisos en modo simbólico (ej. `u+x,go-w`).
### 5. Propietarios
- Cambiar usuario y/o grupo propietario de un archivo o directorio, con opción recursiva.
### 7. Firewall (UFW)
- Consultar estado y reglas.
- Activar / desactivar UFW.
- Permitir o denegar un puerto TCP/UDP.
### 8. Red TCP/IP
- Consultar interfaces y direcciones IP.
- Consultar la tabla de enrutamiento.
- Comprobar conectividad con `ping`.
### 9. DNS
- Consultar los servidores DNS configurados.
- Comprobar la resolución de un dominio (`dig` o `nslookup`).
### 10. Salir
 
> **Nota:** la numeración del menú principal salta la opción 6 (no está implementada).
 
---
 
## `admn_IPv4.sh`
 
Permite tener **varias direcciones IPv4 en una misma interfaz** y que se mantengan tras reiniciar, guardándolas en el perfil de NetworkManager.
 
Al iniciar, el script:
 
1. Detecta la interfaz de red principal (la primera que no sea `lo`).
2. Obtiene el perfil de NetworkManager asociado (activo o, si no, el primero que coincida). Si no existe ninguno, usa `netplan-<interfaz>`.
### Opciones del menú
1. **Consultar direcciones IPv4 actuales** de la interfaz.
2. **Añadir una dirección IPv4 persistente** (formato CIDR, ej. `192.168.1.60/24`). Pone el método IPv4 en `manual` y reactiva la conexión.
3. **Eliminar una dirección IPv4** del perfil (se debe indicar exactamente con su máscara).
4. **Verificar la configuración guardada** en NetworkManager (método, direcciones, gateway y DNS).
5. **Reiniciar la conexión** para aplicar cambios.
0. **Salir**.
> **Importante:** al añadir una IP, el método del perfil pasa a `manual`, por lo que la interfaz deja de obtener la configuración por DHCP. Asegúrate de que el perfil tenga gateway y DNS definidos o podrías perder la conectividad. Se recomienda probar primero en una máquina virtual.
 
---
 
## Advertencias de seguridad
 
- Ambos scripts realizan cambios reales en el sistema (usuarios, permisos, firewall, red). Úsalos con cuidado.
- Desactivar UFW o cambiar la configuración de red por SSH puede cortar tu acceso remoto.
- Eliminar usuarios con su directorio personal es irreversible.
- Las contraseñas generadas con OpenSSL se muestran en pantalla: cópialas y limpia la terminal si es necesario.
## Estructura del repositorio
 
```
.
├── admn_IPv4.sh
├── gestor_ubuntu.sh
└── README.md
```
 