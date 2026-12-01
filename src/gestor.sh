#!/bin/bash

# Verificar ejecución como root (necesario para la mayoría de operaciones administrativas)
if [[ $EUID -ne 0 ]]; then
   echo "Este script debe ejecutarse como root (usa: sudo ./gestor_ubuntu.sh)" 
   exit 1
fi

pausa() {
    echo ""
    read -p "Presiona [Enter] para continuar..."
}

# 1. GESTIÓN DE USUARIOS
menu_usuarios() {
    while true; do
        clear
        echo "=== 1. GESTIÓN DE USUARIOS ==="
        echo "1. Crear usuario"
        echo "2. Eliminar usuario"
        echo "3. Consultar información de usuario"
        echo "4. Listar usuarios del sistema (UID >= 1000)"
        echo "0. Volver al menú principal"
        read -p "Selecciona una opción: " op

        case $op in
            1)
                read -p "Nombre del nuevo usuario: " user
                if id "$user" &>/dev/null; then
                    echo "El usuario '$user' ya existe."
                else
                    useradd -m -s /bin/bash "$user" && echo "Usuario '$user' creado con directorio /home/$user."
                    passwd "$user"
                fi
                pausa
                ;;
            2)
                read -p "Nombre del usuario a eliminar: " user
                if id "$user" &>/dev/null; then
                    read -p "¿Eliminar también su directorio personal (/home/$user)? (s/n): " del_home
                    if [[ "$del_home" == "s" || "$del_home" == "S" ]]; then
                        userdel -r "$user" && echo "Usuario y directorio eliminados."
                    else
                        userdel "$user" && echo "Usuario eliminado (directorio conservado)."
                    fi
                else
                    echo "El usuario '$user' no existe."
                fi
                pausa
                ;;
            3)
                read -p "Nombre del usuario a consultar: " user
                if id "$user" &>/dev/null; then
                    id "$user"
                    grep "^$user:" /etc/passwd
                else
                    echo "El usuario '$user' no existe."
                fi
                pausa
                ;;
            4)
                echo "Usuarios estándar:"
                awk -F: '$3 >= 1000 && $3 < 65534 {print $1 " (UID: " $3 ")"}' /etc/passwd
                pausa
                ;;
            0) break ;;
            *) echo "Opción no válida."; sleep 1 ;;
        esac
    done
}

# 2. GESTIÓN DE GRUPOS
menu_grupos() {
    while true; do
        clear
        echo "=== 2. GESTIÓN DE GRUPOS ==="
        echo "1. Crear grupo"
        echo "2. Añadir usuario a un grupo"
        echo "3. Quitar usuario de un grupo"
        echo "4. Consultar grupos de un usuario"
        echo "0. Volver al menú principal"
        read -p "Selecciona una opción: " op

        case $op in
            1)
                read -p "Nombre del nuevo grupo: " grupo
                if getent group "$grupo" &>/dev/null; then
                    echo "El grupo '$grupo' ya existe."
                else
                    groupadd "$grupo" && echo "Grupo '$grupo' creado."
                fi
                pausa
                ;;
            2)
                read -p "Usuario: " user
                read -p "Grupo: " grupo
                if id "$user" &>/dev/null && getent group "$grupo" &>/dev/null; then
                    usermod -aG "$grupo" "$user" && echo "Usuario '$user' añadido a '$grupo'."
                else
                    echo "Error: Verifica que tanto el usuario como el grupo existan."
                fi
                pausa
                ;;
            3)
                read -p "Usuario: " user
                read -p "Grupo: " grupo
                if id "$user" &>/dev/null && getent group "$grupo" &>/dev/null; then
                    gpasswd -d "$user" "$grupo" && echo "Usuario '$user' eliminado de '$grupo'."
                else
                    echo "Error: Verifica que tanto el usuario como el grupo existan."
                fi
                pausa
                ;;
            4)
                read -p "Usuario a consultar: " user
                groups "$user" 2>/dev/null || echo "Usuario no encontrado."
                pausa
                ;;
            0) break ;;
            *) echo "Opción no válida."; sleep 1 ;;
        esac
    done
}

# 3. CONTRASEÑAS Y POLÍTICAS
menu_contrasenas() {
    while true; do
        clear
        echo "=== 3. CONTRASEÑAS Y CADUCIDAD ==="
        echo "1. Generar contraseña segura con OpenSSL"
        echo "2. Bloquear contraseña de usuario"
        echo "3. Desbloquear contraseña de usuario"
        echo "4. Consultar estado de contraseña (bloqueo/caducidad)"
        echo "5. Modificar política de caducidad (días máximos)"
        echo "0. Volver al menú principal"
        read -p "Selecciona una opción: " op

        case $op in
            1)
                read -p "Longitud en bytes (ej. 12): " len
                len=${len:-12}
                echo "Contraseña generada (Base64): $(openssl rand -base64 "$len")"
                echo "Contraseña generada (Hex):    $(openssl rand -hex "$len")"
                pausa
                ;;
            2)
                read -p "Usuario a bloquear: " user
                passwd -l "$user" 2>/dev/null && echo "Cuenta '$user' bloqueada." || echo "Usuario no encontrado."
                pausa
                ;;
            3)
                read -p "Usuario a desbloquear: " user
                passwd -u "$user" 2>/dev/null && echo "Cuenta '$user' desbloqueada." || echo "Usuario no encontrado."
                pausa
                ;;
            4)
                read -p "Usuario a consultar: " user
                if id "$user" &>/dev/null; then
                    echo "--- Estado passwd ---"
                    passwd -S "$user"
                    echo "--- Detalles de caducidad (chage) ---"
                    chage -l "$user"
                else
                    echo "Usuario no encontrado."
                fi
                pausa
                ;;
            5)
                read -p "Usuario: " user
                if id "$user" &>/dev/null; then
                    read -p "Días máximos de validez de la contraseña (-1 para desactivar caducidad): " dias
                    chage -M "$dias" "$user" && echo "Política actualizada."
                else
                    echo "Usuario no encontrado."
                fi
                pausa
                ;;
            0) break ;;
            *) echo "Opción no válida."; sleep 1 ;;
        esac
    done
}

# 4. PERMISOS
menu_permisos() {
    while true; do
        clear
        echo "=== 4. GESTIÓN DE PERMISOS ==="
        echo "1. Consultar permisos de archivo/directorio"
        echo "2. Modificar permisos (modo octal, ej. 755)"
        echo "3. Modificar permisos (modo simbólico, ej. u+x,go-w)"
        echo "0. Volver al menú principal"
        read -p "Selecciona una opción: " op

        case $op in
            1)
                read -p "Ruta del archivo o directorio: " ruta
                if [[ -e "$ruta" ]]; then
                    ls -ld "$ruta"
                    stat -c "Permisos octales: %a | Simbólicos: %A" "$ruta"
                else
                    echo "La ruta especificada no existe."
                fi
                pausa
                ;;
            2)
                read -p "Ruta del archivo o directorio: " ruta
                if [[ -e "$ruta" ]]; then
                    read -p "Nuevos permisos octales (ej. 644, 755): " perm
                    chmod "$perm" "$ruta" && echo "Permisos actualizados."
                else
                    echo "La ruta especificada no existe."
                fi
                pausa
                ;;
            3)
                read -p "Ruta del archivo o directorio: " ruta
                if [[ -e "$ruta" ]]; then
                    read -p "Expresión simbólica (ej. +x, u+rw,g-r): " perm
                    chmod "$perm" "$ruta" && echo "Permisos actualizados."
                else
                    echo "La ruta especificada no existe."
                fi
                pausa
                ;;
            0) break ;;
            *) echo "Opción no válida."; sleep 1 ;;
        esac
    done
}

# 5. PROPIETARIOS
menu_propietarios() {
    clear
    echo "=== 5. GESTIÓN DE PROPIETARIOS ==="
    read -p "Ruta del archivo o directorio: " ruta
    if [[ ! -e "$ruta" ]]; then
        echo "La ruta especificada no existe."
        pausa
        return
    fi

    echo "Propietario actual:"
    ls -ld "$ruta"
    echo ""
    read -p "Nuevo usuario propietario (dejar en blanco para no cambiar): " nuevo_user
    read -p "Nuevo grupo propietario (dejar en blanco para no cambiar): " nuevo_grupo
    read -p "¿Aplicar recursivamente si es un directorio? (s/n): " rec

    flags=""
    [[ "$rec" == "s" || "$rec" == "S" ]] && flags="-R"

    if [[ -n "$nuevo_user" && -n "$nuevo_grupo" ]]; then
        chown $flags "$nuevo_user":"$nuevo_grupo" "$ruta" && echo "Usuario y grupo actualizados."
    elif [[ -n "$nuevo_user" ]]; then
        chown $flags "$nuevo_user" "$ruta" && echo "Usuario propietario actualizado."
    elif [[ -n "$nuevo_grupo" ]]; then
        chown $flags :"$nuevo_grupo" "$ruta" && echo "Grupo propietario actualizado."
    else
        echo "No se realizaron cambios."
    fi
    pausa
}

# 7. FIREWALL (UFW)
menu_firewall() {
    while true; do
        clear
        echo "=== 7. GESTIÓN DE FIREWALL (UFW) ==="
        echo "1. Consultar estado y reglas"
        echo "2. Activar UFW"
        echo "3. Desactivar UFW"
        echo "4. Permitir puerto TCP/UDP"
        echo "5. Bloquear (denegar) puerto TCP/UDP"
        echo "0. Volver al menú principal"
        read -p "Selecciona una opción: " op

        case $op in
            1)
                ufw status verbose
                pausa
                ;;
            2)
                ufw --force enable
                pausa
                ;;
            3)
                ufw disable
                pausa
                ;;
            4)
                read -p "Número de puerto (ej. 80, 443, 22): " puerto
                read -p "Protocolo (tcp/udp): " proto
                ufw allow "$puerto/$proto"
                pausa
                ;;
            5)
                read -p "Número de puerto (ej. 23, 8080): " puerto
                read -p "Protocolo (tcp/udp): " proto
                ufw deny "$puerto/$proto"
                pausa
                ;;
            0) break ;;
            *) echo "Opción no válida."; sleep 1 ;;
        esac
    done
}

# 8. TCP/IP
menu_tcpip() {
    while true; do
        clear
        echo "=== 8. RED TCP/IP ==="
        echo "1. Consultar interfaces y direcciones IP"
        echo "2. Consultar tabla de enrutamiento"
        echo "3. Comprobar conectividad (ping)"
        echo "0. Volver al menú principal"
        read -p "Selecciona una opción: " op

        case $op in
            1)
                ip -br -c addr show
                pausa
                ;;
            2)
                ip -c route show
                pausa
                ;;
            3)
                read -p "IP o dominio destino: " destino
                ping -c 4 "$destino"
                pausa
                ;;
            0) break ;;
            *) echo "Opción no válida."; sleep 1 ;;
        esac
    done
}

# 9. DNS
menu_dns() {
    while true; do
        clear
        echo "=== 9. RESOLUCIÓN DNS ==="
        echo "1. Consultar servidores DNS configurados"
        echo "2. Comprobar resolución de nombres (dig / nslookup)"
        echo "0. Volver al menú principal"
        read -p "Selecciona una opción: " op

        case $op in
            1)
                if command -v resolvectl &>/dev/null; then
                    resolvectl status | grep -E "Link|DNS Servers"
                else
                    cat /etc/resolv.conf
                fi
                pausa
                ;;
            2)
                read -p "Nombre de dominio a resolver (ej. ubuntu.com): " dominio
                if command -v dig &>/dev/null; then
                    dig +short "$dominio"
                else
                    nslookup "$dominio"
                fi
                pausa
                ;;
            0) break ;;
            *) echo "Opción no válida."; sleep 1 ;;
        esac
    done
}

# BUCLE DEL MENÚ PRINCIPAL
while true; do
    clear
    echo "========================================="
    echo "      GESTOR DE ADMINISTRACIÓN UBUNTU    "
    echo "========================================="
    echo "1. Usuarios"
    echo "2. Grupos"
    echo "3. Contraseñas y políticas"
    echo "4. Permisos"
    echo "5. Propietarios"
    echo "7. Firewall (UFW)"
    echo "8. Red TCP/IP"
    echo "9. DNS"
    echo "10. Salir"
    echo "========================================="
    read -p "Elige una opción: " opcion

    case $opcion in
        1) menu_usuarios ;;
        2) menu_grupos ;;
        3) menu_contrasenas ;;
        4) menu_permisos ;;
        5) menu_propietarios ;;
        7) menu_firewall ;;
        8) menu_tcpip ;;
        9) menu_dns ;;
        10)
            echo "Saliendo del gestor. ¡Hasta pronto!"
            exit 0
            ;;
        *)
            echo "Opción incorrecta. Inténtalo de nuevo."
            sleep 1
            ;;
    esac
done