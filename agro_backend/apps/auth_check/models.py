"""Модели проверки телефонных номеров."""
from django.db import models


class Phone(models.Model):
    """Разрешённый номер телефона для входа в мобильное приложение."""

    phone = models.CharField(max_length=32, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["phone"]
        verbose_name = "Phone"
        verbose_name_plural = "Phones"

    def __str__(self):
        """Понятное отображение номера в Django Admin."""
        return self.phone
