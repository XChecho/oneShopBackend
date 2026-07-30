import pytest
from django.urls import reverse
from rest_framework.test import APIClient
from products.models import Product
from carts.models import Cart, CartItem


@pytest.fixture
def api_client():
    return APIClient()


@pytest.fixture
def sample_product():
    return Product.objects.create(
        name='Test Product',
        slug='test-product',
        description='Test description',
        price=10000,
        stock=10,
        category='figures',
        image_url='https://example.com/image.jpg'
    )


@pytest.fixture
def sample_product_on_sale():
    return Product.objects.create(
        name='Sale Product',
        slug='sale-product',
        description='Test sale',
        price=20000,
        stock=5,
        category='posters',
        is_on_sale=True,
        discount_percent=25,
        image_url='https://example.com/sale.jpg'
    )


@pytest.mark.django_db
class TestCartAPI:
    
    def test_create_cart(self, api_client, sample_product):
        url = reverse('cart-list')
        data = {
            'session_id': 'test-session-123',
            'items': [
                {'product_id': sample_product.id, 'quantity': 2}
            ]
        }
        response = api_client.post(url, data, format='json')
        assert response.status_code == 201
        assert response.data['session_id'] == 'test-session-123'
        assert response.data['status'] == 'saved'
        assert len(response.data['items']) == 1
        assert response.data['items'][0]['quantity'] == 2
        assert response.data['subtotal'] == '20000.00'
    
    def test_create_cart_with_multiple_items(self, api_client, sample_product, sample_product_on_sale):
        url = reverse('cart-list')
        data = {
            'session_id': 'test-session-456',
            'items': [
                {'product_id': sample_product.id, 'quantity': 1},
                {'product_id': sample_product_on_sale.id, 'quantity': 3}
            ]
        }
        response = api_client.post(url, data, format='json')
        assert response.status_code == 201
        assert len(response.data['items']) == 2
        # 10000 * 1 + 15000 * 3 = 10000 + 45000 = 55000
        assert response.data['subtotal'] == '55000.00'
    
    def test_create_cart_empty_items(self, api_client):
        url = reverse('cart-list')
        data = {
            'session_id': 'test-session-789',
            'items': []
        }
        response = api_client.post(url, data, format='json')
        assert response.status_code == 400
    
    def test_list_carts(self, api_client, sample_product):
        Cart.objects.create(
            session_id='session-1',
            status='saved',
            subtotal=10000,
            total=15000
        )
        Cart.objects.create(
            session_id='session-2',
            status='saved',
            subtotal=20000,
            total=25000
        )
        
        url = reverse('cart-list')
        response = api_client.get(url)
        assert response.status_code == 200
        assert len(response.data) == 2
    
    def test_list_carts_by_session(self, api_client):
        Cart.objects.create(session_id='session-1', status='saved')
        Cart.objects.create(session_id='session-2', status='saved')
        
        url = reverse('cart-list') + '?session_id=session-1'
        response = api_client.get(url)
        assert response.status_code == 200
        assert len(response.data) == 1
        assert response.data[0]['session_id'] == 'session-1'
    
    def test_retrieve_cart(self, api_client, sample_product):
        cart = Cart.objects.create(session_id='test-session', status='saved')
        CartItem.objects.create(
            cart=cart,
            product=sample_product,
            quantity=2,
            unit_price=sample_product.price,
            subtotal=sample_product.price * 2
        )
        
        url = reverse('cart-detail', kwargs={'pk': cart.pk})
        response = api_client.get(url)
        assert response.status_code == 200
        assert response.data['session_id'] == 'test-session'
        assert len(response.data['items']) == 1
