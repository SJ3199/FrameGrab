"""Optimize logo PNG and rebuild ICO"""
from PIL import Image
import os

base = r"D:\邵将学习\frame-extractor"

# Load & optimize
img = Image.open(os.path.join(base, "framegrab_logo.png"))
if img.mode != "RGBA":
    img = img.convert("RGBA")

# Crop to square
w, h = img.size
s = min(w, h)
img = img.crop(((w - s) // 2, (h - s) // 2, (w + s) // 2, (h + s) // 2))

# Resize to 256
img_256 = img.resize((256, 256), Image.LANCZOS)
img_256.save(os.path.join(base, "framegrab_logo.png"), "PNG", optimize=True)
sz = os.path.getsize(os.path.join(base, "framegrab_logo.png"))
print(f"PNG: {img_256.size} -> {sz/1024:.0f} KB")

# Rebuild ICO
sizes = [256, 128, 64, 48, 32, 16]
ico_path = os.path.join(base, "framegrab.ico")
img_256.save(ico_path, format="ICO", sizes=[(s, s) for s in sizes])
print(f"ICO: {os.path.getsize(ico_path)/1024:.0f} KB, sizes={sizes}")
