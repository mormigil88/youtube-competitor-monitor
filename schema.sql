-- schema.sql — Postgres schema for AI-driven competitor monitoring MVP
-- Safe to run on a fresh DB. Uses pgcrypto for UUID v4 generation if desired (optional).

-- Recommended extensions (optional):
-- CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
-- CREATE EXTENSION IF NOT EXISTS pgcrypto;

BEGIN;

-- Organizations & users (multi-tenant)
CREATE TABLE IF NOT EXISTS org (
  id            SERIAL PRIMARY KEY,
  name          TEXT NOT NULL,
  created_at    TIMESTAMP WITH TIME ZONE DEFAULT now()
);

CREATE TABLE IF NOT EXISTS app_user (
  id            SERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  email         TEXT UNIQUE NOT NULL,
  display_name  TEXT,
  created_at    TIMESTAMP WITH TIME ZONE DEFAULT now()
);

CREATE TABLE IF NOT EXISTS subscription (
  id            SERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  plan          TEXT NOT NULL, -- start/pro/scale
  executions_quota INTEGER NOT NULL DEFAULT 2500,
  renews_at     TIMESTAMP WITH TIME ZONE,
  created_at    TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Core domain
CREATE TABLE IF NOT EXISTS competitor (
  id            SERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  name          TEXT NOT NULL,
  main_site     TEXT,           -- primary website
  socials       JSONB,          -- { "tg": "...", "yt": "...", "ig": "..." }
  founding_year INTEGER,
  registry_info JSONB,          -- permits, legal ids
  notes         TEXT,
  created_at    TIMESTAMP WITH TIME ZONE DEFAULT now()
);
CREATE INDEX IF NOT EXISTS competitor_org_idx ON competitor(org_id);

CREATE TABLE IF NOT EXISTS source (
  id            SERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  competitor_id INTEGER NOT NULL REFERENCES competitor(id) ON DELETE CASCADE,
  type          TEXT NOT NULL,   -- "website","blog","pricing","jobs","reviews","social","ads_lib"
  url           TEXT NOT NULL,
  frequency_sec INTEGER NOT NULL DEFAULT 43200, -- 12h
  next_run_at   TIMESTAMP WITH TIME ZONE DEFAULT now(),
  selector_hints JSONB, -- optional CSS/xpaths to focus
  is_active     BOOLEAN NOT NULL DEFAULT true,
  created_at    TIMESTAMP WITH TIME ZONE DEFAULT now()
);
CREATE INDEX IF NOT EXISTS source_due_idx ON source(org_id, is_active, next_run_at);

CREATE TABLE IF NOT EXISTS snapshot (
  id            BIGSERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  source_id     INTEGER NOT NULL REFERENCES source(id) ON DELETE CASCADE,
  fetched_at    TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  status_code   INTEGER,
  content_type  TEXT,
  url_final     TEXT,
  html          TEXT,     -- raw html (optional, can be NULL if too big)
  text          TEXT,     -- extracted main text
  text_hash     TEXT,     -- sha256 of text
  screenshot_url TEXT,    -- if you store screenshots in S3
  meta          JSONB     -- headers, timing, etc.
);
CREATE INDEX IF NOT EXISTS snapshot_source_time_idx ON snapshot(source_id, fetched_at DESC);
CREATE INDEX IF NOT EXISTS snapshot_text_hash_idx ON snapshot(text_hash);

CREATE TABLE IF NOT EXISTS extraction (
  id            BIGSERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  snapshot_id   BIGINT NOT NULL REFERENCES snapshot(id) ON DELETE CASCADE,
  schema_version TEXT NOT NULL DEFAULT 'v1',
  data          JSONB NOT NULL,           -- normalized fields per schema.json
  created_at    TIMESTAMP WITH TIME ZONE DEFAULT now()
);

CREATE TABLE IF NOT EXISTS change_event (
  id            BIGSERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  source_id     INTEGER NOT NULL REFERENCES source(id) ON DELETE CASCADE,
  prev_snapshot BIGINT,
  curr_snapshot BIGINT NOT NULL REFERENCES snapshot(id) ON DELETE CASCADE,
  diff_summary  TEXT,
  severity      TEXT CHECK (severity IN ('low','medium','high')) DEFAULT 'low',
  created_at    TIMESTAMP WITH TIME ZONE DEFAULT now()
);

CREATE TABLE IF NOT EXISTS insight (
  id            BIGSERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  competitor_id INTEGER NOT NULL REFERENCES competitor(id) ON DELETE CASCADE,
  kind          TEXT,                -- "pricing_change","new_offer","marketing","product","hiring"
  text          TEXT NOT NULL,       -- brief conclusion
  evidence_refs JSONB,               -- [{snapshot_id, anchor}]
  created_at    TIMESTAMP WITH TIME ZONE DEFAULT now()
);

CREATE TABLE IF NOT EXISTS alert (
  id            BIGSERIAL PRIMARY KEY,
  org_id        INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  event_id      BIGINT NOT NULL REFERENCES change_event(id) ON DELETE CASCADE,
  channel       TEXT NOT NULL,       -- "telegram","email","slack","webhook"
  delivered_at  TIMESTAMP WITH TIME ZONE,
  payload       JSONB
);

-- Helpful views
CREATE OR REPLACE VIEW last_snapshot AS
SELECT DISTINCT ON (source_id)
  source_id, id AS snapshot_id, fetched_at, text_hash
FROM snapshot
ORDER BY source_id, fetched_at DESC;

COMMIT;

-- Seed example (optional)
-- INSERT INTO org (name) VALUES ('Demo Org');
-- INSERT INTO app_user (org_id,email,display_name) VALUES (1,'founder@example.com','Founder');
-- INSERT INTO competitor (org_id,name,main_site) VALUES (1,'Acme Inc','https://acme.test');
-- INSERT INTO source (org_id,competitor_id,type,url,frequency_sec) VALUES (1,1,'pricing','https://acme.test/pricing',43200);
