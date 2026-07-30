import pytest
from django.urls import reverse
from rest_framework.test import APIClient
from products.models import Product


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
        rating=4.5,
        reviews_count=50,
        image_url='https://example.com/image.jpg'
    )


@pytest.mark.django_db
class TestProductAPI:
    
    def test_list_products(self, api_client, sample_product):
        url = reverse('product-list')
        response = api_client.get(url)
        assert response.status_code == 200
        assert len(response.data['results']) == 1
        assert response.data['results'][0]['name'] == 'Test Product'
    
    def test_retrieve_product(self, api_client, sample_product):
        url = reverse('product-detail', kwargs={'pk': sample_product.pk})
        response = api_client.get(url)
        assert response.status_code == 200
        assert response.data['name'] == 'Test Product'
        assert response.data['price'] == '10000.00'
    
    def test_filter_by_category(self, api_client, sample_product):
        url = reverse('product-list') + '?category=figures'
        response = api_client.get(url)
        assert response.status_code == 200
        assert len(response.data['results']) == 1
        
        url = reverse('product-list') + '?category=posters'
        response = api_client.get(url)
        assert response.status_code == 200
        assert len(response.data['results']) == 0
    
    def test_search_products(self, api_client, sample_product):
        url = reverse('product-list') + '?search=Test'
        response = api_client.get(url)
        assert response.status_code == 200
        assert len(response.data['results']) == 1
        
        url = reverse('product-list') + '?search=nonexistent'
        response = api_client.get(url)
        assert response.status_code == 200
        assert len(response.data['results']) == 0
