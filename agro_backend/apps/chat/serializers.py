from rest_framework import serializers

from apps.settings_config.views import get_remote_config, normalize_phone

from .models import ChatMessage


def _role_numbers():
    config = get_remote_config()
    return {
        normalize_phone(phone)
        for phone in [*config.admin_numbers, *config.owner_numbers]
        if normalize_phone(phone)
    }


class ChatMessageSerializer(serializers.ModelSerializer):
    user_phone = serializers.CharField(source="conversation.user_phone", read_only=True)
    admin_phone = serializers.CharField(source="conversation.admin_phone", read_only=True)
    is_from_admin = serializers.SerializerMethodField()
    isFromAdmin = serializers.SerializerMethodField()

    class Meta:
        model = ChatMessage
        fields = (
            "id",
            "user_phone",
            "admin_phone",
            "sender_phone",
            "text",
            "created_at",
            "is_from_admin",
            "isFromAdmin",
        )
        read_only_fields = fields

    def get_is_from_admin(self, obj):
        return normalize_phone(obj.sender_phone) in _role_numbers()

    def get_isFromAdmin(self, obj):
        return self.get_is_from_admin(obj)
