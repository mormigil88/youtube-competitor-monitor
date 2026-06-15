BEGIN;
CREATE TABLE IF NOT EXISTS script (
  id BIGSERIAL PRIMARY KEY,
  org_id INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  source_kind TEXT NOT NULL,             -- 'youtube' | 'web' | 'mixed'
  source_refs JSONB,                     -- [{video_id,url},{page_url}] etc.
  input_json JSONB NOT NULL,             -- вход Codex (niche/brand/geo/offer/keystone_event/constraints)
  output_json JSONB,                     -- массив сценариев в формате ТЗ
  created_at TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX IF NOT EXISTS script_org_idx ON script(org_id);
COMMIT;

