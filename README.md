# AI Competitor Monitor — MVP

Этот комплект содержит:
- **schema.sql** — схема БД PostgreSQL
- **n8n_workflow_competitor_monitor.json** — рабочий воркфлоу для n8n
- **openai_extraction_schema.json** — JSON-схема извлечения полей
- **docker-compose.yml** — быстрый запуск Postgres + n8n

## Быстрый старт (локально с Docker)
1. Создайте файл `.env` рядом:
```
POSTGRES_USER=monitor
POSTGRES_PASSWORD=monitor
POSTGRES_DB=monitor
OPENAI_API_KEY=sk-...            # ваш ключ
TZ=Europe/Istanbul
GENERIC_TIMEZONE=Europe/Istanbul
```

2. Поднимите сервисы:
```
docker compose up -d
```

3. Примените схему:
```
docker exec -i db psql -U $POSTGRES_USER -d $POSTGRES_DB < /schema/schema.sql
```
(В compose мы примонтируем папку со схемой внутрь контейнера db как `/schema`.)

4. Откройте n8n: http://localhost:5678 → **Import** → загрузите `n8n_workflow_competitor_monitor.json`.

5. В n8n создайте **Credentials → Postgres** с именем `monitor-db`
   - Host: `db` (имя контейнера)
   - Database: `${POSTGRES_DB}`
   - User: `${POSTGRES_USER}`
   - Password: `${POSTGRES_PASSWORD}`
   - SSL: off (локально)

6. В **Settings → Variables** убедитесь, что доступна переменная окружения `OPENAI_API_KEY`. В узле **HTTP: OpenAI Extract (JSON Schema)** авторизация берётся из `{$env.OPENAI_API_KEY}`.

7. Добавьте первичные данные:
```sql
INSERT INTO org (name) VALUES ('Demo Org');
INSERT INTO competitor (org_id, name, main_site) VALUES (1,'Acme Inc','https://acme.test');
INSERT INTO source (org_id, competitor_id, type, url, frequency_sec) 
VALUES (1,1,'pricing','https://acme.test/pricing', 43200);
```

8. Нажмите **Execute Workflow** (через Manual Trigger) — должны создаться `snapshot`, `extraction`, `change_event` и обновиться `next_run_at`.

## Docker Compose
- Поднимает Postgres и n8n.
- n8n стартует на `:5678` и использует ваш часовой пояс.
- Чтобы пробрасывать `OPENAI_API_KEY` в n8n, переменные из `.env` автоматически наследуются.

## Как это работает
- **Cron** выбирает источники, у которых `next_run_at <= now()`.
- **HTTP: Fetch URL** скачивает страницу.
- **Code: Normalize Text** упрощает HTML → текст.
- **DB: Get Last Snapshot** + **Code: Diff Check** вычисляют хэш и проверяют, было ли изменение.
- При изменении: сохраняем снапшот → зовём OpenAI **Responses** с `response_format: json_schema` → кладём структурированные данные в `extraction` → создаём `change_event` → сдвигаем `next_run_at`.
- Если изменений нет — просто сдвигаем `next_run_at`.

## Настройка стоимости
- Ограничьте длину текста для LLM (в узле стоит `substring(0,15000)`).
- Выносите часто меняющиеся статические поля в парсер без LLM.
- Кэшируйте неизменяемые страницы (сравнивайте `text_hash` до вызова LLM).

## Дальше
- Добавьте **Telegram/Slack** алерты.
- Добавьте **HTML Extract** (Cheerio) или Playwright для SPA.
- Мульти-страничные источники: генерируйте список URL из карты сайта.
- Улучшите дифф (diff-match-patch), храните скриншоты в S3 и кладите ссылки в `snapshot.screenshot_url`.
