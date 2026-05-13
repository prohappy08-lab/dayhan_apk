"""Маршруты приложения settings_config."""
from django.urls import path

from .views import SettingsAPIView


urlpatterns = [
    path("", SettingsAPIView.as_view(), name="settings"),
]
