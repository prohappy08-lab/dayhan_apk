"""APIView для проверки существования телефона в базе."""
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Phone
from .serializers import PhoneCheckSerializer


class PhoneCheckAPIView(APIView):
    """Обрабатывает GET /auth/check?phone=+99361234567."""

    permission_classes = [AllowAny]

    def get(self, request):
        """Проверяет номер телефона в таблице Phone."""
        try:
            phone = request.query_params.get("phone")
            if not phone:
                return Response(
                    {"detail": "Параметр phone обязателен."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            exists = Phone.objects.filter(phone=phone).exists()
            response_data = {
                "phone": phone,
                "exists": exists,
                "status": "registered" if exists else "not_found",
            }

            serializer = PhoneCheckSerializer(response_data)
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при проверке телефона.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
