"""Регистрация Product в Django Admin."""
from django.contrib import admin

from .models import Product, ProductImage


class ProductImageInline(admin.TabularInline):
    model = ProductImage
    extra = 0
    fields = ("image", "position", "created_at")
    readonly_fields = ("created_at",)


@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    """Удобное отображение товаров в админке."""

    list_display = ("id", "name", "price", "category", "user_number", "created_at")
    list_filter = ("category", "created_at")
    search_fields = ("name", "description", "location", "user_number")
    inlines = (ProductImageInline,)
