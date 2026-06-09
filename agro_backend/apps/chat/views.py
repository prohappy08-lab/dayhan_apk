from django.db.models import Max
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.settings_config.views import get_remote_config, normalize_phone

from .models import ChatConversation, ChatMessage
from .serializers import ChatMessageSerializer


def _default_admin_phone():
    config = get_remote_config()
    admin_numbers = [normalize_phone(phone) for phone in config.admin_numbers]
    return next((phone for phone in admin_numbers if phone), "")


def _role_numbers():
    config = get_remote_config()
    return {
        normalize_phone(phone)
        for phone in [*config.admin_numbers, *config.owner_numbers]
        if normalize_phone(phone)
    }


def _read_phone(data, key):
    return normalize_phone(data.get(key))


def _conversation_or_none(user_phone, admin_phone):
    return ChatConversation.objects.filter(user_phone=user_phone, admin_phone=admin_phone).first()


class ChatConversationListAPIView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        admin_phone = _read_phone(request.query_params, "admin_phone") or _default_admin_phone()
        if not admin_phone:
            return Response({"detail": "admin_phone is required."}, status=status.HTTP_400_BAD_REQUEST)

        config = get_remote_config()
        owner_numbers = {normalize_phone(phone) for phone in config.owner_numbers if normalize_phone(phone)}
        queryset = ChatConversation.objects.all() if admin_phone in owner_numbers else ChatConversation.objects.filter(admin_phone=admin_phone)
        conversations = queryset.annotate(last_message_at=Max("messages__created_at")).order_by("-last_message_at", "-updated_at")

        data = []
        for conversation in conversations:
            last_message = conversation.messages.order_by("-created_at").first()
            last_text = last_message.text if last_message else ""
            last_at = last_message.created_at if last_message else conversation.updated_at
            data.append(
                {
                    "id": conversation.id,
                    "phone": conversation.user_phone,
                    "name": conversation.user_phone,
                    "user_phone": conversation.user_phone,
                    "admin_phone": conversation.admin_phone,
                    "lastMsg": last_text,
                    "last_message": last_text,
                    "last_message_at": last_at.isoformat() if last_at else None,
                    "updated_at": conversation.updated_at.isoformat() if conversation.updated_at else None,
                    "unread_count": 0,
                }
            )

        return Response(data, status=status.HTTP_200_OK)


class ChatMessageAPIView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        user_phone = _read_phone(request.query_params, "user_phone")
        admin_phone = _read_phone(request.query_params, "admin_phone") or _default_admin_phone()

        if not user_phone:
            return Response({"detail": "user_phone is required."}, status=status.HTTP_400_BAD_REQUEST)
        if not admin_phone:
            return Response({"detail": "admin_phone is required."}, status=status.HTTP_400_BAD_REQUEST)

        conversation = _conversation_or_none(user_phone, admin_phone)
        if conversation is None:
            return Response([], status=status.HTTP_200_OK)

        messages = conversation.messages.all()
        serializer = ChatMessageSerializer(messages, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)

    def post(self, request):
        user_phone = _read_phone(request.data, "user_phone")
        admin_phone = _read_phone(request.data, "admin_phone") or _default_admin_phone()
        sender_phone = _read_phone(request.data, "sender_phone")
        text = str(request.data.get("text") or "").strip()

        if not user_phone:
            return Response({"detail": "user_phone is required."}, status=status.HTTP_400_BAD_REQUEST)
        if not admin_phone:
            return Response({"detail": "admin_phone is required."}, status=status.HTTP_400_BAD_REQUEST)
        if sender_phone != user_phone and sender_phone not in _role_numbers():
            return Response({"detail": "sender_phone must be user_phone or admin/owner phone."}, status=status.HTTP_400_BAD_REQUEST)
        if not text:
            return Response({"detail": "text is required."}, status=status.HTTP_400_BAD_REQUEST)
        if len(text) > 2000:
            return Response({"detail": "text is too long."}, status=status.HTTP_400_BAD_REQUEST)

        conversation, _created = ChatConversation.objects.get_or_create(
            user_phone=user_phone,
            admin_phone=admin_phone,
        )
        message = ChatMessage.objects.create(
            conversation=conversation,
            sender_phone=sender_phone,
            text=text,
        )
        conversation.save(update_fields=["updated_at"])

        serializer = ChatMessageSerializer(message)
        return Response(serializer.data, status=status.HTTP_201_CREATED)
