#!/usr/bin/env bash
set -euo pipefail
YTK="${YOUTUBE_API_KEY:-}"
[ -z "$YTK" ] && { echo "YOUTUBE_API_KEY is not set" >&2; exit 1; }
ORG_ID=2
channels=("@doctorzubareva" "@reginadoctor" "@diadoctorlebedeva" "@irinabaranova" "@gastrosmile")
if [ "$#" -gt 0 ]; then channels=("$@"); fi
for h in "${channels[@]}"; do
  echo "Handle: $h" >&2
  HSTRIP=${h#@}
  CH_JSON=$(curl -sS "https://www.googleapis.com/youtube/v3/channels?part=id,snippet,contentDetails&forHandle=${HSTRIP}&key=${YTK}")
  CID=$(echo "$CH_JSON" | jq -r '.items[0].id // empty')
  TITLE=$(echo "$CH_JSON" | jq -r '.items[0].snippet.title // empty' | sed "s/'/''/g")
  UPL=$(echo "$CH_JSON" | jq -r '.items[0].contentDetails.relatedPlaylists.uploads // empty')
  [ -z "$CID" ] && { echo "WARN: cannot resolve $h" >&2; continue; }
  cat > /tmp/yt_ins.sql <<SQL
INSERT INTO youtube_channel (org_id, handle, channel_id, title, uploads_playlist_id)
VALUES (${ORG_ID}, '$h', '$CID', '$TITLE', '$UPL')
ON CONFLICT (channel_id) DO UPDATE SET title=EXCLUDED.title, uploads_playlist_id=EXCLUDED.uploads_playlist_id;
SQL
  docker exec -i db bash -lc 'psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f -' < /tmp/yt_ins.sql
  # Fetch latest items
  PI_JSON=$(curl -sS "https://www.googleapis.com/youtube/v3/playlistItems?part=contentDetails&playlistId=${UPL}&maxResults=10&key=${YTK}")
  mapfile -t IDS < <(echo "$PI_JSON" | jq -r '.items[].contentDetails.videoId')
  for VID in "${IDS[@]}"; do
    V_JSON=$(curl -sS "https://www.googleapis.com/youtube/v3/videos?part=snippet,contentDetails,statistics&id=${VID}&key=${YTK}")
    VTITLE=$(echo "$V_JSON" | jq -r '.items[0].snippet.title // ""' | sed "s/'/''/g")
    VPUB=$(echo "$V_JSON" | jq -r '.items[0].snippet.publishedAt // ""')
    VDU=$(echo "$V_JSON" | jq -r '.items[0].contentDetails.duration // ""')
    VIEWS=$(echo "$V_JSON" | jq -r '.items[0].statistics.viewCount // "0"')
    LIKES=$(echo "$V_JSON" | jq -r '.items[0].statistics.likeCount // "0"')
    COMMS=$(echo "$V_JSON" | jq -r '.items[0].statistics.commentCount // "0"')
    URL="https://www.youtube.com/watch?v=${VID}"
    cat > /tmp/yt_vid.sql <<SQL
INSERT INTO youtube_video (channel_id, video_id, title, published_at, duration, view_count, like_count, comment_count, url)
VALUES ('${CID}', '${VID}', '${VTITLE}', '${VPUB}', '${VDU}', ${VIEWS}, ${LIKES}, ${COMMS}, '${URL}')
ON CONFLICT (video_id) DO UPDATE SET
  title=EXCLUDED.title,
  published_at=EXCLUDED.published_at,
  duration=EXCLUDED.duration,
  view_count=EXCLUDED.view_count,
  like_count=EXCLUDED.like_count,
  comment_count=EXCLUDED.comment_count,
  url=EXCLUDED.url;
SQL
    docker exec -i db bash -lc 'psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f -' < /tmp/yt_vid.sql
  done
done
# Summary
cat > /tmp/yt_sum.sql <<SQL
SELECT c.title AS channel, v.title AS video, v.view_count, v.url
FROM youtube_video v
LEFT JOIN youtube_channel c ON c.channel_id=v.channel_id
ORDER BY v.view_count DESC NULLS LAST LIMIT 10;
SQL

docker exec -i db bash -lc 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f /tmp/yt_sum.sql'
