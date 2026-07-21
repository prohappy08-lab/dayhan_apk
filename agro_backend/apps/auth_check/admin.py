"""Регистрация Phone в Django Admin."""
from django.contrib import admin

from .models import IncomingSMS, Phone, SmsRegistrationAttempt


@admin.register(Phone)
class PhoneAdmin(admin.ModelAdmin):
    """Удобное отображение разрешённых номеров в админке."""

    list_display = ("id", "phone", "created_at")
    search_fields = ("phone",)


@admin.register(IncomingSMS)
class IncomingSMSAdmin(admin.ModelAdmin):
    list_display = (
        "id",
        "sender_phone",
        "recipient_phone",
        "body_normalized",
        "received_at",
        "used_for_phone",
        "used_at",
    )
    list_filter = ("received_at", "used_at", "source_device_id")
    search_fields = ("sender_phone", "recipient_phone", "body", "device_message_id")
    readonly_fields = ("created_at", "used_at", "used_for_phone")


@admin.register(SmsRegistrationAttempt)
class SmsRegistrationAttemptAdmin(admin.ModelAdmin):
    list_display = ("id", "phone", "status", "created_at", "expires_at", "confirmed_at")
    list_filter = ("status", "created_at", "expires_at", "confirmed_at")
    search_fields = ("phone", "requester_ip")
    readonly_fields = ("created_at", "confirmed_at", "confirmed_sms")
