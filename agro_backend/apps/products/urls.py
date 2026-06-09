"""Маршруты приложения products."""
from django.urls import path

from .views import ProductDeleteAPIView, ProductListCreateAPIView


urlpatterns = [
    path("", ProductListCreateAPIView.as_view(), name="products"),
    path("<int:pk>/", ProductDeleteAPIView.as_view(), name="product-delete"),
    path("<int:pk>", ProductDeleteAPIView.as_view(), name="product-delete-no-slash"),
]
