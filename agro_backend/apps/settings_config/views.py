"""APIView для выдачи глобальных настроек Agro App."""
from django.conf import settings
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.auth_check.models import Phone
from apps.banners.models import Banner
from apps.products.models import Product

from .models import RemoteConfig, default_admin_numbers, default_owner_numbers, default_translations
from .serializers import RemoteConfigSerializer


DEFAULT_API_BASE_URL = "http://5.180.42.145"


def configured_api_base_url():
    return str(getattr(settings, "API_BASE_URL", DEFAULT_API_BASE_URL) or "").strip().rstrip("/")


def is_disallowed_api_url(api_url):
    normalized = str(api_url or "").strip().lower()
    hostname = normalized.split("://", 1)[-1].split("/", 1)[0].split(":", 1)[0]
    return hostname.startswith("91.") or hostname.startswith("127.") or hostname == ("local" + "host")


def get_remote_config():
    config = RemoteConfig.objects.order_by("id").first()
    if config is not None:
        changed = False
        settings_api_url = configured_api_base_url()
        admin_numbers = merge_numbers(config.admin_numbers, default_admin_numbers())
        owner_numbers = merge_numbers(config.owner_numbers, default_owner_numbers())

        if admin_numbers != config.admin_numbers:
            config.admin_numbers = admin_numbers
            changed = True
        if owner_numbers != config.owner_numbers:
            config.owner_numbers = owner_numbers
            changed = True
        if config.api_url:
            normalized_api_url = str(config.api_url).strip().rstrip("/")
            if normalized_api_url != config.api_url:
                config.api_url = normalized_api_url
                changed = True
            if settings_api_url and is_disallowed_api_url(normalized_api_url):
                config.api_url = settings_api_url
                changed = True
        elif settings_api_url:
            config.api_url = settings_api_url
            changed = True

        if changed:
            config.save(update_fields=["admin_numbers", "owner_numbers", "api_url", "updated_at"])

        return config

    return RemoteConfig.objects.create(
        admin_numbers=default_admin_numbers(),
        owner_numbers=default_owner_numbers(),
        api_url=configured_api_base_url(),
        translations=default_translations(),
    )


def normalize_phone(phone):
    raw_phone = str(phone or "").strip()
    if not raw_phone:
        return ""

    digits_only = "".join(symbol for symbol in raw_phone if symbol.isdigit())
    if not digits_only:
        return ""

    if digits_only.startswith("00"):
        digits_only = digits_only[2:]

    if len(digits_only) == 8:
        return f"+993{digits_only}"

    if raw_phone.startswith("+") or digits_only.startswith("993"):
        return f"+{digits_only}"

    return digits_only


def merge_numbers(current_numbers, required_numbers):
    numbers = []
    seen = set()
    for phone in [*(current_numbers or []), *required_numbers]:
        normalized = normalize_phone(phone)
        if normalized and normalized not in seen:
            numbers.append(normalized)
            seen.add(normalized)
    return numbers


class SettingsAPIView(APIView):
    """Возвращает единственную запись RemoteConfig или создаёт её автоматически."""

    permission_classes = [AllowAny]

    def get(self, request):
        """Обрабатывает GET /settings/."""
        try:
            config = get_remote_config()
            serializer = RemoteConfigSerializer(config)
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при получении настроек.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


class OwnerDashboardAPIView(APIView):
    """Data expected by the Flutter owner panel."""

    permission_classes = [AllowAny]

    def get(self, request):
        try:
            config = get_remote_config()
            data = {
                "admins": config.admin_numbers,
                "owners": config.owner_numbers,
                "maintenance_mode": config.maintenance_mode,
                "base_url": config.api_url,
                "stats": {
                    "total_users": Phone.objects.count(),
                    "active_users": Phone.objects.count(),
                    "active_now": 0,
                    "products": Product.objects.count(),
                    "banners": Banner.objects.exclude(image="").count(),
                    "revenue": 0,
                },
            }
            return Response(data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Server error while loading owner dashboard.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


class OwnerUpdateSettingAPIView(APIView):
    """Updates global settings from the Flutter owner panel."""

    permission_classes = [AllowAny]

    def post(self, request):
        try:
            config = get_remote_config()
            owner_phone = normalize_phone(request.data.get("owner_phone"))
            owner_numbers = [normalize_phone(phone) for phone in config.owner_numbers]

            if owner_numbers and owner_phone not in owner_numbers:
                return Response({"detail": "Owner access required."}, status=status.HTTP_403_FORBIDDEN)

            key = request.data.get("key")
            value = request.data.get("value")

            if key == "add_admin":
                phone = normalize_phone(value)
                if not phone:
                    return Response({"detail": "Admin phone is required."}, status=status.HTTP_400_BAD_REQUEST)
                admins = [normalize_phone(phone_number) for phone_number in config.admin_numbers]
                if phone not in admins:
                    admins.append(phone)
                config.admin_numbers = admins
                Phone.objects.get_or_create(phone=phone)
            elif key == "remove_admin":
                phone = normalize_phone(value)
                config.admin_numbers = [
                    phone_number
                    for phone_number in config.admin_numbers
                    if normalize_phone(phone_number) != phone
                ]
            elif key == "maintenance_mode":
                config.maintenance_mode = bool(value)
            elif key in ("base_url", "api_url"):
                api_url = str(value or "").strip().rstrip("/")
                if not api_url:
                    return Response({"detail": "API URL is required."}, status=status.HTTP_400_BAD_REQUEST)
                if is_disallowed_api_url(api_url):
                    return Response({"detail": "This API URL is not allowed."}, status=status.HTTP_400_BAD_REQUEST)
                config.api_url = api_url
            else:
                return Response({"detail": "Unknown setting key."}, status=status.HTTP_400_BAD_REQUEST)

            config.save()
            return Response({"detail": "Settings updated."}, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Server error while updating setting.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
