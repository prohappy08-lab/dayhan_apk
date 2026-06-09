from django.db import models


class ChatConversation(models.Model):
    user_phone = models.CharField(max_length=32, db_index=True)
    admin_phone = models.CharField(max_length=32, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-updated_at"]
        unique_together = ("user_phone", "admin_phone")

    def __str__(self):
        return f"{self.user_phone} -> {self.admin_phone}"


class ChatMessage(models.Model):
    conversation = models.ForeignKey(ChatConversation, related_name="messages", on_delete=models.CASCADE)
    sender_phone = models.CharField(max_length=32, db_index=True)
    text = models.TextField(max_length=2000)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["created_at"]

    def __str__(self):
        return f"{self.sender_phone}: {self.text[:40]}"
