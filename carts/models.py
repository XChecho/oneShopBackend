from django.db import models
from products.models import Product


class Cart(models.Model):
    STATUS_CHOICES = [
        ('active', 'Activo'),
        ('saved', 'Guardado'),
        ('abandoned', 'Abandonado'),
    ]

    session_id = models.CharField(max_length=100, db_index=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='active')
    subtotal = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    total = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Cart {self.id} ({self.session_id})"

    def calculate_totals(self):
        subtotal = sum(item.subtotal for item in self.items.all())
        shipping = 0 if subtotal > 150000 else 5000
        self.subtotal = subtotal
        self.total = subtotal + shipping
        self.save()
        return self.total


class CartItem(models.Model):
    cart = models.ForeignKey(Cart, related_name='items', on_delete=models.CASCADE)
    product = models.ForeignKey(Product, on_delete=models.PROTECT)
    quantity = models.PositiveIntegerField(default=1)
    unit_price = models.DecimalField(max_digits=12, decimal_places=2)
    subtotal = models.DecimalField(max_digits=12, decimal_places=2)
    selected_size = models.CharField(max_length=20, blank=True, null=True)

    class Meta:
        unique_together = [('cart', 'product', 'selected_size')]

    def __str__(self):
        return f"{self.quantity}x {self.product.name}"

    def save(self, *args, **kwargs):
        self.subtotal = self.unit_price * self.quantity
        super().save(*args, **kwargs)
