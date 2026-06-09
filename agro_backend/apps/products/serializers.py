from PIL import Image, UnidentifiedImageError
from rest_framework import serializers

from .models import Product


MAX_PRODUCT_IMAGES = 5


def validate_uploaded_image(image):
    if image is None:
        return None

    content_type = getattr(image, "content_type", "")
    if content_type and not content_type.startswith("image/"):
        raise serializers.ValidationError("File must be an image.")

    try:
        image.seek(0)
        opened_image = Image.open(image)
        opened_image.verify()
        image.seek(0)
    except (UnidentifiedImageError, OSError, ValueError) as exc:
        raise serializers.ValidationError("File must be a valid image.") from exc

    return image


class ProductSerializer(serializers.ModelSerializer):
    image_url = serializers.SerializerMethodField()
    imageUrl = serializers.SerializerMethodField()
    images = serializers.SerializerMethodField()
    imageUrls = serializers.SerializerMethodField()
    userNumber = serializers.CharField(source="user_number", read_only=True)
    price = serializers.DecimalField(max_digits=12, decimal_places=2, coerce_to_string=False)
    created_at = serializers.DateTimeField(format="%Y-%m-%d", read_only=True)
    createdAt = serializers.DateTimeField(source="created_at", format="%Y-%m-%d", read_only=True)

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
            "imageUrl",
            "images",
            "imageUrls",
            "user_number",
            "userNumber",
            "created_at",
            "createdAt",
        )
        extra_kwargs = {
            "image": {"write_only": True, "required": False, "allow_null": True},
        }

    def to_internal_value(self, data):
        if hasattr(data, "copy"):
            data = data.copy()

        user_number = data.get("user_number")
        user_number_alias = data.get("userNumber")
        if not user_number and user_number_alias:
            data["user_number"] = user_number_alias

        return super().to_internal_value(data)

    def _file_url(self, file_field):
        if not file_field:
            return None

        request = self.context.get("request")
        if request is not None:
            return request.build_absolute_uri(file_field.url)

        return file_field.url

    def get_image_url(self, obj):
        return self._file_url(obj.image)

    def get_imageUrl(self, obj):
        return self.get_image_url(obj)

    def get_images(self, obj):
        urls = []
        cover_url = self.get_image_url(obj)
        if cover_url:
            urls.append(cover_url)

        for gallery_image in obj.gallery_images.all():
            image_url = self._file_url(gallery_image.image)
            if image_url:
                urls.append(image_url)

        return urls

    def get_imageUrls(self, obj):
        return self.get_images(obj)

    def validate_price(self, value):
        if value <= 0:
            raise serializers.ValidationError("Price must be greater than zero.")
        return value

    def validate_image(self, image):
        return validate_uploaded_image(image)
