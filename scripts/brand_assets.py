"""Builds the app icons and artwork from assets/icon.png and assets/splashscreen.png.

Run from the repository root (needs Pillow):  python scripts/brand_assets.py
"""
import glob, json, os
from PIL import Image, ImageDraw, ImageFilter
LZ = Image.LANCZOS
src = Image.open("assets/icon.png").convert("RGB")
cx, cy, r = 626, 600, 430
def circle(size, feather):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).ellipse([feather*2]*2 + [size-feather*2]*2, fill=255)
    return m.filter(ImageFilter.GaussianBlur(feather)) if feather else m
wheel = src.crop((cx-r, cy-r, cx+r, cy+r)).convert("RGBA")
wheel.putalpha(circle(2*r, 4))
# The navy of the icon, top to bottom.
def navy(size):
    top, bottom = (16, 27, 72), (2, 5, 22)
    g = Image.new("RGB", (1, size))
    for y in range(size):
        t = y/(size-1); g.putpixel((0, y), tuple(int(a+(b-a)*t) for a, b in zip(top, bottom)))
    return g.resize((size, size)).convert("RGBA")
def composed(size, scale):
    canvas = navy(1024)
    w = wheel.resize((int(1024*scale),)*2, LZ)
    canvas.alpha_composite(w, ((1024-w.width)//2,)*2)
    return canvas.resize((size, size), LZ)
def rounded(img):
    s = img.width
    m = Image.new("L", (s*4, s*4), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, s*4-1, s*4-1], radius=int(s*4*0.22), fill=255)
    out = img.copy(); out.putalpha(m.resize((s, s), LZ)); return out

res = "apps/mobile/android/app/src/main/res"
for name, k in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    rounded(composed(int(48*k), 0.86)).save(f"{res}/mipmap-{name}/ic_launcher.png")
    # Adaptive icon: a 108dp layer of which launchers show about the middle 72dp.
    fg = Image.new("RGBA", (int(108*k),)*2, (0, 0, 0, 0))
    w = wheel.resize((int(62*k),)*2, LZ); fg.alpha_composite(w, ((fg.width-w.width)//2,)*2)
    os.makedirs(f"{res}/drawable-{name}", exist_ok=True)
    fg.save(f"{res}/drawable-{name}/ic_launcher_foreground.png")
    wheel.resize((int(160*k),)*2, LZ).save(f"{res}/drawable-{name}/launch_wheel.png")

ios = "apps/mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset"
for f in glob.glob(f"{ios}/*.png"):
    size = Image.open(f).width
    composed(size, 0.86).convert("RGB").save(f)

os.makedirs("apps/mobile/assets/brand", exist_ok=True)
wheel.resize((600, 600), LZ).save("apps/mobile/assets/brand/wheel.png", optimize=True)
# Only the clouds from the splash art, faded in at the top so they sit on any navy.
splash = Image.open("assets/splashscreen.png").convert("RGB")
clouds = splash.crop((0, 1372, 941, 1672)).convert("RGBA")
fade = Image.new("L", clouds.size, 255)
for y in range(150):
    ImageDraw.Draw(fade).line([(0, y), (941, y)], fill=int(255*(y/150)**1.5))
clouds.putalpha(fade)
clouds.resize((720, 230), LZ).save("apps/mobile/assets/brand/clouds.png", optimize=True)

rounded(composed(256, 0.86)).save("apps/web/app/icon.png", optimize=True)
composed(180, 0.86).convert("RGB").save("apps/web/app/apple-icon.png", optimize=True)
os.makedirs("apps/web/public", exist_ok=True)
wheel.resize((480, 480), LZ).save("apps/web/public/wheel.png", optimize=True)

# The iOS launch image.
for name, size in {"LaunchImage.png": 160, "LaunchImage@2x.png": 320, "LaunchImage@3x.png": 480}.items():
    wheel.resize((size, size), LZ).save(f"apps/mobile/ios/Runner/Assets.xcassets/LaunchImage.imageset/{name}")
