"""APIView для выдачи глобальных настроек Agro App."""
from django.conf import settings
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import RemoteConfig, default_admin_numbers, default_owner_numbers, default_translations
from .serializers import RemoteConfigSerializer


class SettingsAPIView(APIView):
    """Возвращает единственную запись RemoteConfig или создаёт её автоматически."""

    permission_classes = [AllowAny]

    def get(self, request):
        """Обрабатывает GET /settings/."""
        try:
            config = RemoteConfig.objects.order_by("id").first()

            if config is None:
                config = RemoteConfig.objects.create(
                    admin_numbers=default_admin_numbers(),
                    owner_numbers=default_owner_numbers(),
                    api_url=getattr(settings, "API_BASE_URL", "http://127.0.0.1:8000"),
                    translations=default_translations(),
                )

            serializer = RemoteConfigSerializer(config)
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при получении настроек.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
