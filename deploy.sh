#!/bin/bash

# Script de despliegue para Grand Line Goods Backend en Hetzner
# Uso: ./deploy.sh [comando]
# Comandos: setup, deploy, ssl, logs, restart

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Variables
DOMAIN="oneshopapi.xchecho.com"
EMAIL="tu-email@ejemplo.com"  # Cambiar por tu email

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
    python3 -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())"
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
        sudo usermod -aG docker $USER
        rm get-docker.sh
        log_warn "Cierra sesión y vuelve a entrar para que los cambios de grupo surtan efecto"
    else
        log_info "Docker ya está instalado"
    fi
    
    # Instalar Docker Compose si no está instalado
    if ! command -v docker-compose &> /dev/null; then
        log_info "Instalando Docker Compose..."
        sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
        sudo chmod +x /usr/local/bin/docker-compose
    else
        log_info "Docker Compose ya está instalado"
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
EOF
        log_info "Archivo .env creado con clave secreta generada"
        log_warn "Edita .env para agregar tu dominio de frontend si es diferente"
    else
        log_info "Archivo .env ya existe"
    fi
    
    log_info "Setup completado!"
    log_info "Próximos pasos:"
    echo "  1. Edita .env con tu configuración"
    echo "  2. Ejecuta: ./deploy.sh deploy"
    echo "  3. Configura tu DNS en Cloudflare"
    echo "  4. Ejecuta: ./deploy.sh ssl"
}

# Desplegar la aplicación
deploy() {
    log_info "Desplegando aplicación..."
    
    # Verificar que existe .env
    if [ ! -f .env ]; then
        log_error "Archivo .env no encontrado. Ejecuta './deploy.sh setup' primero"
        exit 1
    fi
    
    # Detener contenedores existentes
    log_info "Deteniendo contenedores existentes..."
    docker-compose -f docker-compose.prod.yml down || true
    
    # Construir y levantar servicios
    log_info "Construyendo y levantando servicios..."
    docker-compose -f docker-compose.prod.yml up -d --build
    
    # Esperar a que los servicios estén listos
    log_info "Esperando a que los servicios inicien..."
    sleep 10
    
    # Ejecutar migraciones
    log_info "Ejecutando migraciones..."
    docker-compose -f docker-compose.prod.yml exec -T backend python manage.py migrate --noinput
    
    # Cargar datos iniciales
    log_info "Cargando datos iniciales..."
    docker-compose -f docker-compose.prod.yml exec -T backend python manage.py seed_products
    
    # Recopilar archivos estáticos
    log_info "Recolectando archivos estáticos..."
    docker-compose -f docker-compose.prod.yml exec -T backend python manage.py collectstatic --noinput || true
    
    log_info "Despliegue completado!"
    log_info "La aplicación está corriendo en http://localhost:8000"
}

# Configurar SSL con Let's Encrypt
ssl() {
    log_info "Configurando SSL para ${DOMAIN}..."
    
    # Verificar que el dominio está configurado
    log_warn "Asegúrate de que ${DOMAIN} apunta a este servidor en Cloudflare"
    read -p "¿El DNS ya está configurado? (s/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Ss]$ ]]; then
        log_error "Configura el DNS primero en Cloudflare"
        exit 1
    fi
    
    # Detener nginx temporalmente
    log_info "Deteniendo nginx..."
    docker-compose -f docker-compose.prod.yml stop nginx
    
    # Obtener certificado inicial
    log_info "Obteniendo certificado SSL..."
    docker run --rm \
        -v ./certbot/conf:/etc/letsencrypt \
        -v ./certbot/www:/var/www/certbot \
        certbot/certbot certonly \
        --webroot \
        --webroot-path=/var/www/certbot \
        --email ${EMAIL} \
        --agree-tos \
        --no-eff-email \
        -d ${DOMAIN}
    
    # Reiniciar nginx
    log_info "Reiniciando nginx..."
    docker-compose -f docker-compose.prod.yml start nginx
    
    log_info "SSL configurado exitosamente!"
    log_info "Tu API está disponible en https://${DOMAIN}"
}

# Ver logs
logs() {
    local service=${1:-backend}
    log_info "Mostrando logs de ${service}..."
    docker-compose -f docker-compose.prod.yml logs -f ${service}
}

# Reiniciar servicios
restart() {
    log_info "Reiniciando servicios..."
    docker-compose -f docker-compose.prod.yml restart
    log_info "Servicios reiniciados"
}

# Mostrar estado
status() {
    log_info "Estado de los servicios:"
    docker-compose -f docker-compose.prod.yml ps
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
    echo "  help     - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  ./deploy.sh setup          # Primera vez"
    echo "  ./deploy.sh deploy         # Desplegar aplicación"
    echo "  ./deploy.sh ssl            # Configurar SSL"
    echo "  ./deploy.sh logs backend   # Ver logs del backend"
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
    help|*)
        help
        ;;
esac
