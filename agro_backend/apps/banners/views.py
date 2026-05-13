"""APIView для просмотра, загрузки и очистки баннеров."""
from rest_framework import status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Banner
from .serializers import BannerSerializer, BannerUploadSerializer


class BannerListAPIView(APIView):
    """Обрабатывает GET /banners."""

    permission_classes = [AllowAny]

    def get(self, request):
        """Возвращает список активных баннеров."""
        try:
            banners = Banner.objects.exclude(image="").order_by("slot_key")
            serializer = BannerSerializer(banners, many=True, context={"request": request})
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при получении баннеров.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


class BannerUploadAPIView(APIView):
    """Обрабатывает POST /banners/upload."""

    permission_classes = [AllowAny]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request):
        """Загружает баннер в слот или заменяет старый файл новым."""
        try:
            serializer = BannerUploadSerializer(data=request.data)
            if not serializer.is_valid():
                return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

            slot_key = serializer.validated_data["slot_key"]
            image = serializer.validated_data["image"]

            banner, created = Banner.objects.get_or_create(
                slot_key=slot_key,
                defaults={"image": image},
            )

            if not created:
                if banner.image:
                    banner.image.delete(save=False)
                banner.image = image
                banner.save()

            response_serializer = BannerSerializer(banner, context={"request": request})
            return Response(response_serializer.data, status=status.HTTP_201_CREATED)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при загрузке баннера.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


class BannerClearAPIView(APIView):
    """Обрабатывает DELETE /banners/clear/<slot_key>/."""

    permission_classes = [AllowAny]

    def delete(self, request, slot_key):
        """Удаляет файл баннера и запись слота из базы данных."""
        try:
            try:
                banner = Banner.objects.get(slot_key=slot_key)
            except Banner.DoesNotExist:
                return Response(
                    {"detail": "Слот баннера пустой."},
                    status=status.HTTP_404_NOT_FOUND,
                )

            if banner.image:
                banner.image.delete(save=False)

            banner.delete()
            return Response({"detail": "Баннер очищен."}, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при очистке баннера.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
