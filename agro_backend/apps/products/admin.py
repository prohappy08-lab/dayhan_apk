"""Регистрация Product в Django Admin."""
from django.contrib import admin

from .models import Product


@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    """Удобное отображение товаров в админке."""

    list_display = ("id", "name", "price", "category", "user_number", "created_at")
    list_filter = ("category", "created_at")
    search_fields = ("name", "description", "location", "user_number")
