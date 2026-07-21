"""Основные настройки Django проекта Agro App."""
import os
import secrets
from pathlib import Path

import environ


# Корневая папка проекта: agro_backend/
BASE_DIR = Path(__file__).resolve().parent.parent

# Настройки окружения читаются из файла .env рядом с manage.py.
env = environ.Env(
    DEBUG=(bool, True),
    POSTGRES_CONN_MAX_AGE=(int, 60),
    POSTGRES_CONNECT_TIMEOUT=(int, 5),
)
environ.Env.read_env(BASE_DIR / ".env")


def get_or_create_sms_gateway_token():
    token = env("SMS_GATEWAY_TOKEN", default="").strip()
    if token:
        return token

    token = secrets.token_urlsafe(48)
    os.environ.setdefault("SMS_GATEWAY_TOKEN", token)

    env_file = BASE_DIR / ".env"
    try:
        current_content = env_file.read_text(encoding="utf-8") if env_file.exists() else ""
        lines = current_content.splitlines()
        found_token_line = False
        changed = False
        for index, line in enumerate(lines):
            if line.strip().startswith("SMS_GATEWAY_TOKEN="):
                found_token_line = True
                if not line.split("=", 1)[1].strip():
                    lines[index] = f"SMS_GATEWAY_TOKEN={token}"
                    changed = True
        if not found_token_line:
            lines.append(f"SMS_GATEWAY_TOKEN={token}")
            changed = True
        if changed:
            env_file.write_text("\n".join(lines) + "\n", encoding="utf-8")
    except OSError:
        pass

    return token

SECRET_KEY = env("SECRET_KEY", default="django-insecure-agro-app-development-key")
DEBUG = env.bool("DEBUG", default=True)
API_BASE_URL = env("API_BASE_URL", default="http://5.180.42.145").strip().rstrip("/")
SMS_REGISTRATION_PHONE = env("SMS_REGISTRATION_PHONE", default="+99372150851")
SMS_REGISTRATION_TEXT = env("SMS_REGISTRATION_TEXT", default="DAYHAN")
SMS_REGISTRATION_ALLOWED_TEXTS = env.list(
    "SMS_REGISTRATION_ALLOWED_TEXTS",
    default=["DAYHAN", "REGISTER"],
)
SMS_REGISTRATION_TTL_SECONDS = env.int("SMS_REGISTRATION_TTL_SECONDS", default=300)
SMS_REGISTRATION_RATE_LIMIT_PER_HOUR = env.int("SMS_REGISTRATION_RATE_LIMIT_PER_HOUR", default=10)
SMS_GATEWAY_TOKEN = get_or_create_sms_gateway_token()

ALLOWED_HOSTS = env.list("ALLOWED_HOSTS", default=["*"])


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
    "apps.chat",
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


DATABASE_URL = env("DATABASE_URL", default="")
DB_ENGINE = env("DB_ENGINE", default="postgresql").lower()

if DATABASE_URL:
    DATABASES = {"default": env.db("DATABASE_URL")}
elif DB_ENGINE in {"sqlite", "sqlite3"}:
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.sqlite3",
            "NAME": env("SQLITE_NAME", default=str(BASE_DIR / "db.sqlite3")),
        }
    }
else:
    POSTGRES_OPTIONS = {
        "connect_timeout": env.int("POSTGRES_CONNECT_TIMEOUT", default=5),
    }
    POSTGRES_SSLMODE = env("POSTGRES_SSLMODE", default="")
    if POSTGRES_SSLMODE:
        POSTGRES_OPTIONS["sslmode"] = POSTGRES_SSLMODE

    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.postgresql",
            "NAME": env("POSTGRES_DB", default="agro_backend"),
            "USER": env("POSTGRES_USER", default="agro_user"),
            "PASSWORD": env("POSTGRES_PASSWORD", default=""),
            "HOST": env("POSTGRES_HOST", default="5.180.42.145"),
            "PORT": env("POSTGRES_PORT", default="5432"),
            "CONN_MAX_AGE": env.int("POSTGRES_CONN_MAX_AGE", default=60),
        }
    }
    if POSTGRES_OPTIONS:
        DATABASES["default"]["OPTIONS"] = POSTGRES_OPTIONS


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
