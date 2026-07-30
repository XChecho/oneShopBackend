from django.contrib import admin
from .models import Product


@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    list_display = ['name', 'category', 'price', 'stock', 'is_featured', 'is_on_sale', 'created_at']
    list_filter = ['category', 'is_featured', 'is_new', 'is_on_sale']
    search_fields = ['name', 'description', 'tags']
    prepopulated_fields = {'slug': ('name',)}
    readonly_fields = ['created_at', 'updated_at']
