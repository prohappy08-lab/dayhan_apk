import json

from django.test import TestCase, override_settings
from django.utils import timezone

from .models import Phone


SMS_GATEWAY_TOKEN = "test-token-abcdefghijklmnopqrstuvwxyz123456"


@override_settings(SMS_GATEWAY_TOKEN=SMS_GATEWAY_TOKEN)
class SmsRegistrationTests(TestCase):
    def test_register_does_not_approve_without_incoming_sms(self):
        response = self.client.post(
            "/auth/register",
            data=json.dumps({"phone": "+99365000001"}),
            content_type="application/json",
        )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["status"], "pending")
        self.assertFalse(Phone.objects.filter(phone="+99365000001").exists())

    def test_sms_forwarder_payload_approves_sender_phone(self):
        phone = "+99365000002"
        self.client.post(
            "/auth/register",
            data=json.dumps({"phone": phone}),
            content_type="application/json",
        )

        payload = {
            "sender": phone,
            "message": "DAYHAN",
            "received_at": timezone.now().isoformat(),
            "device_message_id": "sms-forwarder-1",
            "gateway_token": SMS_GATEWAY_TOKEN,
        }
        response = self.client.post(
            "/auth/sms/inbox",
            data=json.dumps(payload),
            content_type="application/json",
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.json()["confirmed_phones"], [phone])
        self.assertTrue(Phone.objects.filter(phone=phone).exists())

    def test_sms_inbox_rejects_missing_token(self):
        response = self.client.post(
            "/auth/sms/inbox",
            data=json.dumps({"sender": "+99365000003", "message": "DAYHAN"}),
            content_type="application/json",
        )

        self.assertEqual(response.status_code, 403)

    def test_sms_inbox_accepts_header_and_query_tokens(self):
        for index, mode in enumerate(("header", "query"), start=1):
            phone = f"+9936500001{index}"
            self.client.post(
                "/auth/register",
                data=json.dumps({"phone": phone}),
                content_type="application/json",
            )
            payload = {
                "from": phone,
                "msg": "REGISTER",
                "time": timezone.now().isoformat(),
                "id": f"sms-{mode}",
            }

            if mode == "header":
                response = self.client.post(
                    "/auth/sms/inbox",
                    data=json.dumps(payload),
                    content_type="application/json",
                    HTTP_X_SMS_GATEWAY_TOKEN=SMS_GATEWAY_TOKEN,
                )
            else:
                response = self.client.post(
                    f"/auth/sms/inbox?token={SMS_GATEWAY_TOKEN}",
                    data=json.dumps(payload),
                    content_type="application/json",
                )

            self.assertEqual(response.status_code, 201)
            self.assertEqual(response.json()["confirmed_phones"], [phone])
