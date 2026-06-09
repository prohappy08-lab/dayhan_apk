"""Модели баннеров для главной страницы и категорий."""
from django.db import models


class Banner(models.Model):
    """Баннер, закреплённый за одним слотом мобильного приложения."""

    SLOT_HOME_1 = "slot_home_1"
    SLOT_HOME_2 = "slot_home_2"
    SLOT_HOME_3 = "slot_home_3"
    SLOT_GREEN_1 = "slot_gok_1"
    SLOT_GREEN_2 = "slot_gok_2"
    SLOT_MEAT_1 = "slot_et_1"
    SLOT_MEAT_2 = "slot_et_2"
    SLOT_SEEDS_1 = "slot_tohum_1"
    SLOT_SEEDS_2 = "slot_tohum_2"
    SLOT_HOME = SLOT_HOME_1
    SLOT_GREEN = SLOT_GREEN_1
    SLOT_MEAT = SLOT_MEAT_1
    SLOT_SEEDS = SLOT_SEEDS_1

    SLOT_CHOICES = [
        (SLOT_HOME, "Home slot 1"),
        (SLOT_GREEN, "Gök önümler slot 1"),
        (SLOT_MEAT, "Et önümler slot 1"),
        (SLOT_SEEDS, "Tohumlar slot 1"),
    ]

    SLOT_CHOICES += [
        (SLOT_HOME_2, "Home slot 2"),
        (SLOT_HOME_3, "Home slot 3"),
        (SLOT_GREEN_2, "Gok onumler slot 2"),
        (SLOT_MEAT_2, "Et onumler slot 2"),
        (SLOT_SEEDS_2, "Tohumlar slot 2"),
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


BANNER_SLOT_ALIASES = {
    "home_banner_1": Banner.SLOT_HOME_1,
    "home_banner_2": Banner.SLOT_HOME_2,
    "home_banner_3": Banner.SLOT_HOME_3,
    "gok_banner_1": Banner.SLOT_GREEN_1,
    "gok_banner_2": Banner.SLOT_GREEN_2,
    "et_banner_1": Banner.SLOT_MEAT_1,
    "et_banner_2": Banner.SLOT_MEAT_2,
    "tohum_banner_1": Banner.SLOT_SEEDS_1,
    "tohum_banner_2": Banner.SLOT_SEEDS_2,
}


def normalize_banner_slot_key(slot_key):
    normalized = str(slot_key or "").strip()
    return BANNER_SLOT_ALIASES.get(normalized, normalized)
