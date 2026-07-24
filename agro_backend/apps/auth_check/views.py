"""APIView для проверки и регистрации телефонных номеров."""
import secrets

from django.conf import settings
from django.db import IntegrityError
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.settings_config.views import get_remote_config, normalize_phone

from .models import IncomingSMS, Phone, SmsRegistrationAttempt
from .serializers import IncomingSMSBatchSerializer, PhoneCheckSerializer
from .services import (
    accepted_sms_texts,
    confirm_registration_from_sms,
    create_or_reuse_attempt,
    get_active_attempt,
    seconds_until,
    sms_registration_phone,
    sms_registration_text,
)


def _client_ip(request):
    forwarded_for = request.META.get("HTTP_X_FORWARDED_FOR", "")
    if forwarded_for:
        return forwarded_for.split(",", 1)[0].strip()
    return request.META.get("REMOTE_ADDR") or None


def _base_phone_status(phone, exists, status_value, attempt=None, detail=""):
    expires_at = attempt.expires_at if attempt is not None else None
    return {
        "phone": phone,
        "user_phone": phone if exists else "",
        "exists": exists,
        "status": status_value,
        "sms_to": sms_registration_phone(),
        "sms_text": sms_registration_text(),
        "expires_at": expires_at.isoformat() if expires_at else "",
        "expires_in_seconds": seconds_until(expires_at),
        "detail": detail,
    }


def build_phone_status(phone):
    config = get_remote_config()
    role_numbers = {
        normalize_phone(role_phone)
        for role_phone in [*config.admin_numbers, *config.owner_numbers]
    }
    if Phone.objects.filter(phone=phone).exists() or phone in role_numbers:
        return _base_phone_status(phone, exists=True, status_value="approved")

    confirm_registration_from_sms(phone)
    if Phone.objects.filter(phone=phone).exists():
        return _base_phone_status(phone, exists=True, status_value="approved")

    active_attempt = get_active_attempt(phone)
    if active_attempt is not None:
        return _base_phone_status(phone, exists=False, status_value="pending", attempt=active_attempt)

    latest_attempt = SmsRegistrationAttempt.objects.filter(phone=phone).order_by("-created_at").first()
    if latest_attempt is not None and latest_attempt.status == SmsRegistrationAttempt.STATUS_EXPIRED:
        return _base_phone_status(
            phone,
            exists=False,
            status_value="expired",
            detail="SMS registration window expired.",
        )

    return _base_phone_status(phone, exists=False, status_value="pending")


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
    """Creates a pending SMS registration attempt without approving it."""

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
            if phone_status["exists"]:
                serializer = PhoneCheckSerializer(phone_status)
                return Response(serializer.data, status=status.HTTP_200_OK)

            attempt, attempt_status = create_or_reuse_attempt(
                phone=phone,
                requester_ip=_client_ip(request),
                user_agent=request.META.get("HTTP_USER_AGENT", ""),
            )
            if attempt_status == "rate_limited":
                return Response(
                    _base_phone_status(
                        phone,
                        exists=False,
                        status_value="rate_limited",
                        detail="Too many SMS registration attempts. Try again later.",
                    ),
                    status=status.HTTP_429_TOO_MANY_REQUESTS,
                )

            confirm_registration_from_sms(phone)
            phone_status = build_phone_status(phone)

            serializer = PhoneCheckSerializer(phone_status)
            return Response(serializer.data, status=status.HTTP_200_OK)
        except Exception as exc:
            return Response(
                {"detail": "Ошибка сервера при регистрации телефона.", "error": str(exc)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )


class IncomingSMSIngestAPIView(APIView):
    """Accepts incoming SMS batches from the trusted Android gateway."""

    permission_classes = [AllowAny]

    def post(self, request):
        request_data = request.data if isinstance(request.data, dict) else {}
        expected_token = str(getattr(settings, "SMS_GATEWAY_TOKEN", "") or "")
        provided_token = str(
            request.headers.get("X-SMS-GATEWAY-TOKEN")
            or request.headers.get("X-SMS-GATEWAY-TOKE")
            or request_data.get("gateway_token")
            or request_data.get("gatewayToken")
            or request_data.get("sms_gateway_token")
            or request_data.get("token")
            or request.query_params.get("token")
            or ""
        )
        if not expected_token:
            return Response(
                {"detail": "SMS gateway token is not configured."},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )
        if not secrets.compare_digest(provided_token, expected_token):
            return Response({"detail": "Invalid SMS gateway token."}, status=status.HTTP_403_FORBIDDEN)

        raw_messages = request_data.get("messages", request.data)
        if isinstance(raw_messages, dict):
            raw_messages = [raw_messages]
        if not isinstance(raw_messages, list):
            return Response({"detail": "messages must be a list."}, status=status.HTTP_400_BAD_REQUEST)

        source_device_id = (
            request_data.get("source_device_id")
            or request.headers.get("X-SMS-DEVICE-ID")
            or "primary"
        )
        messages = []
        for message in raw_messages:
            if not isinstance(message, dict):
                return Response({"detail": "Every message must be an object."}, status=status.HTTP_400_BAD_REQUEST)
            item = dict(message)
            item.setdefault("source_device_id", source_device_id)
            messages.append(item)

        serializer = IncomingSMSBatchSerializer(data={"messages": messages})
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        stored = 0
        duplicates = 0
        confirmed_phones = set()
        accepted_texts = accepted_sms_texts()

        for item in serializer.validated_data["messages"]:
            lookup = {
                "source_device_id": item["source_device_id"],
                "device_message_id": item["device_message_id"],
            }
            defaults = {
                "sender_phone": item["sender_phone"],
                "recipient_phone": item["recipient_phone"],
                "body": item["body"],
                "body_normalized": item["body_normalized"],
                "received_at": item["received_at"],
            }

            try:
                if item["device_message_id"]:
                    sms, created = IncomingSMS.objects.get_or_create(defaults=defaults, **lookup)
                else:
                    duplicate = IncomingSMS.objects.filter(
                        source_device_id=item["source_device_id"],
                        sender_phone=item["sender_phone"],
                        body_normalized=item["body_normalized"],
                        received_at=item["received_at"],
                    ).exists()
                    if duplicate:
                        created = False
                        sms = None
                    else:
                        sms = IncomingSMS.objects.create(**lookup, **defaults)
                        created = True
            except IntegrityError:
                created = False
                sms = None

            if created and sms is not None:
                stored += 1
                if sms.body_normalized in accepted_texts and confirm_registration_from_sms(sms.sender_phone):
                    confirmed_phones.add(sms.sender_phone)
            else:
                duplicates += 1
                if item["body_normalized"] in accepted_texts and confirm_registration_from_sms(item["sender_phone"]):
                    confirmed_phones.add(item["sender_phone"])

        return Response(
            {
                "stored": stored,
                "duplicates": duplicates,
                "confirmed_phones": sorted(confirmed_phones),
            },
            status=status.HTTP_201_CREATED,
        )
