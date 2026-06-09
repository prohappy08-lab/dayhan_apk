from django.contrib import admin

from .models import ChatConversation, ChatMessage


@admin.register(ChatConversation)
class ChatConversationAdmin(admin.ModelAdmin):
    list_display = ("id", "user_phone", "admin_phone", "updated_at", "created_at")
    search_fields = ("user_phone", "admin_phone")
    list_filter = ("created_at", "updated_at")


@admin.register(ChatMessage)
class ChatMessageAdmin(admin.ModelAdmin):
    list_display = ("id", "conversation", "sender_phone", "created_at")
    search_fields = ("sender_phone", "text", "conversation__user_phone", "conversation__admin_phone")
    list_filter = ("created_at",)
