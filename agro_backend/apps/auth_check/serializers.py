"""Сериализаторы приложения проверки телефона."""
from rest_framework import serializers

from .models import Phone


class PhoneSerializer(serializers.ModelSerializer):
    """Сериализует разрешённые номера для Django Admin/API-расширений."""

    class Meta:
        model = Phone
        fields = ("id", "phone", "created_at")
        read_only_fields = ("id", "created_at")


class PhoneCheckSerializer(serializers.Serializer):
    """Описывает формат ответа GET /auth/check."""

    phone = serializers.CharField()
    user_phone = serializers.CharField(allow_blank=True)
    exists = serializers.BooleanField()
    status = serializers.CharField()
