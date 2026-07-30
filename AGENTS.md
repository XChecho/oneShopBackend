# AGENTS.md — Backend

## Project Overview

Django REST Framework backend para Grand Line Goods — E-commerce temático de One Piece. Proporciona API REST para gestión de productos y carritos de compra.

## Stack

- **Framework:** Django 6.0
- **API:** Django REST Framework 3.17
- **Base de datos:** SQLite (default; migrable a PostgreSQL)
- **CORS:** django-cors-headers 4.9
- **Filtros:** django-filter 26.1
- **Tests:** pytest 9 + pytest-django 4.12 + pytest-cov 7.0

## Key Commands

```bash
# Activar entorno virtual
source venv/bin/activate  # Linux/Mac
venv\Scripts\activate     # Windows

# Servidor de desarrollo
python manage.py runserver

# Migraciones
python manage.py makemigrations
python manage.py migrate

# Datos iniciales
python manage.py seed_products

# Admin
python manage.py createsuperuser

# Tests
pytest                    # Ejecutar todos los tests
pytest --cov              # Con coverage
pytest products/tests/    # Solo tests de products
pytest -k test_create     # Por patrón de nombre
```

## Architecture

```
backend/
├── ecommerce/              # Proyecto Django
│   ├── settings.py         # Configuración (DRF, CORS, apps)
│   ├── urls.py             # URL routing principal
│   ├── wsgi.py             # WSGI application
│   └── asgi.py             # ASGI application
├── products/               # App de catálogo de productos
│   ├── models.py           # Product model
│   ├── serializers.py      # ProductSerializer
│   ├── views.py            # ProductViewSet (ReadOnly + filtros)
│   ├── urls.py             # Router de productos
│   ├── admin.py            # Admin registration
│   ├── management/
│   │   └── commands/
│   │       └── seed_products.py  # Carga 8 productos One Piece
│   └── tests/
│       ├── test_models.py  # Tests de modelos
│       └── test_api.py     # Tests de API
├── carts/                  # App de carritos de compra
│   ├── models.py           # Cart + CartItem models
│   ├── serializers.py      # CartSerializer, CartCreateSerializer
│   ├── views.py            # CartViewSet (CRUD completo)
│   ├── urls.py             # Router de carritos
│   ├── admin.py            # Admin registration
│   └── tests/
│       └── test_api.py     # Tests de API
├── manage.py               # Django management script
├── requirements.txt        # Dependencias Python
├── pytest.ini              # Configuración pytest
└── Dockerfile              # Containerización
```

## API Endpoints

### Products

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/products/` | Lista productos (paginado) |
| GET | `/api/products/{id}/` | Detalle de producto |

**Filtros disponibles:**
- `?category=figures|posters|apparel|fruits|accessories`
- `?search=<texto>` (busca en name, description, tags)
- `?ordering=price|rating|created_at|name`
- `?is_featured=true|false`
- `?is_new=true|false`
- `?is_on_sale=true|false`

### Carts

| Method | Path | Description |
|--------|------|-------------|
| GET | `/api/carts/` | Lista todos los carritos |
| GET | `/api/carts/?session_id=X` | Filtra por session_id |
| GET | `/api/carts/{id}/` | Detalle de carrito |
| POST | `/api/carts/` | Crear carrito |
| PATCH | `/api/carts/{id}/` | Actualizar carrito |
| DELETE | `/api/carts/{id}/` | Eliminar carrito |

**Ejemplo POST `/api/carts/`:**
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

## Code Conventions

### Modelos
- Modelos en `models.py`, lógica de negocio como métodos del modelo
- Campos monetarios usan `DecimalField(max_digits=12, decimal_places=2)`
- Siempre calcular `final_price` via property (maneja descuentos)
- `CartItem.save()` calcula `subtotal` automáticamente
- `Cart.calculate_totals()` calcula subtotal + shipping

### Serializers
- Validación en serializers, creación en `create()` method
- `CartCreateSerializer` valida items y crea Cart + CartItems
- Usar `ModelSerializer` cuando sea posible

### Views
- ViewSets para APIs RESTful
- `ReadOnlyModelViewSet` para productos (solo lectura)
- `ModelViewSet` para carritos (CRUD completo)

### Tests
- Tests organizados en `<app>/tests/` directorio (no `tests.py`)
- Usar `@pytest.mark.django_db` para acceso a DB
- Fixtures en `conftest.py` si es necesario
- Tests de API usan `APIClient` de DRF

### Matemáticas con Decimales
- **IMPORTANTE:** Siempre usar `Decimal` para operaciones monetarias
- Nunca usar `float` (causa `TypeError` con Decimal)
- Ejemplo correcto:
  ```python
  from decimal import Decimal
  discount = Decimal(str(self.discount_percent)) / Decimal('100')
  return self.price * (Decimal('1') - discount)
  ```

## Environment

```bash
DJANGO_SECRET_KEY=your-secret-key-here
DJANGO_DEBUG=True
```

Ver `.env.example` para referencia completa.

## CORS Configuration

- Allowed origins: `http://localhost:3000`, `http://127.0.0.1:3000`
- Configurado en `ecommerce/settings.py`
- Middleware: `corsheaders.middleware.CorsMiddleware`

## Database

- **Default:** SQLite en `db.sqlite3`
- **Migraciones:** en `<app>/migrations/`
- **Reset completo:**
  ```bash
  rm db.sqlite3
  python manage.py migrate
  python manage.py seed_products
  ```

## Testing

```bash
pytest                                    # Todos los tests
pytest products/tests/                    # Solo products
pytest carts/tests/                       # Solo carts
pytest -k test_create_cart                # Por nombre
pytest --cov=products --cov=carts         # Con coverage
pytest -v                                 # Verbose
```

## Deployment

### Docker
```bash
docker compose up --build
```

### Producción
```bash
# Usar gunicorn en lugar de runserver
gunicorn ecommerce.wsgi:application --bind 0.0.0.0:8000
```

## Important Files

- `ecommerce/settings.py` — Configuración DRF, CORS, INSTALLED_APPS
- `products/models.py` — `Product.final_price` property (matemática Decimal)
- `carts/models.py` — `Cart.calculate_totals()` method
- `pytest.ini` — `DJANGO_SETTINGS_MODULE = ecommerce.settings`
- `products/management/commands/seed_products.py` — Datos iniciales

## Seed Data

El comando `seed_products` carga 8 productos temáticos de One Piece:
1. Figura Monkey D. Luffy - Gear 5
2. Réplica Fruta del Diablo Gomu Gomu no Mi
3. Figura Roronoa Zoro - Tres Espadas
4. Chaqueta Kimono Haori Zoro
5. Set de Afiches "WANTED"
6. Sombrero de Paja Réplica
7. Figura Nico Robin
8. Camiseta "Grand Line Pirates"

## Admin Panel

Acceder a `/admin/` con credenciales de superusuario.

Apps registradas:
- Products: gestión de catálogo
- Carts: gestión de carritos con items inline
