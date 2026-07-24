"""Сериализаторы приложения проверки телефона."""
import hashlib
from datetime import datetime, timezone as datetime_timezone

from django.utils.dateparse import parse_datetime
from django.utils import timezone
from rest_framework import serializers

from apps.settings_config.views import normalize_phone

from .models import IncomingSMS, Phone, SmsRegistrationAttempt
from .services import normalize_sms_body


class PhoneSerializer(serializers.ModelSerializer):
    """Сериализует разрешённые номера для Django Admin/API-расширений."""

    class Meta:
        model = Phone
        fields = ("id", "phone", "created_at")
        read_only_fields = ("id", "created_at")


class PhoneCheckSerializer(serializers.Serializer):
    """Описывает формат ответа GET /auth/check."""

    phone = serializers.CharField()
    user_phone = serializers.CharField(allow_blank=True)
    exists = serializers.BooleanField()
    status = serializers.CharField()
    sms_to = serializers.CharField(required=False, allow_blank=True)
    sms_text = serializers.CharField(required=False, allow_blank=True)
    expires_at = serializers.CharField(required=False, allow_blank=True, allow_null=True)
    expires_in_seconds = serializers.IntegerField(required=False)
    detail = serializers.CharField(required=False, allow_blank=True)


class IncomingSMSSerializer(serializers.ModelSerializer):
    class Meta:
        model = IncomingSMS
        fields = (
            "id",
            "source_device_id",
            "device_message_id",
            "sender_phone",
            "recipient_phone",
            "body",
            "body_normalized",
            "received_at",
            "used_at",
            "used_for_phone",
            "created_at",
        )
        read_only_fields = fields


class SmsRegistrationAttemptSerializer(serializers.ModelSerializer):
    class Meta:
        model = SmsRegistrationAttempt
        fields = (
            "id",
            "phone",
            "requester_ip",
            "status",
            "created_at",
            "expires_at",
            "confirmed_at",
            "confirmed_sms",
        )
        read_only_fields = fields


class IncomingSMSItemSerializer(serializers.Serializer):
    source_device_id = serializers.CharField(required=False, allow_blank=True, max_length=64)
    device_message_id = serializers.CharField(required=False, allow_blank=True, max_length=128)
    sender = serializers.CharField(required=False, allow_blank=True, max_length=64)
    sender_phone = serializers.CharField(required=False, allow_blank=True, max_length=64)
    recipient_phone = serializers.CharField(required=False, allow_blank=True, max_length=64)
    body = serializers.CharField(required=False, allow_blank=True, max_length=1000)
    received_at = serializers.CharField(required=False, allow_blank=True)
    received_at_ms = serializers.IntegerField(required=False, min_value=0)

    def to_internal_value(self, data):
        if isinstance(data, dict):
            data = data.copy()

            if not data.get("sender_phone") and not data.get("sender"):
                data["sender_phone"] = (
                    data.get("in-number")
                    or data.get("from")
                    or data.get("from_number")
                    or data.get("phone")
                    or data.get("address")
                    or data.get("originator")
                )

            if not data.get("body"):
                data["body"] = (
                    data.get("message")
                    or data.get("msg")
                    or data.get("text")
                    or data.get("sms")
                )

            if not data.get("received_at") and data.get("received_at_ms") is None:
                data["received_at"] = data.get("time") or data.get("date") or data.get("timestamp")

            if not data.get("device_message_id"):
                data["device_message_id"] = data.get("id") or data.get("message_id") or data.get("sms_id") or ""

            if not data.get("source_device_id"):
                data["source_device_id"] = (
                    data.get("in-sim")
                    or data.get("sim")
                    or data.get("sim_slot")
                    or data.get("filter-name")
                    or data.get("filter_name")
                    or ""
                )

        return super().to_internal_value(data)

    def validate(self, attrs):
        sender_phone = normalize_phone(attrs.get("sender_phone") or attrs.get("sender"))
        if not sender_phone:
            raise serializers.ValidationError({"sender_phone": "Sender phone is required."})

        body_normalized = normalize_sms_body(attrs.get("body"))
        if not body_normalized:
            raise serializers.ValidationError({"body": "SMS body is required."})

        received_at = self._parse_received_at(attrs.get("received_at"), attrs.get("received_at_ms"))

        attrs["sender_phone"] = sender_phone
        attrs["recipient_phone"] = normalize_phone(attrs.get("recipient_phone"))
        attrs["body_normalized"] = body_normalized
        attrs["received_at"] = received_at
        source_device_id = (attrs.get("source_device_id") or "primary").strip() or "primary"
        device_message_id = (attrs.get("device_message_id") or "").strip()
        if not device_message_id:
            device_message_id = self._auto_device_message_id(
                source_device_id=source_device_id,
                sender_phone=sender_phone,
                body_normalized=body_normalized,
                received_at=received_at,
            )

        attrs["source_device_id"] = source_device_id
        attrs["device_message_id"] = device_message_id
        return attrs

    def _auto_device_message_id(self, source_device_id, sender_phone, body_normalized, received_at):
        raw = "|".join(
            [
                source_device_id,
                sender_phone,
                body_normalized,
                received_at.isoformat(),
            ]
        )
        return hashlib.sha256(raw.encode("utf-8")).hexdigest()

    def _parse_received_at(self, raw_received_at, raw_received_at_ms=None):
        if raw_received_at_ms is not None:
            return datetime.fromtimestamp(raw_received_at_ms / 1000, tz=datetime_timezone.utc)

        if raw_received_at in (None, ""):
            return timezone.now()

        if isinstance(raw_received_at, datetime):
            parsed = raw_received_at
        else:
            raw_text = str(raw_received_at).strip()
            numeric_text = raw_text.replace(".", "", 1)
            if numeric_text.isdigit():
                timestamp = float(raw_text)
                if timestamp > 1_000_000_000_000:
                    timestamp = timestamp / 1000
                parsed = datetime.fromtimestamp(timestamp, tz=datetime_timezone.utc)
            else:
                parsed = parse_datetime(raw_text)
                if parsed is None:
                    for fmt in (
                        "%Y-%m-%d %H:%M:%S",
                        "%Y-%m-%d %H:%M",
                        "%d.%m.%Y %H:%M:%S",
                        "%d.%m.%Y %H:%M",
                        "%d/%m/%Y %H:%M:%S",
                        "%d/%m/%Y %H:%M",
                    ):
                        try:
                            parsed = datetime.strptime(raw_text, fmt)
                            break
                        except ValueError:
                            continue
                if parsed is None:
                    return timezone.now()

        if timezone.is_naive(parsed):
            parsed = timezone.make_aware(parsed, timezone.get_current_timezone())
        return parsed


class IncomingSMSBatchSerializer(serializers.Serializer):
    messages = IncomingSMSItemSerializer(many=True)
