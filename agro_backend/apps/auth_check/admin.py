"""Регистрация Phone в Django Admin."""
from django.contrib import admin

from .models import Phone


@admin.register(Phone)
class PhoneAdmin(admin.ModelAdmin):
    """Удобное отображение разрешённых номеров в админке."""

    list_display = ("id", "phone", "created_at")
    search_fields = ("phone",)
