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
EMAIL="sam94c@gmail.com"
COMPOSE_FILE="docker-compose.prod.yml"
NGINX_CONF="/etc/nginx/sites-available/oneshopapi"
SSL_DIR="/etc/letsencrypt/live/${DOMAIN}"

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

generate_secret_key() {
    python3 -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())" 2>/dev/null || \
    openssl rand -base64 48
}

check_docker() {
    if ! command -v docker &> /dev/null; then
        log_error "Docker no esta instalado. Ejecuta './deploy.sh setup' primero"
        exit 1
    fi
    if ! docker compose version &> /dev/null; then
        log_error "Docker Compose (v2) no esta disponible. Ejecuta './deploy.sh setup' primero"
        exit 1
    fi
}

# Setup inicial del servidor
setup() {
    log_info "Iniciando setup del servidor..."

    # Actualizar sistema
    log_info "Actualizando sistema..."
    sudo apt update && sudo apt upgrade -y

    # Instalar Docker si no esta instalado
    if ! command -v docker &> /dev/null; then
        log_info "Instalando Docker..."
        curl -fsSL https://get.docker.com -o get-docker.sh
        sudo sh get-docker.sh
        sudo usermod -aG docker "$USER"
        rm get-docker.sh
        log_warn "Cierra sesion y vuelve a entrar para que los cambios de grupo surtan efecto"
        log_warn "Luego vuelve a ejecutar: ./deploy.sh setup"
        exit 0
    else
        log_info "Docker ya esta instalado ($(docker --version))"
    fi

    # Verificar docker compose plugin
    if ! docker compose version &> /dev/null; then
        log_info "Instalando Docker Compose plugin..."
        sudo apt install -y docker-compose-plugin
    else
        log_info "Docker Compose ya esta instalado ($(docker compose version))"
    fi

    # Instalar nginx si no esta
    if ! command -v nginx &> /dev/null; then
        log_info "Instalando Nginx..."
        sudo apt install -y nginx
    else
        log_info "Nginx ya esta instalado ($(nginx -v 2>&1))"
    fi

    # Instalar certbot si no esta
    if ! command -v certbot &> /dev/null; then
        log_info "Instalando Certbot..."
        sudo apt install -y certbot
    else
        log_info "Certbot ya esta instalado"
    fi

    # Crear directorios necesarios
    log_info "Creando directorios..."
    mkdir -p logs

    # Crear archivo .env si no existe
    if [ ! -f .env ]; then
        log_info "Creando archivo .env..."
        DJANGO_SECRET_KEY=$(generate_secret_key)
        cat > .env << EOF
DJANGO_SECRET_KEY=${DJANGO_SECRET_KEY}
DJANGO_DEBUG=False
DJANGO_ALLOWED_HOSTS=${DOMAIN},localhost
DJANGO_CORS_ORIGINS=https://oneshop.xchecho.com,https://oneshopfrontend.vercel.app,http://localhost:3000
DJANGO_DB_PATH=/app/data/db.sqlite3
EOF
        log_info "Archivo .env creado con clave secreta generada"
    else
        log_info "Archivo .env ya existe"
    fi

    log_info "Setup completado!"
    log_info "Proximos pasos:"
    echo "  1. Edita .env si es necesario (nano .env)"
    echo "  2. Ejecuta: ./deploy.sh deploy"
    echo "  3. Configura DNS en Cloudflare (A record oneshopapi -> IP del servidor)"
    echo "  4. Ejecuta: ./deploy.sh ssl"
}

# Desplegar la aplicacion
deploy() {
    check_docker

    log_info "Desplegando aplicacion..."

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

    # Esperar a que el backend este listo
    log_info "Esperando a que el backend inicie..."
    sleep 10

    # Ejecutar migraciones
    log_info "Ejecutando migraciones..."
    docker compose -f "$COMPOSE_FILE" exec -T backend python manage.py migrate --noinput

    # Cargar datos iniciales (idempotente: usa get_or_create)
    log_info "Cargando datos iniciales..."
    docker compose -f "$COMPOSE_FILE" exec -T backend python manage.py seed_products

    # Recopilar archivos estaticos
    log_info "Recolectando archivos estaticos..."
    docker compose -f "$COMPOSE_FILE" exec -T backend python manage.py collectstatic --noinput || true

    log_info "Despliegue completado!"
    log_info "Backend corriendo en http://localhost:8000"
    echo ""
    log_warn "Pendientes:"
    echo "  - Crear superusuario: docker compose -f $COMPOSE_FILE exec backend python manage.py createsuperuser"
    echo "  - Configurar DNS + SSL: ./deploy.sh ssl"
}

# Configurar Nginx + SSL con Let's Encrypt
ssl() {
    check_docker

    log_info "Configurando Nginx y SSL para ${DOMAIN}..."

    # Verificar que el backend esta corriendo
    if ! curl -sf http://localhost:8000/api/products/ > /dev/null 2>&1; then
        log_error "El backend no responde en http://localhost:8000. Ejecuta './deploy.sh deploy' primero"
        exit 1
    fi

    log_warn "IMPORTANTE: Asegurate de que el DNS ${DOMAIN} apunta a este servidor en Cloudflare (DNS only / nube gris)"
    log_warn "Presiona Enter para continuar o Ctrl+C para cancelar..."
    read -r

    # Crear config Nginx HTTP temporal (sin SSL, necesario para el challenge)
    log_info "Creando configuracion Nginx HTTP temporal..."
    sudo tee "$NGINX_CONF" > /dev/null << NGINXEOF
# HTTP — temporal para validacion de Let's Encrypt
server {
    listen 80;
    server_name ${DOMAIN};

    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    location / {
        return 301 https://\$server_name\$request_uri;
    }
}
NGINXEOF

    sudo ln -sf "$NGINX_CONF" /etc/nginx/sites-enabled/oneshopapi
    sudo mkdir -p /var/www/certbot
    sudo nginx -t && sudo systemctl reload nginx

    # Obtener certificado SSL
    log_info "Obteniendo certificado SSL de Let's Encrypt..."
    sudo certbot certonly --webroot \
        --webroot-path=/var/www/certbot \
        --email "${EMAIL}" \
        --agree-tos \
        --no-eff-email \
        -d "${DOMAIN}"

    if [ $? -ne 0 ]; then
        log_error "Falló la obtencion del certificado. Revisa que el DNS este propagado."
        log_info "Puedes verificar con: dig ${DOMAIN} +short"
        exit 1
    fi

    # Actualizar config Nginx con HTTPS
    log_info "Actualizando Nginx con SSL..."
    sudo tee "$NGINX_CONF" > /dev/null << NGINXEOF
# HTTP — redirige a HTTPS
server {
    listen 80;
    server_name ${DOMAIN};

    location /.well-known/acme-challenge/ {
        root /var/www/certbot;
    }

    location / {
        return 301 https://\$server_name\$request_uri;
    }
}

# HTTPS
server {
    listen 443 ssl http2;
    server_name ${DOMAIN};

    ssl_certificate ${SSL_DIR}/fullchain.pem;
    ssl_certificate_key ${SSL_DIR}/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 1d;

    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

    access_log /var/log/nginx/oneshopapi-access.log;
    error_log /var/log/nginx/oneshopapi-error.log;

    location / {
        proxy_pass http://localhost:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 120s;
    }

    location /static/ {
        proxy_pass http://localhost:8000;
        expires 1y;
        add_header Cache-Control "public, immutable";
    }

    location /media/ {
        proxy_pass http://localhost:8000;
        expires 30d;
        add_header Cache-Control "public";
    }
}
NGINXEOF

    sudo nginx -t && sudo systemctl reload nginx

    # Configurar renovacion automatica con cron
    log_info "Configurando renovacion automatica de SSL..."
    (sudo crontab -l 2>/dev/null; echo "0 3 * * * certbot renew --quiet --webroot --webroot-path=/var/www/certbot --post-hook='systemctl reload nginx'") | sudo crontab -

    log_info "SSL configurado exitosamente!"
    log_info "API disponible en https://${DOMAIN}/api/products/"
    echo ""
    log_warn "No olvides:"
    echo "  - Cambiar Cloudflare SSL/TLS a 'Full (strict)'"
    echo "  - Si usas Cloudflare proxy (nube naranja), cambialo ahora que el SSL esta listo"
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
    log_info "Reiniciando servicios..."
    docker compose -f "$COMPOSE_FILE" restart
    log_info "Servicios reiniciados"
}

# Mostrar estado
status() {
    check_docker
    log_info "Estado de los servicios:"
    docker compose -f "$COMPOSE_FILE" ps
    echo ""
    log_info "Nginx del sistema:"
    sudo systemctl status nginx --no-pager -l | head -5
}

# Backup de la base de datos
backup() {
    check_docker
    local backup_name="backup-$(date +%Y%m%d-%H%M%S).sqlite3"
    log_info "Creando backup de la base de datos: ${backup_name}"

    if docker compose -f "$COMPOSE_FILE" ps | grep -q "backend.*running"; then
        docker compose -f "$COMPOSE_FILE" exec -T backend cp /app/data/db.sqlite3 "/app/data/${backup_name}"
        docker compose -f "$COMPOSE_FILE" cp "backend:/app/data/${backup_name}" "./${backup_name}" 2>/dev/null || \
        docker cp "$(docker compose -f "$COMPOSE_FILE" ps -q backend):/app/data/${backup_name}" "./${backup_name}"
        log_info "Backup creado: ./${backup_name}"
    else
        log_error "El contenedor backend no esta corriendo"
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
    echo "  setup    - Configuracion inicial del servidor (Docker, Nginx, Certbot, .env)"
    echo "  deploy   - Desplegar/actualizar la aplicacion"
    echo "  ssl      - Configurar Nginx + SSL con Let's Encrypt"
    echo "  logs     - Ver logs del backend"
    echo "  restart  - Reiniciar servicios Docker"
    echo "  status   - Mostrar estado de los servicios"
    echo "  backup   - Crear backup de la base de datos SQLite"
    echo "  help     - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  ./deploy.sh setup          # Primera vez: instala dependencias + crea .env"
    echo "  ./deploy.sh deploy         # Desplegar/actualizar backend"
    echo "  ./deploy.sh ssl            # Configurar Nginx + SSL con Let's Encrypt"
    echo "  ./deploy.sh logs           # Ver logs del backend"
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
