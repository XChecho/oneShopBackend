from rest_framework import serializers
from .models import Product


class ProductSerializer(serializers.ModelSerializer):
    final_price = serializers.DecimalField(max_digits=12, decimal_places=2, read_only=True)

    class Meta:
        model = Product
        fields = [
            'id', 'name', 'slug', 'description', 'price', 'final_price',
            'stock', 'category', 'rating', 'reviews_count', 'image_url',
            'is_featured', 'is_new', 'is_on_sale', 'discount_percent',
            'tags', 'specs', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'slug', 'created_at', 'updated_at']
