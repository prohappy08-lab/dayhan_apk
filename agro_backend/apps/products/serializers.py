"""Сериализаторы товаров и проверка загружаемых изображений."""
from PIL import Image, UnidentifiedImageError
from rest_framework import serializers

from .models import Product


class ProductSerializer(serializers.ModelSerializer):
    """Сериализует товар и возвращает абсолютный image_url."""

    image_url = serializers.SerializerMethodField()
    price = serializers.DecimalField(max_digits=12, decimal_places=2, coerce_to_string=False)
    created_at = serializers.DateTimeField(format="%Y-%m-%d", read_only=True)

    class Meta:
        model = Product
        fields = (
            "id",
            "name",
            "price",
            "description",
            "location",
            "category",
            "image",
            "image_url",
            "user_number",
            "created_at",
        )
        extra_kwargs = {
            "image": {"write_only": True, "required": True},
        }

    def get_image_url(self, obj):
        """Строит абсолютную ссылку на изображение товара."""
        if not obj.image:
            return None

        request = self.context.get("request")
        if request is not None:
            return request.build_absolute_uri(obj.image.url)

        return obj.image.url

    def validate_price(self, value):
        """Запрещает нулевую и отрицательную цену."""
        if value <= 0:
            raise serializers.ValidationError("Цена должна быть больше нуля.")
        return value

    def validate_image(self, image):
        """Проверяет, что загруженный файл действительно является изображением."""
        if image is None:
            raise serializers.ValidationError("Изображение обязательно.")

        content_type = getattr(image, "content_type", "")
        if content_type and not content_type.startswith("image/"):
            raise serializers.ValidationError("Файл должен быть изображением.")

        try:
            image.seek(0)
            opened_image = Image.open(image)
            opened_image.verify()
            image.seek(0)
        except (UnidentifiedImageError, OSError, ValueError) as exc:
            raise serializers.ValidationError("Файл должен быть корректным изображением.") from exc

        return image
