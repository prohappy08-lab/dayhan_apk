# Agro App Backend

Agro App Backend — это Django REST API для мобильного приложения на Flutter. Backend хранит товары с фотографиями, баннеры для экранов приложения, глобальные настройки клиента и список разрешённых телефонных номеров.

Проект сделан на Django 5.0, Django REST Framework, SQLite и `django-cors-headers`. Для загрузки изображений используется Pillow, а конфигурация читается из `.env` через `django-environ`.

## Структура папок

```text
agro_backend/
├── manage.py
├── requirements.txt
├── .env.example
├── README_RU.md
├── agro_backend/
│   ├── __init__.py
│   ├── settings.py
│   ├── urls.py
│   └── wsgi.py
├── apps/
│   ├── __init__.py
│   ├── settings_config/
│   ├── products/
│   ├── banners/
│   └── auth_check/
└── media/
    ├── products/
    └── banners/
```

`manage.py` запускает команды Django.

`requirements.txt` содержит точные версии зависимостей.

`.env.example` показывает нужные переменные окружения.

`agro_backend/settings.py` хранит настройки проекта: приложения, SQLite, CORS, media, DRF и чтение `.env`.

`agro_backend/urls.py` подключает маршруты всех приложений и раздачу media-файлов в режиме разработки.

`apps/settings_config` отвечает за глобальные настройки мобильного приложения.

`apps/products` отвечает за товары, фильтрацию, пагинацию, загрузку и удаление изображений.

`apps/banners` отвечает за рекламные баннеры и замену файлов в слотах.

`apps/auth_check` отвечает за проверку телефонного номера в базе.

`media/products` и `media/banners` используются для загруженных изображений.

## Приложения

### settings_config

Модель `RemoteConfig` хранит:

- `admin_numbers` — JSON-список номеров администраторов.
- `owner_numbers` — JSON-список номеров владельцев.
- `api_url` — базовый URL API.
- `translations` — JSON-словарь переводов для `tm` и `ru`.

Если запись отсутствует, endpoint `/settings/` создаёт её автоматически.

### products

Модель `Product` хранит товар:

- название;
- цену;
- описание;
- локацию;
- категорию;
- фото;
- номер пользователя;
- дату создания.

Разрешённые категории: `hemmesi`, `gokOnumler`, `etOnumler`, `tohumlar`.

### banners

Модель `Banner` хранит один баннер для одного слота. Разрешённые слоты: `slot_home_1`, `slot_gok_1`, `slot_et_1`, `slot_tohum_1`.

Если загрузить баннер в уже занятый слот, старый файл удаляется, а новый сохраняется.

### auth_check

Модель `Phone` хранит разрешённые номера телефонов. Endpoint `/auth/check` проверяет, есть ли номер в базе.

## Быстрый запуск

Перейдите в папку проекта:

```powershell
cd agro_backend
```

Создайте виртуальное окружение:

```powershell
python -m venv .venv
```

Активируйте его в Windows PowerShell:

```powershell
.\.venv\Scripts\Activate.ps1
```

Установите зависимости:

```powershell
pip install -r requirements.txt
```

Создайте `.env` из примера:

```powershell
Copy-Item .env.example .env
```

Создайте миграции и таблицы:

```powershell
python manage.py makemigrations
python manage.py migrate
```

Создайте администратора:

```powershell
python manage.py createsuperuser
```

Запустите сервер:

```powershell
python manage.py runserver
```

API будет доступен по адресу:

```text
http://127.0.0.1:8000
```

## Endpoints

### GET /settings/

Возвращает глобальные настройки. Если записи нет, она создаётся автоматически.

Пример ответа:

```json
{
  "admin_numbers": ["+99361234567"],
  "owner_numbers": ["+99365678901"],
  "api_url": "http://127.0.0.1:8000",
  "translations": {
    "tm": {},
    "ru": {}
  }
}
```

### GET /products

Возвращает список всех товаров.

Фильтры:

```text
/products?category=gokOnumler
/products?user_number=+99361234567
/products?_page=1&_limit=10
```

Пример ответа:

```json
[
  {
    "id": 1,
    "name": "Картошка",
    "price": 42.5,
    "description": "Янги хосыл",
    "location": "Ашгабат",
    "category": "gokOnumler",
    "image_url": "http://127.0.0.1:8000/media/products/foto.jpg",
    "user_number": "+99361234567",
    "created_at": "2024-01-15"
  }
]
```

### POST /products

Создаёт новый товар. Запрос должен быть `multipart/form-data`.

Поля:

```text
name
price
description
location
category
user_number
image
```

Пример curl:

```bash
curl -X POST http://127.0.0.1:8000/products \
  -F "name=Картошка" \
  -F "price=42.5" \
  -F "description=Янги хосыл" \
  -F "location=Ашгабат" \
  -F "category=gokOnumler" \
  -F "user_number=+99361234567" \
  -F "image=@foto.jpg"
```

Успешный ответ возвращает созданный объект со статусом `201`.

### DELETE /products/<id>/

Удаляет товар и его изображение.

Пример:

```bash
curl -X DELETE http://127.0.0.1:8000/products/1/
```

Ответ при успехе:

```json
{
  "detail": "Товар удалён."
}
```

Если товар не найден, API вернёт `404`.

### GET /banners/

Возвращает список активных баннеров.

Пример ответа:

```json
[
  {
    "slot_key": "slot_home_1",
    "image_url": "http://127.0.0.1:8000/media/banners/banner.jpg"
  }
]
```

### POST /banners/upload

Загружает баннер в слот. Если слот уже занят, старый файл заменяется.

Поля:

```text
slot_key
image
```

Пример:

```bash
curl -X POST http://127.0.0.1:8000/banners/upload \
  -F "slot_key=slot_home_1" \
  -F "image=@banner.jpg"
```

Успешный ответ:

```json
{
  "slot_key": "slot_home_1",
  "image_url": "http://127.0.0.1:8000/media/banners/banner.jpg"
}
```

### DELETE /banners/clear/<slot_key>/

Очищает слот баннера: удаляет файл и запись из базы.

Пример:

```bash
curl -X DELETE http://127.0.0.1:8000/banners/clear/slot_home_1/
```

Ответ при успехе:

```json
{
  "detail": "Баннер очищен."
}
```

Если слот пустой, API вернёт `404`.

### GET /auth/check?phone=+99361234567

Проверяет наличие номера телефона в базе `Phone`.

Ответ, если номер есть:

```json
{
  "phone": "+99361234567",
  "exists": true,
  "status": "registered"
}
```

Ответ, если номера нет:

```json
{
  "phone": "+99361234567",
  "exists": false,
  "status": "not_found"
}
```

## Работа с медиа файлами

Товары сохраняют изображения в:

```text
media/products/
```

Баннеры сохраняют изображения в:

```text
media/banners/
```

В `settings.py` настроено:

```python
MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"
```

В режиме `DEBUG=True` главный `urls.py` раздаёт media-файлы через `static()`. Поэтому ссылки вида `http://127.0.0.1:8000/media/products/foto.jpg` будут открываться локально.

API проверяет загружаемые файлы через Pillow. Если файл не является изображением, backend вернёт `400`.

## Django Admin

Админка доступна по адресу:

```text
http://127.0.0.1:8000/admin/
```

Через Django Admin можно:

- изменить `RemoteConfig`;
- добавить или удалить товары;
- загрузить или заменить баннеры;
- добавить разрешённые номера телефонов в `Phone`.

Перед входом создайте суперпользователя:

```powershell
python manage.py createsuperuser
```

Все модели зарегистрированы в `admin.py` соответствующих приложений.

## Коды ответов

- `200` — успешный GET или DELETE.
- `201` — успешное создание через POST.
- `400` — неверные данные запроса.
- `404` — объект не найден.
- `500` — внутренняя ошибка сервера.

## Настройки .env

Файл `.env` должен лежать рядом с `manage.py`.

```env
SECRET_KEY=your-secret-key-here
DEBUG=True
API_BASE_URL=http://127.0.0.1:8000
```

`SECRET_KEY` используется Django.

`DEBUG=True` включает режим разработки.

`API_BASE_URL` используется как базовый URL при создании дефолтной записи `RemoteConfig`.
