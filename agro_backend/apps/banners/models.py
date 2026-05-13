"""Модели баннеров для главной страницы и категорий."""
from django.db import models


class Banner(models.Model):
    """Баннер, закреплённый за одним слотом мобильного приложения."""

    SLOT_HOME = "slot_home_1"
    SLOT_GREEN = "slot_gok_1"
    SLOT_MEAT = "slot_et_1"
    SLOT_SEEDS = "slot_tohum_1"

    SLOT_CHOICES = [
        (SLOT_HOME, "Home slot 1"),
        (SLOT_GREEN, "Gök önümler slot 1"),
        (SLOT_MEAT, "Et önümler slot 1"),
        (SLOT_SEEDS, "Tohumlar slot 1"),
    ]

    slot_key = models.CharField(max_length=50, choices=SLOT_CHOICES, unique=True)
    image = models.ImageField(upload_to="banners/")
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["slot_key"]
        verbose_name = "Banner"
        verbose_name_plural = "Banners"

    def __str__(self):
        """Понятное отображение баннера в Django Admin."""
        return self.slot_key
