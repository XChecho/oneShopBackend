import pytest
from products.models import Product


@pytest.mark.django_db
class TestProductModel:
    
    def test_create_product(self):
        product = Product.objects.create(
            name='Test Product',
            slug='test-product',
            description='Test description',
            price=10000,
            stock=10,
            category='figures'
        )
        assert product.name == 'Test Product'
        assert product.price == 10000
        assert product.stock == 10
        assert str(product) == 'Test Product'
    
    def test_final_price_without_discount(self):
        product = Product.objects.create(
            name='Test Product',
            slug='test-product',
            description='Test',
            price=10000,
            stock=10,
            category='figures',
            is_on_sale=False,
            discount_percent=0
        )
        assert product.final_price == 10000
    
    def test_final_price_with_discount(self):
        product = Product.objects.create(
            name='Test Product',
            slug='test-product',
            description='Test',
            price=10000,
            stock=10,
            category='figures',
            is_on_sale=True,
            discount_percent=20
        )
        assert product.final_price == 8000
