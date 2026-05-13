"""Маршруты приложения auth_check."""
from django.urls import path

from .views import PhoneCheckAPIView


urlpatterns = [
    path("check", PhoneCheckAPIView.as_view(), name="auth-check"),
]
