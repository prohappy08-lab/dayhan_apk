"""APIView для проверки и регистрации телефонных номеров."""
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.settings_config.views import get_remote_config, normalize_phone

from .models import Phone
from .serializers import PhoneCheckSerializer


def build_phone_status(phone):
    config = get_remote_config()
    role_numbers = {
        normalize_phone(role_phone)
        for role_phone in [*config.admin_numbers, *config.owner_numbers]
    }
    exists = Phone.objects.filter(phone=phone).exists() or phone in role_numbers
    return {
        "phone": phone,
        "user_phone": phone if exists else "",
        "exists": exists,
        "status": "approved" if exists else "pending",
    }


class PhoneCheckAPIView(APIView):
    """Обрабатывает GET /auth/check?phone=+99361234567."""

    permission_classes = [AllowAny]

    def get(self, request):
        try:
            phone = normalize_phone(request.query_params.get("phone"))
            if not phone:
                return Response(
                    {"detail": "Параметр phone обязателен."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            serializer = PhoneCheckSerializer(build_phone_status(phone))
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при проверке телефона.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


class PhoneRegisterAPIView(APIView):
    """Завершает регистрацию номера после открытия SMS-клиента."""

    permission_classes = [AllowAny]

    def post(self, request):
        try:
            phone = normalize_phone(request.data.get("phone"))
            if not phone:
                return Response(
                    {"detail": "Параметр phone обязателен."},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            phone_status = build_phone_status(phone)
            if not phone_status["exists"]:
                Phone.objects.get_or_create(phone=phone)
                phone_status = build_phone_status(phone)

            serializer = PhoneCheckSerializer(phone_status)
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при регистрации телефона.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
