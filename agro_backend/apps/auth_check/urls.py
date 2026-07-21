"""Маршруты приложения auth_check."""
from django.urls import path

from .views import IncomingSMSIngestAPIView, PhoneCheckAPIView, PhoneRegisterAPIView


urlpatterns = [
    path("check", PhoneCheckAPIView.as_view(), name="auth-check"),
    path("register", PhoneRegisterAPIView.as_view(), name="auth-register"),
    path("sms/inbox", IncomingSMSIngestAPIView.as_view(), name="auth-sms-inbox"),
    path("sms/inbox/", IncomingSMSIngestAPIView.as_view(), name="auth-sms-inbox-slash"),
]
