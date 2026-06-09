"""Сериализаторы для глобальных настроек приложения."""
from rest_framework import serializers

from .models import RemoteConfig


class RemoteConfigSerializer(serializers.ModelSerializer):
    """Преобразует RemoteConfig в JSON-ответ для мобильного клиента."""

    class Meta:
        model = RemoteConfig
        fields = ("admin_numbers", "owner_numbers", "api_url", "maintenance_mode", "translations")
