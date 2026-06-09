"""Маршруты приложения auth_check."""
from django.urls import path

from .views import PhoneCheckAPIView, PhoneRegisterAPIView


urlpatterns = [
    path("check", PhoneCheckAPIView.as_view(), name="auth-check"),
    path("register", PhoneRegisterAPIView.as_view(), name="auth-register"),
]
