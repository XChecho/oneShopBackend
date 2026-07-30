from django.db import models
from decimal import Decimal


class Category(models.TextChoices):
    FIGURES = 'figures', 'Figuras'
    POSTERS = 'posters', 'Afiches'
    APPAREL = 'apparel', 'Ropa'
    FRUITS = 'fruits', 'Frutas del Diablo'
    ACCESSORIES = 'accessories', 'Accesorios'


class Product(models.Model):
    name = models.CharField(max_length=200)
    slug = models.SlugField(unique=True, max_length=220)
    description = models.TextField()
    price = models.DecimalField(max_digits=12, decimal_places=2)
    stock = models.PositiveIntegerField(default=0)
    category = models.CharField(max_length=20, choices=Category.choices, default=Category.FIGURES)
    rating = models.DecimalField(max_digits=2, decimal_places=1, default=0)
    reviews_count = models.PositiveIntegerField(default=0)
    image_url = models.URLField(max_length=500)
    is_featured = models.BooleanField(default=False)
    is_new = models.BooleanField(default=False)
    is_on_sale = models.BooleanField(default=False)
    discount_percent = models.PositiveIntegerField(default=0)
    tags = models.JSONField(default=list, blank=True)
    specs = models.JSONField(default=list, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['category']),
            models.Index(fields=['-created_at']),
        ]

    def __str__(self):
        return self.name

    @property
    def final_price(self):
        if self.is_on_sale and self.discount_percent > 0:
            discount = Decimal(str(self.discount_percent)) / Decimal('100')
            return self.price * (Decimal('1') - discount)
        return self.price
