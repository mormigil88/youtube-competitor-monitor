Узлы n8n:
  1) Cron: ${SCHEDULE_FULL_CRON}, TZ=Europe/Istanbul
  2) Выбрать все записи из changed_sources_queue (или все активные, если очередь пуста)
  3) Полный GET → очистка DOM → извлечение (pricing/offers/hiring/usp/tech/channels)
  4) Diff с предыдущим снапшотом → оценка severity
  5) Создать change_event
  6) Если severity='high' → POST /api/alerts/telegram
  7) Очистить processed из changed_sources_queue
Примечание: это обеспечивает «всё готово к 10:00».
