# Оставляем в покое внутренности Flutter и его нативных плагинов
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }

# Защита плагина проверки сети connectivity_plus
-keep class dev.fluttercommunity.plus.connectivity.** { *; }

# Если для отправки сообщений или запросов ты используешь Dio
-keep class com.backgroundmedical.dio.** { *; }

# Общая защита для сетевых моделей данных (чтобы JSON не ломался)
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
    @json.JsonProperty <fields>;
}

# Не ругаться на предупреждения при сборке
-dontwarn io.flutter.plugins.**