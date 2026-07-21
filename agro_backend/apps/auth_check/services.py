"""Registration helpers for SMS-based phone verification."""
from datetime import timedelta

from django.conf import settings
from django.db import IntegrityError, transaction
from django.db.models import Q
from django.utils import timezone

from apps.settings_config.views import normalize_phone

from .models import IncomingSMS, Phone, SmsRegistrationAttempt


SMS_CLOCK_SKEW_SECONDS = 30
SMS_FUTURE_SKEW_SECONDS = 120


def normalize_sms_body(body):
    return " ".join(str(body or "").strip().upper().split())


def sms_registration_phone():
    return normalize_phone(getattr(settings, "SMS_REGISTRATION_PHONE", "+99372150851"))


def sms_registration_text():
    return normalize_sms_body(getattr(settings, "SMS_REGISTRATION_TEXT", "DAYHAN")) or "DAYHAN"


def accepted_sms_texts():
    texts = getattr(settings, "SMS_REGISTRATION_ALLOWED_TEXTS", ["DAYHAN", "REGISTER"])
    accepted = {normalize_sms_body(text) for text in texts}
    accepted.add(sms_registration_text())
    return {text for text in accepted if text}


def sms_ttl():
    seconds = int(getattr(settings, "SMS_REGISTRATION_TTL_SECONDS", 300) or 300)
    return timedelta(seconds=max(seconds, 60))


def expire_old_attempts(phone=None, now=None):
    now = now or timezone.now()
    queryset = SmsRegistrationAttempt.objects.filter(
        status=SmsRegistrationAttempt.STATUS_PENDING,
        expires_at__lte=now,
    )
    if phone:
        queryset = queryset.filter(phone=phone)
    return queryset.update(status=SmsRegistrationAttempt.STATUS_EXPIRED)


def get_active_attempt(phone, now=None):
    now = now or timezone.now()
    expire_old_attempts(phone=phone, now=now)
    return (
        SmsRegistrationAttempt.objects.filter(
            phone=phone,
            status=SmsRegistrationAttempt.STATUS_PENDING,
            expires_at__gt=now,
        )
        .order_by("-created_at")
        .first()
    )


def create_or_reuse_attempt(phone, requester_ip="", user_agent=""):
    now = timezone.now()
    expire_old_attempts(phone=phone, now=now)

    limit = int(getattr(settings, "SMS_REGISTRATION_RATE_LIMIT_PER_HOUR", 10) or 10)
    if limit > 0:
        recent_since = now - timedelta(hours=1)
        recent_attempts = SmsRegistrationAttempt.objects.filter(created_at__gte=recent_since)
        recent_filter = Q(phone=phone)
        if requester_ip:
            recent_filter |= Q(requester_ip=requester_ip)
        if recent_attempts.filter(recent_filter).count() >= limit:
            return None, "rate_limited"

    try:
        with transaction.atomic():
            existing = (
                SmsRegistrationAttempt.objects.select_for_update()
                .filter(
                    phone=phone,
                    status=SmsRegistrationAttempt.STATUS_PENDING,
                    expires_at__gt=now,
                )
                .order_by("-created_at")
                .first()
            )
            if existing is not None:
                return existing, "pending"

            return (
                SmsRegistrationAttempt.objects.create(
                    phone=phone,
                    requester_ip=requester_ip or None,
                    user_agent=(user_agent or "")[:255],
                    expires_at=now + sms_ttl(),
                ),
                "pending",
            )
    except IntegrityError:
        return get_active_attempt(phone, now=now), "pending"


def confirm_registration_from_sms(phone):
    now = timezone.now()
    recipient_phone = sms_registration_phone()
    min_received_at = now - sms_ttl()
    max_received_at = now + timedelta(seconds=SMS_FUTURE_SKEW_SECONDS)
    accepted_texts = accepted_sms_texts()

    with transaction.atomic():
        attempt = (
            SmsRegistrationAttempt.objects.select_for_update()
            .filter(phone=phone, status=SmsRegistrationAttempt.STATUS_PENDING)
            .order_by("-created_at")
            .first()
        )
        if attempt is None:
            return False

        if attempt.expires_at <= now:
            attempt.status = SmsRegistrationAttempt.STATUS_EXPIRED
            attempt.save(update_fields=["status"])
            return False

        attempt_min_received_at = attempt.created_at - timedelta(seconds=SMS_CLOCK_SKEW_SECONDS)
        valid_received_at = max(min_received_at, attempt_min_received_at)

        sms_queryset = (
            IncomingSMS.objects.select_for_update()
            .filter(
                sender_phone=phone,
                used_at__isnull=True,
                body_normalized__in=accepted_texts,
                received_at__gte=valid_received_at,
                received_at__lte=max_received_at,
            )
            .filter(Q(recipient_phone="") | Q(recipient_phone=recipient_phone))
            .order_by("received_at", "id")
        )
        sms = sms_queryset.first()
        if sms is None:
            return False

        Phone.objects.get_or_create(phone=phone)

        sms.used_at = now
        sms.used_for_phone = phone
        sms.save(update_fields=["used_at", "used_for_phone"])

        attempt.status = SmsRegistrationAttempt.STATUS_APPROVED
        attempt.confirmed_at = now
        attempt.confirmed_sms = sms
        attempt.save(update_fields=["status", "confirmed_at", "confirmed_sms"])
        return True


def seconds_until(dt):
    if not dt:
        return 0
    return max(0, int((dt - timezone.now()).total_seconds()))
