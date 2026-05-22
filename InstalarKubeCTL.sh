#!/bin/bash
set -e

echo "======================================"
echo "  INSTALADOR UNIVERSAL DE KUBECTL"
echo "======================================"

# 1. Detectar sistema
ARCH="amd64"
OS="linux"

# 2. Pedir versión
read -p "Ingresa versión de kubectl (ENTER = stable): " VERSION

if [ -z "$VERSION" ]; then
  VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt)
fi

echo "Versión seleccionada: $VERSION"

# 3. Descargar kubectl
echo "Descargando kubectl..."
curl -LO "https://dl.k8s.io/release/${VERSION}/bin/${OS}/${ARCH}/kubectl"

# 4. Descargar checksum
echo "Descargando checksum..."
curl -LO "https://dl.k8s.io/release/${VERSION}/bin/${OS}/${ARCH}/kubectl.sha256"

# 5. Validar checksum
echo "Validando binario..."
echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check

if [ $? -ne 0 ]; then
  echo "ERROR: checksum inválido"
  exit 1
fi

echo "Checksum válido ✔"

# 6. Pedir usuario
read -p "Usuario donde instalar kubectl (ej: root, luis, control): " USER_TARGET

# 7. Instalación ROOT
if [ "$USER_TARGET" == "root" ]; then

    echo "Instalación global como root..."
    sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

    echo "Verificando instalación..."
    /usr/local/bin/kubectl version --client

else
    echo "Instalación local para usuario: $USER_TARGET"

    USER_HOME=$(getent passwd "$USER_TARGET" | cut -d: -f6)

    if [ -z "$USER_HOME" ] || [ ! -d "$USER_HOME" ]; then
        echo "ERROR: usuario no existe"
        exit 1
    fi

    # preparar binario
    chmod +x kubectl

    # crear carpeta local bin
    mkdir -p "$USER_HOME/.local/bin"

    # mover kubectl
    mv kubectl "$USER_HOME/.local/bin/kubectl"

    # asegurar permisos
    chown -R "$USER_TARGET:$USER_TARGET" "$USER_HOME/.local"

    # asegurar PATH en bashrc (sin duplicar)
    SHELL_RC="$USER_HOME/.bashrc"

    if ! grep -q 'export PATH=.*\.local/bin' "$SHELL_RC"; then
        echo 'export PATH=$PATH:$HOME/.local/bin' >> "$SHELL_RC"
        echo "PATH agregado en $SHELL_RC"
    fi

    # 🔥 FIX CRÍTICO: actualizar PATH en esta sesión
    export PATH="$USER_HOME/.local/bin:$PATH"
    hash -r

    echo "Verificando instalación..."
    if command -v kubectl >/dev/null 2>&1; then
        kubectl version --client
    else
        echo "kubectl instalado pero PATH aún no está activo en esta sesión"
        echo "Ejecuta: source ~/.bashrc"
    fi

    echo "Instalación local completada ✔"
fi

echo "======================================"
echo "LISTO ✔"