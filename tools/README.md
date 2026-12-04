# tools
- `qc.py video.mp4 [sheet.png]` — fast QC (size, fps, codecs, loudness, black frames) + one 12-frame contact sheet.
- `queue_runner.py` — drips `queue/queue.json` into Buffer (YouTube+TikTok+Facebook), max 9 scheduled per channel. DRY-RUN unless LIVE=1 and BUFFER_API_KEY set.
  - Workflow `.github/workflows/schedule.yml` runs it daily 03:00 UTC. Needs repo secret `BUFFER_API_KEY`; real posting only when repo variable `LIVE_SCHEDULING` = `1`.
  - Queue entry: `{"slug","title","video_url","due_utc","status":"pending"}` (due_utc = 16:00Z for 18:00 Tripoli).
- `../align_jobs` + `.github/workflows/align.yml` — word-timing alignment on GitHub (put `name.mp3` + `name.txt`, results land in `align_out/`).
