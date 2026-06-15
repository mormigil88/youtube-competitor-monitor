Цель: при минимальной стоимости понять, что страница ПРЕДПОЛОЖИТЕЛЬНО изменилась.
Узлы n8n:
  1) Cron: ${SCHEDULE_SCOUT_CRON}, TZ=Europe/Istanbul
  2) Postgres: выбрать активные источники (до 3 конкурентов/клиент)
  3) HTTP Request (HEAD или GET c Range: bytes=0-40960)
  4) Функция: сравнить ETag/Last-Modified/хэш первых 40КБ
  5) Если есть изменения → push в очередь (таблица changed_sources_queue)
  6) Если REALTIME_HIGH_ALERTS=true и ресурс = pricing → вызвать /api/sources/:id/refresh
