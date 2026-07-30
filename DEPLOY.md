# Guía de Despliegue en Hetzner con Cloudflare

Esta guía te ayudará a desplegar el backend de Grand Line Goods en tu servidor Hetzner y configurarlo con Cloudflare para el dominio `oneshopapi.xchecho.com`.

## 📋 Requisitos Previos

- Servidor Hetzner con Ubuntu 22.04 o superior
- Dominio `xchecho.com` configurado en Cloudflare
- Acceso SSH al servidor
- Permisos de root o sudo

## 🚀 Paso 1: Preparar el Servidor Hetzner

### 1.1 Conectarse al servidor

```bash
ssh root@tu-servidor-hetzner-ip
```

### 1.2 Actualizar el sistema

```bash
apt update && apt upgrade -y
```

### 1.3 Clonar el repositorio

```bash
cd /opt
git clone https://github.com/XChecho/oneShopBackend.git
cd oneShopBackend
```

## 🔧 Paso 2: Configuración Inicial

### 2.1 Ejecutar el script de setup

```bash
chmod +x deploy.sh
./deploy.sh setup
```

Este script:
- Instala Docker y Docker Compose
- Crea los directorios necesarios
- Genera un archivo `.env` con una clave secreta aleatoria

### 2.2 Configurar variables de entorno

Edita el archivo `.env`:

```bash
nano .env
```

Configura las siguientes variables:

```env
# Clave secreta generada automáticamente
DJANGO_SECRET_KEY=ya-fue-generada

# Modo producción
DJANGO_DEBUG=False

# Dominios permitidos
DJANGO_ALLOWED_HOSTS=oneshopapi.xchecho.com,localhost

# Orígenes CORS (tu frontend en Vercel)
DJANGO_CORS_ORIGINS=https://oneshopfrontend.vercel.app,http://localhost:3000
```

## 🌐 Paso 3: Configurar Cloudflare DNS

### 3.1 Acceder a Cloudflare

1. Ve a [Cloudflare Dashboard](https://dash.cloudflare.com)
2. Selecciona tu dominio `xchecho.com`

### 3.2 Agregar registro DNS

1. Ve a **DNS** → **Records**
2. Click en **Add record**
3. Configura:
   - **Type**: `A`
   - **Name**: `oneshopapi`
   - **IPv4 address**: `[IP de tu servidor Hetzner]`
   - **Proxy status**: `DNS only` (gris, no naranja) ⚠️ IMPORTANTE
   - **TTL**: `Auto`

4. Click en **Save**

### 3.3 Configuración de SSL/TLS en Cloudflare

1. Ve a **SSL/TLS** → **Overview**
2. Configura:
   - **Encryption mode**: `Full` (no `Full (strict)` aún)
   - Esto permitirá que Cloudflare se conecte a tu servidor

### 3.4 Configurar Firewall de Cloudflare (Opcional pero recomendado)

1. Ve a **Security** → **WAF**
2. Crea una regla para permitir solo tu API:
   - **Field**: `URI Path`
   - **Operator**: `starts with`
   - **Value**: `/api/`

## 🐳 Paso 4: Desplegar la Aplicación

### 4.1 Ejecutar el despliegue

```bash
./deploy.sh deploy
```

Este comando:
- Construye las imágenes Docker
- Inicia los contenedores
- Ejecuta las migraciones
- Carga los datos iniciales

### 4.2 Verificar que está corriendo

```bash
# Ver estado de los contenedores
./deploy.sh status

# Ver logs del backend
./deploy.sh logs backend

# Probar la API localmente
curl http://localhost:8000/api/products/
```

## 🔒 Paso 5: Configurar SSL con Let's Encrypt

### 5.1 Verificar que el DNS está propagado

```bash
# Espera unos minutos y verifica
dig oneshopapi.xchecho.com +short
```

Debe mostrar la IP de tu servidor Hetzner.

### 5.2 Obtener certificado SSL

```bash
./deploy.sh ssl
```

Este comando:
- Detiene nginx temporalmente
- Obtiene el certificado de Let's Encrypt
- Reinicia nginx con SSL habilitado

### 5.3 Actualizar Cloudflare a Full (Strict)

1. En Cloudflare, ve a **SSL/TLS** → **Overview**
2. Cambia **Encryption mode** a `Full (strict)`

### 5.4 Verificar HTTPS

```bash
curl https://oneshopapi.xchecho.com/api/products/
```

## 🎨 Paso 6: Configurar el Frontend en Vercel

### 6.1 Agregar variable de entorno en Vercel

1. Ve a tu proyecto en [Vercel Dashboard](https://vercel.com/dashboard)
2. Ve a **Settings** → **Environment Variables**
3. Agrega:
   - **Name**: `NEXT_PUBLIC_API_URL`
   - **Value**: `https://oneshopapi.xchecho.com/api`
   - **Environment**: Selecciona todos (Production, Preview, Development)

### 6.2 Redeploy el frontend

```bash
# En tu repositorio frontend
git commit --allow-empty -m "Trigger redeploy"
git push
```

## 🔄 Paso 7: Actualizaciones Futuras

Cuando hagas cambios en el código:

```bash
# En el servidor Hetzner
cd /opt/oneShopBackend
git pull
./deploy.sh deploy
```

## 📊 Paso 8: Monitoreo y Logs

### Ver logs en tiempo real

```bash
# Backend
./deploy.sh logs backend

# Nginx
./deploy.sh logs nginx

# Todos los servicios
docker-compose -f docker-compose.prod.yml logs -f
```

### Verificar estado de salud

```bash
# Health check de la API
curl https://oneshopapi.xchecho.com/api/products/

# Estado de los contenedores
./deploy.sh status
```

## 🛠️ Comandos Útiles

```bash
# Reiniciar servicios
./deploy.sh restart

# Detener todo
docker-compose -f docker-compose.prod.yml down

# Iniciar todo
docker-compose -f docker-compose.prod.yml up -d

# Ejecutar comandos en el contenedor
docker-compose -f docker-compose.prod.yml exec backend python manage.py shell
docker-compose -f docker-compose.prod.yml exec backend python manage.py createsuperuser

# Backup de la base de datos
docker-compose -f docker-compose.prod.yml exec backend cp /app/data/db.sqlite3 /app/data/backup-$(date +%Y%m%d).sqlite3

# Restaurar backup
docker-compose -f docker-compose.prod.yml down
cp backup-20240129.sqlite3 db.sqlite3
./deploy.sh deploy
```

## 🔥 Firewall del Servidor (UFW)

Configurar el firewall para permitir solo los puertos necesarios:

```bash
# Instalar UFW si no está instalado
apt install ufw -y

# Configurar reglas
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw enable

# Verificar estado
ufw status
```

## 📝 Checklist Final

- [ ] Servidor Hetzner actualizado
- [ ] Docker y Docker Compose instalados
- [ ] Repositorio clonado
- [ ] Archivo `.env` configurado
- [ ] DNS en Cloudflare configurado (A record)
- [ ] Aplicación desplegada con `./deploy.sh deploy`
- [ ] SSL configurado con `./deploy.sh ssl`
- [ ] Cloudflare en modo `Full (strict)`
- [ ] Frontend en Vercel con variable `NEXT_PUBLIC_API_URL`
- [ ] API accesible desde `https://oneshopapi.xchecho.com/api/products/`
- [ ] Firewall configurado (UFW)

## 🐛 Solución de Problemas

### Problema: "502 Bad Gateway"

```bash
# Verificar que el backend está corriendo
./deploy.sh status

# Ver logs del backend
./deploy.sh logs backend

# Reiniciar servicios
./deploy.sh restart
```

### Problema: "SSL Certificate Error"

```bash
# Verificar certificado
docker-compose -f docker-compose.prod.yml exec certbot certbot certificates

# Renovar certificado manualmente
docker-compose -f docker-compose.prod.yml exec certbot certbot renew --force-renewal
```

### Problema: "CORS Error" en el frontend

Verifica que `DJANGO_CORS_ORIGINS` en `.env` incluye tu dominio de Vercel:

```env
DJANGO_CORS_ORIGINS=https://oneshopfrontend.vercel.app
```

### Problema: DNS no resuelve

```bash
# Verificar propagación DNS
dig oneshopapi.xchecho.com @8.8.8.8

# Limpiar caché DNS local
sudo dscacheutil -flushcache
sudo killall -HUP mDNSResponder
```

## 📚 Recursos Adicionales

- [Docker Documentation](https://docs.docker.com/)
- [Django Deployment Checklist](https://docs.djangoproject.com/en/stable/howto/deployment/checklist/)
- [Cloudflare SSL/TLS Documentation](https://developers.cloudflare.com/ssl/)
- [Let's Encrypt Documentation](https://letsencrypt.org/docs/)

## 🆘 Soporte

Si tienes problemas:

1. Revisa los logs: `./deploy.sh logs`
2. Verifica la configuración: `cat .env`
3. Comprueba el estado: `./deploy.sh status`
4. Revisa la documentación de Cloudflare

---

**Última actualización**: 2024-01-29  
**Versión**: 1.0
