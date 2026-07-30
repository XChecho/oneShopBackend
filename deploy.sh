#!/bin/bash

# Script de despliegue para Grand Line Goods Backend en Hetzner
# Uso: ./deploy.sh [comando]
# Comandos: setup, deploy, ssl, logs, restart, status, backup, help

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Variables
DOMAIN="oneshopapi.xchecho.com"
EMAIL="sam94c@gmail.com"  # Cambiar por tu email
COMPOSE_FILE="docker-compose.prod.yml"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Función para generar clave secreta de Django
generate_secret_key() {
    python3 -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())" 2>/dev/null || \
    openssl rand -base64 48
}

# Verifica que docker compose (v2) esté disponible
check_docker() {
    if ! command -v docker &> /dev/null; then
        log_error "Docker no está instalado. Ejecuta './deploy.sh setup' primero"
        exit 1
    fi
    if ! docker compose version &> /dev/null; then
        log_error "Docker Compose (v2) no está disponible. Ejecuta './deploy.sh setup' primero"
        exit 1
    fi
}

# Setup inicial del servidor
setup() {
    log_info "Iniciando setup del servidor..."

    # Actualizar sistema
    log_info "Actualizando sistema..."
    sudo apt update && sudo apt upgrade -y

    # Instalar Docker si no está instalado
    if ! command -v docker &> /dev/null; then
        log_info "Instalando Docker..."
        curl -fsSL https://get.docker.com -o get-docker.sh
        sudo sh get-docker.sh
        sudo usermod -aG docker "$USER"
        rm get-docker.sh
        log_warn "Cierra sesión y vuelve a entrar para que los cambios de grupo surtan efecto"
        log_warn "Luego vuelve a ejecutar: ./deploy.sh setup"
        exit 0
    else
        log_info "Docker ya está instalado ($(docker --version))"
    fi

    # Verificar que docker compose plugin esté disponible (v2)
    if ! docker compose version &> /dev/null; then
        log_info "Instalando Docker Compose plugin..."
        sudo apt install -y docker-compose-plugin
    else
        log_info "Docker Compose ya está instalado ($(docker compose version))"
    fi

    # Crear directorios necesarios
    log_info "Creando directorios..."
    mkdir -p logs certbot/conf certbot/www

    # Crear archivo .env si no existe
    if [ ! -f .env ]; then
        log_info "Creando archivo .env..."
        SECRET_KEY=$(generate_secret_key)
        cat > .env << EOF
DJANGO_SECRET_KEY=${SECRET_KEY}
DJANGO_DEBUG=False
DJANGO_ALLOWED_HOSTS=${DOMAIN},localhost
DJANGO_CORS_ORIGINS=https://oneshopfrontend.vercel.app,http://localhost:3000
DJANGO_DB_PATH=/app/data/db.sqlite3
EOF
        log_info "Archivo .env creado con clave secreta generada"
        log_warn "Edita .env para personalizar la configuración si es necesario"
    else
        log_info "Archivo .env ya existe"
    fi

    log_info "Setup completado!"
    log_info "Próximos pasos:"
    echo "  1. Edita .env con tu configuración (nano .env)"
    echo "  2. Ejecuta: ./deploy.sh deploy"
    echo "  3. Configura tu DNS en Cloudflare"
    echo "  4. Ejecuta: ./deploy.sh ssl"
}

# Desplegar la aplicación
deploy() {
    check_docker

    log_info "Desplegando aplicación..."

    # Verificar que existe .env
    if [ ! -f .env ]; then
        log_error "Archivo .env no encontrado. Ejecuta './deploy.sh setup' primero"
        exit 1
    fi

    # Detener contenedores existentes
    log_info "Deteniendo contenedores existentes..."
    docker compose -f "$COMPOSE_FILE" down --remove-orphans || true

    # Construir y levantar servicios
    log_info "Construyendo y levantando servicios..."
    docker compose -f "$COMPOSE_FILE" up -d --build

    # Esperar a que los servicios estén listos
    log_info "Esperando a que los servicios inicien..."
    sleep 10

    # Ejecutar migraciones
    log_info "Ejecutando migraciones..."
    docker compose -f "$COMPOSE_FILE" exec -T backend python manage.py migrate --noinput

    # Cargar datos iniciales (idempotente: usa get_or_create)
    log_info "Cargando datos iniciales..."
    docker compose -f "$COMPOSE_FILE" exec -T backend python manage.py seed_products

    # Recopilar archivos estáticos
    log_info "Recolectando archivos estáticos..."
    docker compose -f "$COMPOSE_FILE" exec -T backend python manage.py collectstatic --noinput || true

    log_info "Despliegue completado!"
    log_info "La aplicación está corriendo en http://localhost:8000"
    echo ""
    log_warn "Si es la primera vez, no olvides:"
    echo "  - Crear superusuario: docker compose -f $COMPOSE_FILE exec backend python manage.py createsuperuser"
    echo "  - Configurar DNS en Cloudflare: A record oneshopapi -> IP del servidor (DNS only)"
    echo "  - Configurar SSL: ./deploy.sh ssl"
}

# Configurar SSL con Let's Encrypt
ssl() {
    check_docker

    log_info "Configurando SSL para ${DOMAIN}..."

    # Verificar que los servicios están corriendo
    if ! docker compose -f "$COMPOSE_FILE" ps | grep -q "nginx.*running"; then
        log_error "Nginx no está corriendo. Ejecuta './deploy.sh deploy' primero"
        exit 1
    fi

    log_warn "Asegúrate de que ${DOMAIN} apunta a este servidor en Cloudflare (modo DNS only / gris)"
    log_warn "Presiona Enter para continuar o Ctrl+C para cancelar..."
    read -r

    # Detener nginx temporalmente
    log_info "Deteniendo nginx temporalmente..."
    docker compose -f "$COMPOSE_FILE" stop nginx

    # Obtener certificado inicial
    log_info "Obteniendo certificado SSL de Let's Encrypt..."
    if docker run --rm \
        -v "$(pwd)/certbot/conf:/etc/letsencrypt" \
        -v "$(pwd)/certbot/www:/var/www/certbot" \
        certbot/certbot certonly \
        --webroot \
        --webroot-path=/var/www/certbot \
        --email "${EMAIL}" \
        --agree-tos \
        --no-eff-email \
        -d "${DOMAIN}"; then
        log_info "Certificado SSL obtenido exitosamente!"
    else
        log_error "Falló la obtención del certificado SSL. Revisa que el DNS esté propagado."
        log_info "Reiniciando nginx con certificado temporal..."
        docker compose -f "$COMPOSE_FILE" start nginx
        exit 1
    fi

    # Reiniciar nginx (cargará el certificado real de Let's Encrypt)
    log_info "Reiniciando nginx con certificado SSL real..."
    docker compose -f "$COMPOSE_FILE" start nginx

    log_info "SSL configurado exitosamente!"
    log_info "Tu API está disponible en https://${DOMAIN}/api/products/"
    echo ""
    log_warn "No olvides cambiar Cloudflare SSL/TLS a 'Full (strict)'"
}

# Ver logs
logs() {
    check_docker
    local service=${1:-backend}
    log_info "Mostrando logs de ${service}... (Ctrl+C para salir)"
    docker compose -f "$COMPOSE_FILE" logs -f "${service}"
}

# Reiniciar servicios
restart() {
    check_docker
    log_info "Reiniciando todos los servicios..."
    docker compose -f "$COMPOSE_FILE" restart
    log_info "Servicios reiniciados"
}

# Mostrar estado
status() {
    check_docker
    log_info "Estado de los servicios:"
    docker compose -f "$COMPOSE_FILE" ps
}

# Backup de la base de datos
backup() {
    check_docker
    local backup_name="backup-$(date +%Y%m%d-%H%M%S).sqlite3"
    log_info "Creando backup de la base de datos: ${backup_name}"

    # Intentar copiar desde el contenedor
    if docker compose -f "$COMPOSE_FILE" ps | grep -q "backend.*running"; then
        docker compose -f "$COMPOSE_FILE" exec -T backend cp /app/data/db.sqlite3 "/app/data/${backup_name}"
        # Copiar a local
        docker compose -f "$COMPOSE_FILE" cp "backend:/app/data/${backup_name}" "./${backup_name}" 2>/dev/null || \
        docker cp "$(docker compose -f "$COMPOSE_FILE" ps -q backend):/app/data/${backup_name}" "./${backup_name}"
        log_info "Backup creado: ./${backup_name}"
    else
        log_error "El contenedor backend no está corriendo"
        exit 1
    fi
}

# Menú de ayuda
help() {
    echo "Grand Line Goods Backend - Script de Despliegue"
    echo ""
    echo "Uso: ./deploy.sh [comando]"
    echo ""
    echo "Comandos:"
    echo "  setup    - Configuración inicial del servidor (Docker, directorios, .env)"
    echo "  deploy   - Desplegar/actualizar la aplicación"
    echo "  ssl      - Configurar certificado SSL con Let's Encrypt"
    echo "  logs     - Ver logs de los servicios (opcional: backend, nginx, certbot)"
    echo "  restart  - Reiniciar todos los servicios"
    echo "  status   - Mostrar estado de los servicios"
    echo "  backup   - Crear backup de la base de datos SQLite"
    echo "  help     - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  ./deploy.sh setup          # Primera vez: instala Docker + crea .env"
    echo "  ./deploy.sh deploy         # Desplegar/actualizar aplicación"
    echo "  ./deploy.sh ssl            # Configurar SSL después de apuntar DNS"
    echo "  ./deploy.sh logs backend   # Ver logs del backend en tiempo real"
    echo "  ./deploy.sh backup         # Backup de la base de datos"
}

# Procesar comandos
case "${1:-help}" in
    setup)
        setup
        ;;
    deploy)
        deploy
        ;;
    ssl)
        ssl
        ;;
    logs)
        logs "${2:-backend}"
        ;;
    restart)
        restart
        ;;
    status)
        status
        ;;
    backup)
        backup
        ;;
    help|*)
        help
        ;;
esac
