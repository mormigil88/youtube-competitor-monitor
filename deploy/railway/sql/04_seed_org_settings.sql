-- Seed per-tenant settings for Client Org (org_id=2)
INSERT INTO org_settings (org_id, openai_api_key, telegram_chat_id)
VALUES (2, 'YOUR_OPENAI_API_KEY_HERE', 'YOUR_TELEGRAM_CHAT_ID_HERE')
ON CONFLICT (org_id) DO UPDATE SET openai_api_key=EXCLUDED.openai_api_key, telegram_chat_id=EXCLUDED.telegram_chat_id;
