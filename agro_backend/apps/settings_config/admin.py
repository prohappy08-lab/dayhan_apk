"""Регистрация RemoteConfig в Django Admin."""
from django.contrib import admin

from .models import RemoteConfig


@admin.register(RemoteConfig)
class RemoteConfigAdmin(admin.ModelAdmin):
    """Удобное отображение глобальных настроек в админке."""

    list_display = ("id", "api_url", "maintenance_mode", "updated_at")
