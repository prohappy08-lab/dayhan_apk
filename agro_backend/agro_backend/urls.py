"""Главные маршруты проекта Agro App."""
from django.conf import settings
from django.conf.urls.static import static
from django.contrib import admin
from django.urls import include, path


urlpatterns = [
    path("admin/", admin.site.urls),
    path("settings/", include("apps.settings_config.urls")),
    path("products/", include("apps.products.urls")),
    path("products", include("apps.products.urls")),
    path("banners/", include("apps.banners.urls")),
    path("auth/", include("apps.auth_check.urls")),
]

# В режиме разработки Django сам раздаёт загруженные изображения из media/.
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
