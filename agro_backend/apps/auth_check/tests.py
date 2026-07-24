import json

from django.test import TestCase, override_settings
from django.utils import timezone

from .models import IncomingSMS, Phone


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
        sms = IncomingSMS.objects.get(sender_phone=phone)
        self.assertTrue(sms.device_message_id)

    def test_sms_forwarder_payload_without_id_is_deduplicated(self):
        phone = "+99365000004"
        received_at = timezone.now().isoformat()
        self.client.post(
            "/auth/register",
            data=json.dumps({"phone": phone}),
            content_type="application/json",
        )

        payload = {
            "sender": "{in-number}".replace("{in-number}", phone),
            "message": "{msg}".replace("{msg}", "DAYHAN"),
            "received_at": "{time}".replace("{time}", received_at),
            "source_device_id": "{in-sim}".replace("{in-sim}", "SIM1"),
            "filter_name": "{filter-name}".replace("{filter-name}", "dayhan-register"),
            "gateway_token": SMS_GATEWAY_TOKEN,
        }

        first_response = self.client.post(
            "/auth/sms/inbox",
            data=json.dumps(payload),
            content_type="application/json",
        )
        second_response = self.client.post(
            "/auth/sms/inbox",
            data=json.dumps(payload),
            content_type="application/json",
        )

        self.assertEqual(first_response.status_code, 201)
        self.assertEqual(first_response.json()["stored"], 1)
        self.assertEqual(second_response.status_code, 201)
        self.assertEqual(second_response.json()["stored"], 0)
        self.assertEqual(second_response.json()["duplicates"], 1)
        self.assertEqual(IncomingSMS.objects.filter(sender_phone=phone).count(), 1)

    def test_recent_sms_before_pending_attempt_can_confirm_registration(self):
        phone = "+99365000005"
        payload = {
            "sender": phone,
            "message": "DAYHAN",
            "received_at": timezone.now().isoformat(),
            "source_device_id": "SIM1-dayhan-register",
            "gateway_token": SMS_GATEWAY_TOKEN,
        }

        inbox_response = self.client.post(
            "/auth/sms/inbox",
            data=json.dumps(payload),
            content_type="application/json",
        )
        register_response = self.client.post(
            "/auth/register",
            data=json.dumps({"phone": phone}),
            content_type="application/json",
        )

        self.assertEqual(inbox_response.status_code, 201)
        self.assertEqual(register_response.status_code, 200)
        self.assertEqual(register_response.json()["status"], "approved")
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

    def test_sms_inbox_accepts_misspelled_gateway_header(self):
        phone = "+99365000030"
        self.client.post(
            "/auth/register",
            data=json.dumps({"phone": phone}),
            content_type="application/json",
        )
        payload = {
            "sender": phone,
            "message": "DAYHAN",
            "received_at": timezone.now().isoformat(),
            "source_device_id": "SIM1-dayhan-register",
        }

        response = self.client.post(
            "/auth/sms/inbox",
            data=json.dumps(payload),
            content_type="application/json",
            HTTP_X_SMS_GATEWAY_TOKE=SMS_GATEWAY_TOKEN,
        )

        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.json()["confirmed_phones"], [phone])
