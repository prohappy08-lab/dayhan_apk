"""Главные маршруты проекта Agro App."""
from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path

from apps.banners.views import BannerLegacyDeleteAPIView, BannerMapAPIView
from apps.settings_config.views import OwnerDashboardAPIView, OwnerUpdateSettingAPIView


urlpatterns = [
    path("admin/", admin.site.urls),
    path("settings/", include("apps.settings_config.urls")),
    path("products/", include("apps.products.urls")),
    path("products", include("apps.products.urls")),
    path("banners/", include("apps.banners.urls")),
    path("banners", include("apps.banners.urls")),
    path("api/banners/", BannerMapAPIView.as_view(), name="api-banners-map"),
    path("api/banners/delete/", BannerLegacyDeleteAPIView.as_view(), name="api-banners-delete"),
    path("owner/dashboard", OwnerDashboardAPIView.as_view(), name="owner-dashboard"),
    path("owner/update-setting", OwnerUpdateSettingAPIView.as_view(), name="owner-update-setting"),
    path("auth/", include("apps.auth_check.urls")),
    path("chat/", include("apps.chat.urls")),
]

# В режиме разработки Django сам раздаёт загруженные изображения из media/.
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
