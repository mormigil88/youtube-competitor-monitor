BEGIN;
CREATE TABLE IF NOT EXISTS youtube_channel (
  id SERIAL PRIMARY KEY,
  org_id INTEGER NOT NULL REFERENCES org(id) ON DELETE CASCADE,
  handle TEXT,
  channel_id TEXT UNIQUE,
  title TEXT,
  uploads_playlist_id TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);
CREATE TABLE IF NOT EXISTS youtube_video (
  id SERIAL PRIMARY KEY,
  channel_id TEXT NOT NULL,
  video_id TEXT UNIQUE,
  title TEXT,
  published_at TIMESTAMPTZ,
  duration TEXT,
  view_count BIGINT,
  like_count BIGINT,
  comment_count BIGINT,
  url TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);
COMMIT;
