# FrameGrab (帧取)

> Right-click any video → Export first/last frame as lossless PNG

一键提取视频首帧/尾帧，用于 AI 视频生成时前后段衔接。

## Features

- 🖱️ **Context menu integration** — right-click any video, no app to open
- 🎞️ **23 video formats** — mp4, mov, avi, mkv, webm, wmv, flv, m4v, 3gp, and more
- 🖼️ **Lossless PNG** — zero compression, perfect quality
- ⚡ **Smart last frame** — skips possible black frames at the end
- 🏠 **Start Menu + Uninstall** — proper Windows integration
- 🔓 **MIT Licensed** — free and open source

## Install

1. Download **[FrameGrab-v3.0-Setup.exe](../../releases/latest)**
2. Double-click → allow UAC → done
3. Right-click any video file

## Uninstall

- Start Menu → FrameGrab → Uninstall
- Or: Settings → Apps → FrameGrab → Uninstall

## Build from Source

`ash
pip install pyinstaller opencv-python numpy pillow
pyinstaller --onefile --noconsole --icon framegrab.ico --version-file version_info.txt framegrab.py
`

## Author

**MajorSam** — [sj3199.github.io](https://sj3199.github.io/)

## License

MIT
