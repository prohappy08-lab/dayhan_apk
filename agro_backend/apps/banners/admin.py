"""Регистрация Banner в Django Admin."""
from django.contrib import admin

from .models import Banner


@admin.register(Banner)
class BannerAdmin(admin.ModelAdmin):
    """Удобное отображение баннеров в админке."""

    list_display = ("id", "slot_key", "updated_at")
    search_fields = ("slot_key",)
