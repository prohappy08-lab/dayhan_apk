"""Маршруты приложения banners."""
from django.urls import path

from .views import BannerClearAPIView, BannerListAPIView, BannerUploadAPIView


urlpatterns = [
    path("", BannerListAPIView.as_view(), name="banners"),
    path("upload", BannerUploadAPIView.as_view(), name="banner-upload"),
    path("clear/<str:slot_key>/", BannerClearAPIView.as_view(), name="banner-clear"),
    path("clear/<str:slot_key>", BannerClearAPIView.as_view(), name="banner-clear-no-slash"),
]
