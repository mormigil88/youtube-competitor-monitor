# Импорт воркфлоу в n8n (RU)

Цель: импортировать готовые файлы n8n без ошибок формата.

## Файлы
- `n8n_signal_scout_hourly.json` — лёгкий детектор изменений (HEAD/ETag/Last-Modified/малый GET). Не требует кредов.
- `n8n_full_parse_daily_10.json` — полный прогон в 10:00 (Europe/Istanbul), узлы‑заглушки для дальнейшей привязки к БД/LLM.

Оба файла: UTF‑8 без BOM, ASCII‑имена, без комментариев.

## Импорт через UI
1) Откройте n8n: `http://localhost:5678`
2) В правом верхнем углу: `Create Workflow ▾` → `Import from file`.
3) Выберите JSON файл и подтвердите. Повторите для второго файла.
4) Нажмите `Save`, при необходимости переключите `Active`.
5) Для проверки выполните `Execute Workflow`.

Подсказки:
- Для `Signal Scout` можно задать URL через переменную окружения `DEMO_URL` в n8n (Settings → Variables) или просто отредактировать узел `Set: Demo URL`.
- Для `Full Parse` задайте `OPENAI_API_KEY` в переменных окружения; привязку к БД можно добавить позже (заменив узлы‑заглушки на Postgres‑узлы c кредами).

## Импорт через CLI внутри контейнера n8n
```bash
# Скопируйте файлы в контейнер
docker cp n8n_signal_scout_hourly.json n8n:/tmp/n8n_signal_scout_hourly.json
docker cp n8n_full_parse_daily_10.json n8n:/tmp/n8n_full_parse_daily_10.json

# Импортируйте
docker exec -it n8n n8n import:workflow --input=/tmp/n8n_signal_scout_hourly.json
docker exec -it n8n n8n import:workflow --input=/tmp/n8n_full_parse_daily_10.json
```

## Валидация JSON локально
```bash
jq -e . n8n_signal_scout_hourly.json
jq -e . n8n_full_parse_daily_10.json
```

Если `jq` не установлен: `brew install jq` (macOS) или `apt-get install jq` (Linux).

## Частые причины ошибок импорта
- Файл содержит BOM или комментарии `//` → удалите их.
- Не хватает обязательных полей `name`/`nodes`/`connections` → используйте экспорт из этого репо.
- Неверные типы узлов → убедитесь, что используется стандартный набор `n8n-nodes-base`.
