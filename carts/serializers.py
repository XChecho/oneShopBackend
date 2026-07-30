from rest_framework import serializers
from .models import Cart, CartItem
from products.models import Product


class CartItemSerializer(serializers.ModelSerializer):
    product_name = serializers.CharField(source='product.name', read_only=True)
    product_image = serializers.URLField(source='product.image_url', read_only=True)
    product_slug = serializers.SlugField(source='product.slug', read_only=True)

    class Meta:
        model = CartItem
        fields = [
            'id', 'product', 'product_name', 'product_image', 'product_slug',
            'quantity', 'unit_price', 'subtotal', 'selected_size'
        ]
        read_only_fields = ['id', 'subtotal', 'unit_price']


class CartItemCreateSerializer(serializers.Serializer):
    product_id = serializers.IntegerField()
    quantity = serializers.IntegerField(min_value=1, default=1)
    selected_size = serializers.CharField(required=False, allow_blank=True, allow_null=True)


class CartSerializer(serializers.ModelSerializer):
    items = CartItemSerializer(many=True, read_only=True)

    class Meta:
        model = Cart
        fields = [
            'id', 'session_id', 'status', 'subtotal', 'total',
            'items', 'created_at', 'updated_at'
        ]
        read_only_fields = ['id', 'subtotal', 'total', 'created_at', 'updated_at']


class CartCreateSerializer(serializers.Serializer):
    session_id = serializers.CharField(max_length=100)
    items = CartItemCreateSerializer(many=True)

    def validate_items(self, value):
        if not value:
            raise serializers.ValidationError("El carrito debe tener al menos un item")
        return value

    def create(self, validated_data):
        session_id = validated_data['session_id']
        items_data = validated_data['items']

        cart = Cart.objects.create(session_id=session_id, status='saved')

        for item_data in items_data:
            product = Product.objects.get(id=item_data['product_id'])
            unit_price = product.final_price
            CartItem.objects.create(
                cart=cart,
                product=product,
                quantity=item_data['quantity'],
                unit_price=unit_price,
                subtotal=unit_price * item_data['quantity'],
                selected_size=item_data.get('selected_size')
            )

        cart.calculate_totals()
        return cart
