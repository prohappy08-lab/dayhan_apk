#!/usr/bin/env python
"""Командная утилита Django для управления проектом Agro App."""
import os
import sys


def main():
    """Запускает административные команды Django."""
    os.environ.setdefault("DJANGO_SETTINGS_MODULE", "agro_backend.settings")

    try:
        from django.core.management import execute_from_command_line
    except ImportError as exc:
        raise ImportError(
            "Не удалось импортировать Django. Проверьте установку зависимостей."
        ) from exc

    execute_from_command_line(sys.argv)


if __name__ == "__main__":
    main()
