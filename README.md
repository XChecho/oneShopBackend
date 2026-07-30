# Grand Line Goods - Backend

Backend Django REST Framework para el e-commerce Grand Line Goods (temática One Piece).

## 🚀 Características

- API RESTful con Django REST Framework
- Gestión de productos con filtros y búsqueda
- Gestión de carritos de compra
- Persistencia con SQLite (configurable a PostgreSQL)
- CORS configurado para frontend en Vercel
- Dockerizado para despliegue en producción
- SSL/TLS con Let's Encrypt
- Tests con pytest

## 📋 Requisitos

- Python 3.12+
- Docker y Docker Compose (para producción)

## 🛠️ Desarrollo Local

### 1. Clonar el repositorio

```bash
git clone https://github.com/XChecho/oneShopBackend.git
cd oneShopBackend
```

### 2. Crear entorno virtual

```bash
python3 -m venv venv
source venv/bin/activate  # Linux/Mac
venv\Scripts\activate     # Windows
```

### 3. Instalar dependencias

```bash
pip install -r requirements.txt
```

### 4. Ejecutar migraciones

```bash
python manage.py migrate
```

### 5. Cargar datos iniciales

```bash
python manage.py seed_products
```

### 6. Ejecutar servidor de desarrollo

```bash
python manage.py runserver
```

La API estará disponible en `http://localhost:8000/api/`

## 🧪 Tests

```bash
# Ejecutar todos los tests
pytest

# Con coverage
pytest --cov

# Tests específicos
pytest products/tests/
pytest carts/tests/
```

## 🐳 Docker (Desarrollo)

```bash
docker build -t grandline-backend .
docker run -p 8000:8000 grandline-backend
```

## 🚀 Producción (Hetzner + Cloudflare)

Para despliegue en producción con SSL y dominio personalizado, consulta la [Guía de Despliegue](DEPLOY.md).

### Resumen rápido:

```bash
# En el servidor Hetzner
git clone https://github.com/XChecho/oneShopBackend.git
cd oneShopBackend
./deploy.sh setup
./deploy.sh deploy
./deploy.sh ssl
```

## 📡 API Endpoints

### Productos

| Método | Endpoint | Descripción |
|--------|----------|-------------|
| GET | `/api/products/` | Lista productos (paginado) |
| GET | `/api/products/{id}/` | Detalle de producto |

**Filtros:**
- `?category=figures|posters|apparel|fruits|accessories`
- `?search=<texto>`
- `?ordering=price|rating|created_at|name`
- `?is_featured=true|false`
- `?is_new=true|false`
- `?is_on_sale=true|false`

### Carritos

| Método | Endpoint | Descripción |
|--------|----------|-------------|
| GET | `/api/carts/` | Lista carritos |
| GET | `/api/carts/?session_id=X` | Filtrar por sesión |
| GET | `/api/carts/{id}/` | Detalle de carrito |
| POST | `/api/carts/` | Crear carrito |
| PATCH | `/api/carts/{id}/` | Actualizar carrito |
| DELETE | `/api/carts/{id}/` | Eliminar carrito |

**Ejemplo POST:**
```json
{
  "session_id": "user-session-123",
  "items": [
    {
      "product_id": 1,
      "quantity": 2,
      "selected_size": "M"
    }
  ]
}
```

## 🔧 Configuración

### Variables de Entorno

Crea un archivo `.env`:

```env
DJANGO_SECRET_KEY=tu-clave-secreta
DJANGO_DEBUG=False
DJANGO_ALLOWED_HOSTS=oneshopapi.xchecho.com,localhost
DJANGO_CORS_ORIGINS=https://oneshopfrontend.vercel.app,http://localhost:3000
```

### CORS

Configurado para permitir:
- `https://oneshopfrontend.vercel.app` (producción)
- `http://localhost:3000` (desarrollo)

## 📁 Estructura del Proyecto

```
backend/
├── ecommerce/          # Configuración Django
├── products/           # App de productos
├── carts/              # App de carritos
├── manage.py
├── requirements.txt
├── Dockerfile
├── docker-compose.prod.yml
├── nginx.conf
├── deploy.sh
└── DEPLOY.md
```

## 📝 Licencia

MIT

## 👤 Autor

Sergio Morales

---

**API en producción**: https://oneshopapi.xchecho.com/api/
