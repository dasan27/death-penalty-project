#!/usr/bin/env bash

set -Eeuo pipefail

MC_VERSION_NAME="1.21.10"
MC_VERSION_URL="https://piston-data.mojang.com/v1/objects/95495a7f485eedd84ce928cef5e223b757d2f764/server.jar"

CL_OK='\033[1;32m'
CL_WARN='\033[1;33m'
CL_ERR='\033[1;31m'
CL_RESET='\033[0m'

echo -e  "${CL_ERR}=================================="
echo -e "${CL_ERR}Death Penalty Server Setup Utility"
echo -e "${CL_ERR}==================================${CL_RESET}"

if [[ ! -d "src" || ! -d "resourcepack" ]]; then
    echo -e "${CL_ERR}error${CL_RESET}: Please run this script from the repository root"
    exit 1
fi

if [ -d "build" ]; then
    echo -e "${CL_WARN}warning${CL_RESET}: This action will override the current server build!"
    echo "All data inside the 'build' folder will be lost."

    while true; do
        read -p "Continue with setup? (DESTRUCTIVE) [y/N]: " CONFIRM
        case "$CONFIRM" in
            [yY])
                mv "build" "build.old"
                break
                ;;
            *) 
                echo "Operation canceled by user."
                exit 0
                ;;
        esac
    done
fi

read -p "Enter the server IP: (ex. 127.0.0.1) " IP
if [[ "$IP" == '' ]]; then
    IP="127.0.0.1"
fi
read -p "Enter the server port: (ex. 25565) " PORT
if [[ "$PORT" == '' ]]; then
    PORT="25565"
fi
read -p "Enter the resourcepack port: (ex. 8000) " RPACK_PORT
if [[ "$RPACK_PORT" == '' ]]; then
    RPACK_PORT="8000"
fi

mkdir -p build/public

while true; do
    read -p "Automatically download server JAR? [y/n]: " DOWNLOAD_JAR
    case "$DOWNLOAD_JAR" in
        [yY])
            echo "Downloading Minecraft $MC_VERSION_NAME..."
            wget $MC_VERSION_URL -O "server.jar"
            mv "server.jar" "build/runtime.jar"
            break
            ;;
        [nN])
            read -p "Provide path to the Minecraft server version JAR: " JAR
            cp "$JAR" "build/runtime.jar"
            break
            ;;
        *)
            ;;
    esac
done

# Copiar código y jar
cp -r src/* build/
echo eula=true > build/eula.txt

# Crear ZIP del resource pack
cd resourcepack
zip -rq ../build/public/resourcepack.zip .
cd ..

# Calcular SHA1
RPACK_SHA1=$(sha1sum "build/public/resourcepack.zip" | awk '{print $1}')
echo "Resourcepack SHA1: $RPACK_SHA1" 

# Actualizar server.properties
SRVR_PROPS="build/server.properties"
sed -i "s|^resource-pack=.*|resource-pack=http://$IP:$RPACK_PORT/resourcepack.zip|" "$SRVR_PROPS"
sed -i "s|^resource-pack-sha1=.*|resource-pack-sha1=$RPACK_SHA1|" "$SRVR_PROPS"
sed -i "s|^server-port=.*|server-port=$PORT|" "$SRVR_PROPS"

# Script para iniciar
echo -e '#!/bin/sh\njava -Xms1024M -Xmx2048M -jar runtime.jar nogui "$@"' > build/run.sh
chmod +x build/run.sh

echo "Successful build, cleaning up..."

echo "Ip: $IP Port: $PORT Rpack port: $RPACK_PORT Rpack sha1: $RPACK_SHA1"

rm -rf "build.old"

echo -e "${CL_OK}Done"