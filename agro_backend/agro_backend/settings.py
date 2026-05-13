"""Основные настройки Django проекта Agro App."""
from pathlib import Path

import environ


# Корневая папка проекта: agro_backend/
BASE_DIR = Path(__file__).resolve().parent.parent

# Настройки окружения читаются из файла .env рядом с manage.py.
env = environ.Env(DEBUG=(bool, True))
environ.Env.read_env(BASE_DIR / ".env")

SECRET_KEY = env("SECRET_KEY", default="django-insecure-agro-app-development-key")
DEBUG = env.bool("DEBUG", default=True)
API_BASE_URL = env("API_BASE_URL", default="http://127.0.0.1:8000")

ALLOWED_HOSTS = ["*"]


# Стандартные приложения Django, сторонние пакеты и локальные apps/.
INSTALLED_APPS = [
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    "corsheaders",
    "rest_framework",
    "apps.settings_config",
    "apps.products",
    "apps.banners",
    "apps.auth_check",
]

MIDDLEWARE = [
    "corsheaders.middleware.CorsMiddleware",
    "django.middleware.security.SecurityMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
]

ROOT_URLCONF = "agro_backend.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.debug",
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]

WSGI_APPLICATION = "agro_backend.wsgi.application"


# SQLite достаточно для локальной разработки и простого мобильного backend.
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.sqlite3",
        "NAME": BASE_DIR / "db.sqlite3",
    }
}


# Валидаторы паролей используются Django Admin и стандартной auth-системой.
AUTH_PASSWORD_VALIDATORS = [
    {
        "NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.MinimumLengthValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.CommonPasswordValidator",
    },
    {
        "NAME": "django.contrib.auth.password_validation.NumericPasswordValidator",
    },
]


LANGUAGE_CODE = "ru-ru"
TIME_ZONE = "Asia/Ashgabat"
USE_I18N = True
USE_TZ = True


STATIC_URL = "static/"

# Медиа файлы товаров и баннеров сохраняются в agro_backend/media/.
MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"

DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

# Для мобильного Flutter-клиента разрешаем запросы с любых origins.
CORS_ALLOW_ALL_ORIGINS = True

# DRF возвращает Decimal как число, чтобы price в JSON был 42.5, а не "42.50".
REST_FRAMEWORK = {
    "COERCE_DECIMAL_TO_STRING": False,
}
