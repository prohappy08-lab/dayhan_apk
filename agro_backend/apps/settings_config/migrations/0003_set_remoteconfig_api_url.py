from django.conf import settings
from django.db import migrations


def set_remote_config_api_url(apps, schema_editor):
    RemoteConfig = apps.get_model("settings_config", "RemoteConfig")
    api_url = str(getattr(settings, "API_BASE_URL", "http://5.180.42.145") or "").strip().rstrip("/")
    if api_url:
        RemoteConfig.objects.exclude(api_url=api_url).update(api_url=api_url)


class Migration(migrations.Migration):

    dependencies = [
        ("settings_config", "0002_alter_remoteconfig_api_url"),
    ]

    operations = [
        migrations.RunPython(set_remote_config_api_url, migrations.RunPython.noop),
    ]
