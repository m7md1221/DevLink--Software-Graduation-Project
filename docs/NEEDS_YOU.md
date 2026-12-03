# Needs your decision

Items the autopilot could not decide alone. Each lists the safe choice it took meanwhile.

| # | Date | Item | Safe choice taken |
|---|---|---|---|
| 1 | 2026-12-03 | MP4 (H.264) versions of the tour videos need FFmpeg installed on the machine (`winget install Gyan.FFmpeg`); this is outside the project but is new software. | Videos stay WebM (VP9); `node .local/tools/encode.mjs <ffmpeg.exe> h264` makes the MP4s once FFmpeg is installed. |
