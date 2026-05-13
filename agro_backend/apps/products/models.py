"""Модели товаров Agro App."""
from django.db import models


class Product(models.Model):
    """Товар, который отображается в мобильном приложении."""

    CATEGORY_ALL = "hemmesi"
    CATEGORY_GREEN = "gokOnumler"
    CATEGORY_MEAT = "etOnumler"
    CATEGORY_SEEDS = "tohumlar"

    CATEGORY_CHOICES = [
        (CATEGORY_ALL, "Hemməsi"),
        (CATEGORY_GREEN, "Gök önümler"),
        (CATEGORY_MEAT, "Et önümler"),
        (CATEGORY_SEEDS, "Tohumlar"),
    ]

    name = models.CharField(max_length=150)
    price = models.DecimalField(max_digits=12, decimal_places=2)
    description = models.TextField()
    location = models.CharField(max_length=150)
    category = models.CharField(max_length=30, choices=CATEGORY_CHOICES)
    image = models.ImageField(upload_to="products/")
    user_number = models.CharField(max_length=32)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]
        verbose_name = "Product"
        verbose_name_plural = "Products"

    def __str__(self):
        """Понятное отображение товара в Django Admin."""
        return f"{self.name} ({self.user_number})"
