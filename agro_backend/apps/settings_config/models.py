"""Модели глобальных настроек приложения."""
from django.db import models


def default_admin_numbers():
    """Возвращает дефолтный список номеров администраторов."""
    return ["+99361234567"]


def default_owner_numbers():
    """Возвращает дефолтный список номеров владельцев."""
    return ["+99365678901"]


def default_translations():
    """Возвращает пустую структуру переводов для Flutter-приложения."""
    return {"tm": {}, "ru": {}}


class RemoteConfig(models.Model):
    """Глобальная конфигурация, которую Flutter-клиент получает при старте."""

    admin_numbers = models.JSONField(default=default_admin_numbers)
    owner_numbers = models.JSONField(default=default_owner_numbers)
    api_url = models.CharField(max_length=255, default="http://127.0.0.1:8000")
    translations = models.JSONField(default=default_translations)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        verbose_name = "Remote config"
        verbose_name_plural = "Remote configs"

    def __str__(self):
        """Понятное отображение объекта в Django Admin."""
        return f"RemoteConfig #{self.pk}"
