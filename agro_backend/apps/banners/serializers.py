"""Сериализаторы баннеров и проверка изображений."""
from PIL import Image, UnidentifiedImageError
from rest_framework import serializers

from .models import Banner, normalize_banner_slot_key


class BannerSerializer(serializers.ModelSerializer):
    """Возвращает публичные данные баннера с абсолютным image_url."""

    image_url = serializers.SerializerMethodField()
    imageUrl = serializers.SerializerMethodField()

    class Meta:
        model = Banner
        fields = ("slot_key", "image_url", "imageUrl")

    def get_image_url(self, obj):
        """Строит абсолютную ссылку на изображение баннера."""
        if not obj.image:
            return None

        request = self.context.get("request")
        if request is not None:
            return request.build_absolute_uri(obj.image.url)

        return obj.image.url

    def get_imageUrl(self, obj):
        """CamelCase alias required by the Flutter app."""
        return self.get_image_url(obj)


class BannerUploadSerializer(serializers.Serializer):
    """Проверяет данные multipart/form-data для загрузки баннера."""

    slot_key = serializers.CharField()
    image = serializers.ImageField()

    def validate_slot_key(self, value):
        slot_key = normalize_banner_slot_key(value)
        valid_slot_keys = {choice[0] for choice in Banner.SLOT_CHOICES}
        if slot_key not in valid_slot_keys:
            raise serializers.ValidationError("Неизвестный слот баннера.")
        return slot_key

    def validate_image(self, image):
        """Проверяет, что загруженный файл является корректным изображением."""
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
