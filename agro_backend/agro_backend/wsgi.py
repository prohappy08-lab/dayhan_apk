"""WSGI-точка входа для запуска проекта Agro App на сервере."""
import os

from django.core.wsgi import get_wsgi_application


# Django использует этот модуль настроек при запуске WSGI-приложения.
os.environ.setdefault("DJANGO_SETTINGS_MODULE", "agro_backend.settings")

application = get_wsgi_application()
