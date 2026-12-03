from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
BRANDING = ROOT / "assets" / "branding"
SIZE = 1024
BRANDING.mkdir(parents=True, exist_ok=True)

def cubic(p0, p1, p2, p3, steps=28):
    points = []
    for i in range(1, steps + 1):
        t = i / steps
        u = 1 - t
        x = u**3*p0[0] + 3*u*u*t*p1[0] + 3*u*t*t*p2[0] + t**3*p3[0]
        y = u**3*p0[1] + 3*u*u*t*p1[1] + 3*u*t*t*p2[1] + t**3*p3[1]
        points.append((round(x), round(y)))
    return points

def make_path(start, segments):
    points = [start]
    current = start
    for segment in segments:
        if segment[0] == "line":
            current = segment[1]
            points.append(current)
        else:
            _, c1, c2, end = segment
            points.extend(cubic(current, c1, c2, end))
            current = end
    return points

def gradient_fill(mask, top, bottom):
    gradient = Image.new("RGB", (SIZE, SIZE))
    pixels = gradient.load()
    for y in range(SIZE):
        t = y / (SIZE - 1)
        rgb = tuple(round(top[i] * (1-t) + bottom[i] * t) for i in range(3))
        for x in range(SIZE):
            pixels[x, y] = rgb
    layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    layer.paste(gradient, mask=mask)
    return layer

icon = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
draw = ImageDraw.Draw(icon)
draw.rounded_rectangle((0, 0, SIZE-1, SIZE-1), radius=210, fill="#0B1024")

purple_path = make_path((240,220), [
    ("line",(620,220)),
    ("cubic",(770,220),(850,300),(850,410)),
    ("cubic",(850,485),(820,535),(765,580)),
    ("line",(685,650)), ("line",(590,555)), ("line",(660,495)),
    ("cubic",(690,470),(705,440),(705,410)),
    ("cubic",(705,365),(675,335),(630,335)),
    ("line",(420,335)),
    ("cubic",(382,335),(355,362),(355,400)),
    ("line",(355,610)), ("line",(240,725))
])
cyan_path = make_path((785,805), [
    ("line",(405,805)),
    ("cubic",(255,805),(175,725),(175,610)),
    ("cubic",(175,540),(210,490),(265,445)),
    ("line",(340,385)), ("line",(435,480)), ("line",(370,535)),
    ("cubic",(340,560),(325,585),(325,620)),
    ("cubic",(325,665),(355,695),(400,695)),
    ("line",(600,695)),
    ("cubic",(640,695),(665,670),(665,630)),
    ("line",(665,410)), ("line",(785,290))
])

for path, top, bottom in [
    (purple_path, (161,107,255), (113,60,232)),
    (cyan_path, (101,239,242), (36,185,232))
]:
    mask = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(mask).polygon(path, fill=255)
    icon = Image.alpha_composite(icon, gradient_fill(mask, top, bottom))

icon_path = BRANDING / "droply-icon.png"
icon.save(icon_path, optimize=True)

# Android launcher resources: standard density-specific mipmap icons.
density_sizes = {"mdpi":48, "hdpi":72, "xhdpi":96, "xxhdpi":144, "xxxhdpi":192}
android_res = ROOT / "apps" / "client" / "android" / "app" / "src" / "main" / "res"
for density, size in density_sizes.items():
    folder = android_res / f"mipmap-{density}"
    folder.mkdir(parents=True, exist_ok=True)
    icon.resize((size, size), Image.Resampling.LANCZOS).save(folder / "ic_launcher.png", optimize=True)

# Windows executable icon; multiple sizes are embedded in one ICO resource.
windows_icon = ROOT / "apps" / "client" / "windows" / "runner" / "resources" / "app_icon.ico"
windows_icon.parent.mkdir(parents=True, exist_ok=True)
icon.save(windows_icon, format="ICO", sizes=[(256,256),(128,128),(64,64),(48,48),(32,32),(16,16)])

# Horizontal brand lockup for README and distributable packages.
canvas = Image.new("RGBA", (1700, 480), (0,0,0,0))
mark = icon.resize((430,430), Image.Resampling.LANCZOS)
canvas.alpha_composite(mark, (20,25))
draw = ImageDraw.Draw(canvas)
font_candidates = [r"C:\Windows\Fonts\seguisb.ttf", r"C:\Windows\Fonts\segoeuib.ttf", r"C:\Windows\Fonts\arialbd.ttf"]
font = None
for candidate in font_candidates:
    try:
        font = ImageFont.truetype(candidate, 190)
        break
    except OSError:
        continue
if font is None:
    font = ImageFont.load_default()
draw.text((520, 100), "DROPLY", font=font, fill="#F4F6FF", stroke_width=0)
draw.rounded_rectangle((525, 340, 1400, 348), radius=4, fill="#273451")
logo_path = BRANDING / "droply-logo.png"
canvas.save(logo_path, optimize=True)

# Copy the same artwork into Flutter's package-local asset directory.
client_branding = ROOT / "apps" / "client" / "assets" / "branding"
client_branding.mkdir(parents=True, exist_ok=True)
icon.save(client_branding / "droply-icon.png", optimize=True)
canvas.save(client_branding / "droply-logo.png", optimize=True)

print(f"Generated: {icon_path}")
print(f"Generated: {BRANDING / 'droply-logo.png'}")
print(f"Generated: {windows_icon}")
print("Android mipmap densities:", ", ".join(f"{k}={v}px" for k,v in density_sizes.items()))
