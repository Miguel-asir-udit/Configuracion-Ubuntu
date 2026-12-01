#!/bin/bash

# Verificar ejecución como root
if [[ $EUID -ne 0 ]]; then
   echo "Este script debe ejecutarse como root (usa: sudo ./gestor_ipv4.sh)" 
   exit 1
fi

pausa() {
    echo ""
    read -p "Presiona [Enter] para continuar..."
}

# Detectar la interfaz de red principal (excluyendo loopback)
INTERFAZ=$(ip -o link show | awk -F': ' '{print $2}' | grep -v 'lo' | head -n 1)

# Obtener el nombre de la conexión asociada en NetworkManager
obtener_conexion() {
    CONEXION=$(nmcli -t -f NAME,DEVICE connection show --active | grep ":$INTERFAZ" | cut -d: -f1)
    if [[ -z "$CONEXION" ]]; then
        CONEXION=$(nmcli -t -f NAME,DEVICE connection show | grep ":$INTERFAZ" | head -n 1 | cut -d: -f1)
    fi
    [[ -z "$CONEXION" ]] && CONEXION="netplan-$INTERFAZ"
}

while true; do
    clear
    obtener_conexion
    echo "==================================================="
    echo "   GESTOR DE MÚLTIPLES IPV4 PERSISTENTES (GRUPO 6) "
    echo "==================================================="
    echo "Interfaz detectada : $INTERFAZ"
    echo "Perfil NetworkMgr  : $CONEXION"
    echo "==================================================="
    echo "1. Consultar direcciones IPv4 actuales"
    echo "2. Añadir una dirección IPv4 persistente"
    echo "3. Eliminar una dirección IPv4"
    echo "4. Verificar configuración guardada en NetworkManager"
    echo "5. Reiniciar interfaz de red para aplicar cambios"
    echo "0. Salir"
    echo "==================================================="
    read -p "Elige una opción: " opcion

    case $opcion in
        1)
            echo "--- Direcciones IP activas en $INTERFAZ ---"
            ip -br -c addr show "$INTERFAZ"
            pausa
            ;;
        2)
            read -p "Introduce la nueva IPv4 con máscara CIDR (ej. 192.168.1.60/24): " nueva_ip
            if [[ -n "$nueva_ip" ]]; then
                # Asegurar que el método sea manual para que no se sobrescriba por DHCP
                nmcli connection modify "$CONEXION" ipv4.method manual
                nmcli connection modify "$CONEXION" +ipv4.addresses "$nueva_ip" && \
                nmcli connection up "$CONEXION" && \
                echo "¡Éxito! Dirección $nueva_ip añadida y persistida."
            else
                echo "No se introdujo ninguna dirección IP."
            fi
            pausa
            ;;
        3)
            echo "Direcciones configuradas actualmente en el perfil:"
            nmcli -g ipv4.addresses connection show "$CONEXION"
            echo ""
            read -p "Introduce la IP exacta con máscara a eliminar (ej. 192.168.1.60/24): " del_ip
            if [[ -n "$del_ip" ]]; then
                nmcli connection modify "$CONEXION" -ipv4.addresses "$del_ip" && \
                nmcli connection up "$CONEXION" && \
                echo "Dirección $del_ip eliminada correctamente."
            else
                echo "Operación cancelada."
            fi
            pausa
            ;;
        4)
            echo "--- Configuración persistente en NetworkManager ---"
            nmcli connection show "$CONEXION" | grep -E "ipv4.method|ipv4.addresses|ipv4.gateway|ipv4.dns"
            pausa
            ;;
        5)
            echo "Reiniciando conexión '$CONEXION'..."
            nmcli connection up "$CONEXION" && echo "Conexión reiniciada."
            pausa
            ;;
        0)
            echo "Saliendo del gestor IPv4."
            exit 0
            ;;
        *)
            echo "Opción no válida."
            sleep 1
            ;;
    esac
done