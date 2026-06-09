from django.urls import path

from .views import ChatConversationListAPIView, ChatMessageAPIView


urlpatterns = [
    path("conversations", ChatConversationListAPIView.as_view(), name="chat-conversations"),
    path("conversations/", ChatConversationListAPIView.as_view(), name="chat-conversations-slash"),
    path("messages", ChatMessageAPIView.as_view(), name="chat-messages"),
    path("messages/", ChatMessageAPIView.as_view(), name="chat-messages-slash"),
]
