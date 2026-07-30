from django.core.management.base import BaseCommand
from products.models import Product
from django.utils.text import slugify


class Command(BaseCommand):
    help = 'Carga productos iniciales de One Piece en la base de datos'

    def handle(self, *args, **kwargs):
        products_data = [
            {
                'name': 'Figura Monkey D. Luffy - Gear 5 "Sun God Nika" (1/6 Limited)',
                'slug': 'figura-luffy-gear-5-sun-god-nika',
                'description': 'Impresionante estatua a escala 1/6 que representa a Luffy en su forma despierta del Dios del Sol Nika con efectos de tambores de la liberación translúcidos, pintura metálica premium y base con relieves de Onigashima.',
                'price': 350000,
                'stock': 8,
                'category': 'figures',
                'rating': 4.9,
                'reviews_count': 142,
                'image_url': 'https://images.unsplash.com/photo-1607604276583-eef5d076aa5f?q=80&w=800&auto=format&fit=crop',
                'is_featured': True,
                'is_new': True,
                'is_on_sale': True,
                'discount_percent': 15,
                'tags': ['Luffy', 'Gear 5', 'Figura', 'Wano', 'Edición Limitada'],
                'specs': [
                    {'label': 'Escala', 'value': '1/6 (38 cm de altura)'},
                    {'label': 'Material', 'value': 'PVC + ABS de alta densidad'},
                    {'label': 'Fabricante', 'value': 'Grand Line Masterworks'},
                    {'label': 'Edición', 'value': 'Limitada a 1,000 unidades con certificado de autenticidad'}
                ]
            },
            {
                'name': 'Réplica Fruta del Diablo Gomu Gomu no Mi',
                'slug': 'replica-fruta-gomu-gomu-no-mi',
                'description': 'Coleccionable definitivo a tamaño real 1:1 de la mítica fruta del Diablo. Acabado en resina esculpida a mano con textura de espirales auténtica y luz LED interna en el pedestal de exhibición.',
                'price': 280000,
                'stock': 5,
                'category': 'fruits',
                'rating': 5.0,
                'reviews_count': 98,
                'image_url': 'https://images.unsplash.com/photo-1579783900882-c0d3dad7b119?q=80&w=800&auto=format&fit=crop',
                'is_featured': True,
                'tags': ['Akuma no Mi', 'Luffy', 'Réplica 1:1', 'Fruta del Diablo'],
                'specs': [
                    {'label': 'Tamaño', 'value': 'Proporción 1:1 (20 cm de diámetro)'},
                    {'label': 'Efectos Especiales', 'value': 'Luz LED graduable con control remoto'},
                    {'label': 'Peso', 'value': '1.2 kg'},
                    {'label': 'Incluye', 'value': 'Pedestal de exhibición de madera noble'}
                ]
            },
            {
                'name': 'Figura Roronoa Zoro - Estilo de Tres Espadas (Enma Awake)',
                'slug': 'figura-zoro-tres-espadas-enma',
                'description': 'Roronoa Zoro desatando el Haki del Rey con la espada legendaria Enma envuelta en aura violeta translúcida. Detalle anatómico supremo y esculpido de capas dinámicas en movimiento.',
                'price': 290000,
                'stock': 12,
                'category': 'figures',
                'rating': 4.8,
                'reviews_count': 115,
                'image_url': 'https://images.unsplash.com/photo-1578632767115-351597cf2477?q=80&w=800&auto=format&fit=crop',
                'is_featured': True,
                'tags': ['Zoro', 'Espadachín', 'Santoryu', 'Wano'],
                'specs': [
                    {'label': 'Altura', 'value': '32 cm'},
                    {'label': 'Material', 'value': 'Resina Polystone + PVC'},
                    {'label': 'Espadas incluídas', 'value': 'Enma, Wado Ichimonji, Sandai Kitetsu'}
                ]
            },
            {
                'name': 'Chaqueta Kimono Haori Roronoa Zoro "Rey del Infierno"',
                'slug': 'kimono-haori-zoro',
                'description': 'Haori de estilo tradicional japonés confeccionado en mezcla de lino y algodón de primera calidad. Bordado posterior dorado con la insignia pirata de Zoro y las 3 espadas cruzadas.',
                'price': 85000,
                'stock': 25,
                'category': 'apparel',
                'rating': 4.7,
                'reviews_count': 76,
                'image_url': 'https://images.unsplash.com/photo-1503342217505-b0a15ec3261c?q=80&w=800&auto=format&fit=crop',
                'is_on_sale': True,
                'discount_percent': 20,
                'tags': ['Ropa', 'Kimono', 'Haori', 'Zoro', 'Verano'],
                'specs': [
                    {'label': 'Material', 'value': '65% Algodón orgánico, 35% Lino'},
                    {'label': 'Tallas Disponibles', 'value': 'S, M, L, XL, XXL'},
                    {'label': 'Cuidado', 'value': 'Lavar a mano con agua fría'}
                ]
            },
            {
                'name': 'Set de Afiches "WANTED" de la Tripulación del Sombrero de Paja (10 Unidades)',
                'slug': 'set-afiches-wanted-sombrero-paja',
                'description': 'Colección completa de 10 afiches wanted de la tripulación de Luffy: Luffy, Zoro, Nami, Usopp, Sanji, Chopper, Robin, Franky, Brook y Jinbe. Impresos en papel envejecido de alta calidad con tipografía auténtica del Gobierno Mundial.',
                'price': 45000,
                'stock': 50,
                'category': 'posters',
                'rating': 4.9,
                'reviews_count': 203,
                'image_url': 'https://images.unsplash.com/photo-1589330694653-ded6df03f754?q=80&w=800&auto=format&fit=crop',
                'is_featured': True,
                'tags': ['Afiches', 'Wanted', 'Sombrero de Paja', 'Colección'],
                'specs': [
                    {'label': 'Cantidad', 'value': '10 afiches'},
                    {'label': 'Tamaño', 'value': 'A3 (29.7 x 42 cm)'},
                    {'label': 'Papel', 'value': 'Papel envejecido 200g/m²'},
                    {'label': 'Incluye', 'value': 'Tubo de envío decorado con el Jolly Roger'}
                ]
            },
            {
                'name': 'Sombrero de Paja Réplica Oficial de Monkey D. Luffy',
                'slug': 'sombrero-paja-luffy-replica',
                'description': 'Réplica exacta del icónico sombrero de paja de Luffy, tejido a mano con paja de trigo premium y cinta roja característica. Incluye caja de presentación con certificado de autenticidad del Grand Line.',
                'price': 65000,
                'stock': 30,
                'category': 'accessories',
                'rating': 4.6,
                'reviews_count': 89,
                'image_url': 'https://images.unsplash.com/photo-1572635196237-14b3f281503f?q=80&w=800&auto=format&fit=crop',
                'tags': ['Sombrero', 'Luffy', 'Réplica', 'Accesorio'],
                'specs': [
                    {'label': 'Material', 'value': 'Paja de trigo premium'},
                    {'label': 'Cinta', 'value': 'Algodón rojo'},
                    {'label': 'Talla', 'value': 'Ajustable'},
                    {'label': 'Incluye', 'value': 'Caja de presentación y certificado'}
                ]
            },
            {
                'name': 'Figura Nico Robin - "Demonio Child" Flores de Hana Hana',
                'slug': 'figura-nico-robin-demonio-child',
                'description': 'Nico Robin en su forma de "Niña Demonio" con múltiples brazos floreciendo a su alrededor. Escultura dinámica con base de flores de loto y efecto de pétalos en movimiento.',
                'price': 265000,
                'stock': 15,
                'category': 'figures',
                'rating': 4.8,
                'reviews_count': 94,
                'image_url': 'https://images.unsplash.com/photo-1560807707-8cc77767d783?q=80&w=800&auto=format&fit=crop',
                'is_new': True,
                'tags': ['Robin', 'Figura', 'Hana Hana', 'Arqueóloga'],
                'specs': [
                    {'label': 'Altura', 'value': '28 cm'},
                    {'label': 'Material', 'value': 'PVC de alta calidad'},
                    {'label': 'Base', 'value': 'Flores de loto con pétalos'},
                    {'label': 'Edición', 'value': 'Numerada'}
                ]
            },
            {
                'name': 'Camiseta "Grand Line Pirates" Edición Limitada',
                'slug': 'camiseta-grand-line-pirates',
                'description': 'Camiseta de algodón orgánico 100% con diseño exclusivo de los piratas del Grand Line. Estampado frontal con el Jolly Roger y mapa de las islas del New World en la espalda.',
                'price': 35000,
                'stock': 100,
                'category': 'apparel',
                'rating': 4.5,
                'reviews_count': 156,
                'image_url': 'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?q=80&w=800&auto=format&fit=crop',
                'tags': ['Camiseta', 'Grand Line', 'Piratas', 'Algodón'],
                'specs': [
                    {'label': 'Material', 'value': '100% Algodón orgánico'},
                    {'label': 'Gramaje', 'value': '180 g/m²'},
                    {'label': 'Tallas', 'value': 'S, M, L, XL, XXL'},
                    {'label': 'Cuidado', 'value': 'Lavar en máquina, no usar secadora'}
                ]
            }
        ]

        self.stdout.write('Iniciando carga de productos...')
        
        created_count = 0
        for product_data in products_data:
            product, created = Product.objects.get_or_create(
                slug=product_data['slug'],
                defaults=product_data
            )
            if created:
                created_count += 1
                self.stdout.write(f'✓ Creado: {product.name}')
            else:
                self.stdout.write(f'- Ya existe: {product.name}')

        self.stdout.write(self.style.SUCCESS(f'\n✓ {created_count} productos creados exitosamente'))
