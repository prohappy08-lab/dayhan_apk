"""Сериализаторы для глобальных настроек приложения."""
from django.conf import settings
from rest_framework import serializers

from .models import RemoteConfig


class RemoteConfigSerializer(serializers.ModelSerializer):
    """Преобразует RemoteConfig в JSON-ответ для мобильного клиента."""

    sms_registration_phone = serializers.SerializerMethodField()
    sms_registration_text = serializers.SerializerMethodField()
    sms_registration_ttl_seconds = serializers.SerializerMethodField()

    class Meta:
        model = RemoteConfig
        fields = (
            "admin_numbers",
            "owner_numbers",
            "api_url",
            "maintenance_mode",
            "translations",
            "sms_registration_phone",
            "sms_registration_text",
            "sms_registration_ttl_seconds",
        )

    def get_sms_registration_phone(self, obj):
        return getattr(settings, "SMS_REGISTRATION_PHONE", "+99372150851")

    def get_sms_registration_text(self, obj):
        return getattr(settings, "SMS_REGISTRATION_TEXT", "DAYHAN")

    def get_sms_registration_ttl_seconds(self, obj):
        return int(getattr(settings, "SMS_REGISTRATION_TTL_SECONDS", 300) or 300)
