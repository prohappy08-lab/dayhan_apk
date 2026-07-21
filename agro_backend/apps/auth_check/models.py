"""Модели проверки телефонных номеров."""
from django.db import models
from django.db.models import Q


class Phone(models.Model):
    """Разрешённый номер телефона для входа в мобильное приложение."""

    phone = models.CharField(max_length=32, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["phone"]
        verbose_name = "Phone"
        verbose_name_plural = "Phones"

    def __str__(self):
        """Понятное отображение номера в Django Admin."""
        return self.phone


class IncomingSMS(models.Model):
    """SMS received by the trusted Android gateway phone."""

    source_device_id = models.CharField(max_length=64, default="primary", db_index=True)
    device_message_id = models.CharField(max_length=128, blank=True)
    sender_phone = models.CharField(max_length=32, db_index=True)
    recipient_phone = models.CharField(max_length=32, blank=True, db_index=True)
    body = models.TextField(max_length=1000)
    body_normalized = models.CharField(max_length=160, db_index=True)
    received_at = models.DateTimeField(db_index=True)
    used_at = models.DateTimeField(blank=True, null=True, db_index=True)
    used_for_phone = models.CharField(max_length=32, blank=True, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-received_at", "-id"]
        indexes = [
            models.Index(fields=["sender_phone", "received_at"], name="auth_sms_sender_time_idx"),
            models.Index(fields=["used_for_phone", "used_at"], name="auth_sms_used_phone_idx"),
        ]
        constraints = [
            models.UniqueConstraint(
                fields=["source_device_id", "device_message_id"],
                condition=~Q(device_message_id=""),
                name="auth_sms_device_msg_uniq",
            ),
        ]
        verbose_name = "Incoming SMS"
        verbose_name_plural = "Incoming SMS"

    def __str__(self):
        return f"{self.sender_phone} at {self.received_at:%Y-%m-%d %H:%M:%S}"


class SmsRegistrationAttempt(models.Model):
    """Pending phone registration that must be confirmed by an incoming SMS."""

    STATUS_PENDING = "pending"
    STATUS_APPROVED = "approved"
    STATUS_EXPIRED = "expired"

    STATUS_CHOICES = [
        (STATUS_PENDING, "Pending"),
        (STATUS_APPROVED, "Approved"),
        (STATUS_EXPIRED, "Expired"),
    ]

    phone = models.CharField(max_length=32, db_index=True)
    requester_ip = models.GenericIPAddressField(blank=True, null=True, db_index=True)
    user_agent = models.CharField(max_length=255, blank=True)
    status = models.CharField(max_length=16, choices=STATUS_CHOICES, default=STATUS_PENDING, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField(db_index=True)
    confirmed_at = models.DateTimeField(blank=True, null=True)
    confirmed_sms = models.ForeignKey(
        IncomingSMS,
        blank=True,
        null=True,
        related_name="registration_attempts",
        on_delete=models.SET_NULL,
    )

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["phone", "status"], name="auth_attempt_phone_status_idx"),
            models.Index(fields=["status", "expires_at"], name="auth_attempt_status_exp_idx"),
        ]
        constraints = [
            models.UniqueConstraint(
                fields=["phone"],
                condition=Q(status="pending"),
                name="auth_one_pending_sms_attempt",
            ),
        ]
        verbose_name = "SMS registration attempt"
        verbose_name_plural = "SMS registration attempts"

    def __str__(self):
        return f"{self.phone} ({self.status})"
