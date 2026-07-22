"""
FrameGrab - Extract first/last frame from video files
Usage: FrameGrab.exe first <video_path>  or  FrameGrab.exe last <video_path>
"""

import sys
import os
import ctypes
import traceback
import datetime

APP_NAME = "FrameGrab"

# ── Fallback: if OpenCV fails to import, show error ──
try:
    import cv2
    import numpy as np
    HAS_CV2 = True
except ImportError as e:
    HAS_CV2 = False
    CV2_IMPORT_ERROR = str(e)


def msgbox(title, text, icon=0):
    """0=info  16=error  48=warning"""
    # Show dual-language - if Chinese garbled, at least English is there
    ctypes.windll.user32.MessageBoxW(0, str(text), str(title), icon)


def die(msg):
    """Show error and exit"""
    msgbox(APP_NAME, msg, 16)
    sys.exit(1)


# ── Entry point ──
def main():
    # Early check: did we get proper arguments?
    if len(sys.argv) < 3:
        die(
            "Missing arguments.\n\n"
            "This tool runs from the right-click menu.\n"
            "Right-click a video file to use it.\n\n"
            "参数缺失，请通过右键菜单使用。"
        )

    mode = sys.argv[1].lower().strip('"').strip("'")
    video_path = sys.argv[2].strip('"').strip("'")

    if not HAS_CV2:
        die(
            "Cannot load OpenCV library.\n"
            f"Error: {CV2_IMPORT_ERROR}\n\n"
            "The installation may be corrupted.\n"
            "Please reinstall FrameGrab.\n\n"
            "无法加载 OpenCV，请重新安装。"
        )

    # Check file exists
    if not os.path.isfile(video_path):
        die(
            f"Cannot find video file:\n{video_path}\n\n"
            "The file may have been moved or deleted.\n\n"
            "找不到视频文件，文件可能已被移动或删除。"
        )

    if mode == "first":
        extract_first(video_path)
    elif mode == "last":
        extract_last(video_path)
    else:
        die(
            f"Unknown mode: '{mode}'\n"
            "Use: first  or  last\n\n"
            f"未知模式: {mode}"
        )


def extract_first(video_path):
    try:
        out = _extract_first_frame(video_path)
        msgbox(
            APP_NAME,
            f"[First Frame]\n\n"
            f"File:  {os.path.basename(out)}\n"
            f"Folder: {os.path.dirname(out)}\n\n"
            f"首帧已导出",
            0
        )
    except Exception as e:
        _log_error("first", video_path, e)
        die(
            f"Failed to extract first frame.\n\n"
            f"Video: {os.path.basename(video_path)}\n"
            f"Error: {e}\n\n"
            f"首帧导出失败。视频格式可能不兼容。"
        )


def extract_last(video_path):
    try:
        out = _extract_last_frame(video_path)
        msgbox(
            APP_NAME,
            f"[Last Frame]\n\n"
            f"File:  {os.path.basename(out)}\n"
            f"Folder: {os.path.dirname(out)}\n\n"
            f"尾帧已导出",
            0
        )
    except Exception as e:
        _log_error("last", video_path, e)
        die(
            f"Failed to extract last frame.\n\n"
            f"Video: {os.path.basename(video_path)}\n"
            f"Error: {e}\n\n"
            f"尾帧导出失败。视频格式可能不兼容。"
        )


def _extract_first_frame(video_path):
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        cap.release()
        raise RuntimeError("Cannot open video (unsupported format or codec)")

    ret, frame = cap.read()
    cap.release()

    if not ret or frame is None:
        raise RuntimeError("Failed to read first frame")

    out_path = _output_path(video_path, "_first.jpg")
    _imwrite(out_path, frame)
    return out_path


def _extract_last_frame(video_path):
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        cap.release()
        raise RuntimeError("Cannot open video (unsupported format or codec)")

    total = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    if total <= 0:
        cap.release()
        raise RuntimeError("Cannot determine frame count")

    # Seek once near the end, then read forward sequentially.
    # cap.set(POS_FRAMES) is unreliable for compressed video; sequential reads are reliable.
    lookback = min(60, total)
    seek_pos = max(0, total - lookback)
    cap.set(cv2.CAP_PROP_POS_FRAMES, seek_pos)

    # Collect all readable frames from seek_pos to EOF
    frames = []
    while True:
        ret, frame = cap.read()
        if not ret:
            break
        frames.append(frame)
    cap.release()

    # Scan backwards through collected frames to find the last non-black one
    for frame in reversed(frames):
        if cv2.mean(frame)[0] > 5.0:
            last_valid = frame
            break
    else:
        last_valid = frames[-1] if frames else None

    if last_valid is None:
        raise RuntimeError("Failed to read last frame")

    out_path = _output_path(video_path, "_last.jpg")
    _imwrite(out_path, last_valid)
    return out_path


def _output_path(video_path, suffix):
    d = os.path.dirname(video_path) or "."
    name = os.path.splitext(os.path.basename(video_path))[0]
    return os.path.join(d, f"{name}{suffix}")


def _imwrite(path, img):
    """Write JPG using imencode + binary file write (bypasses OpenCV unicode path bug)"""
    success, buf = cv2.imencode('.jpg', img, [cv2.IMWRITE_JPEG_QUALITY, 95])
    if not success:
        raise RuntimeError("JPG encoding failed")
    with open(path, "wb") as f:
        f.write(buf.tobytes())


def _log_error(mode, path, exc):
    try:
        log_path = os.path.join(os.path.dirname(path) or ".", "_framegrab_error.log")
        with open(log_path, "a", encoding="utf-8") as f:
            f.write(f"[{datetime.datetime.now()}] mode={mode}\n")
            f.write(f"  video: {path}\n")
            f.write(f"  error: {exc}\n")
            f.write(traceback.format_exc() + "\n")
    except Exception:
        pass


if __name__ == "__main__":
    main()
