"""Regenerates the Caresgrid icons and Play feature graphic.

Run from the project root: python3 store_assets/generate.py
Needs rsvg-convert and Pillow.
"""
import io, json, os, subprocess
from PIL import Image, ImageDraw, ImageFilter, ImageFont

def mark(blue='url(#b)', teal='url(#t)', plus='#14957f'):
    return f'''<defs>
<linearGradient id="b" gradientUnits="userSpaceOnUse" x1="120" y1="360" x2="640" y2="660"><stop offset="0" stop-color="#1f8fd0"/><stop offset="1" stop-color="#0c4d8c"/></linearGradient>
<linearGradient id="t" gradientUnits="userSpaceOnUse" x1="900" y1="360" x2="540" y2="660"><stop offset="0" stop-color="#22bda4"/><stop offset="1" stop-color="#0f8a74"/></linearGradient>
</defs>
<circle cx="272" cy="182" r="82" fill="{blue}"/><circle cx="752" cy="182" r="82" fill="{teal}"/>
<g fill="none" stroke-width="140" stroke-linecap="butt">
<path d="M832 650V505C832 405 776 367 704 367C610 367 605 445 540 445" stroke="{teal}"/>
<path d="M192 650V505C192 405 248 367 320 367C424 367 464 445 554 445" stroke="{blue}"/>
</g>
<circle cx="554" cy="445" r="70" fill="{blue}"/>
<path fill="{plus}" d="M490 540h44q10 0 10 10v28h28q10 0 10 10v34q0 10-10 10h-28v18h-64v-18h-28q-10 0-10-10v-34q0-10 10-10h28v-28q0-10 10-10z"/>'''

def render(size, scale, background=None, **colors):
    """The mark centred on a square; its bounds are x 119..905, y 100..650."""
    bg = f'<rect width="1024" height="1024" fill="{background}"/>' if background else ''
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">{bg}'
           f'<g transform="translate(512 512) scale({scale}) translate(-512 -375)">{mark(**colors)}</g></svg>')
    png = subprocess.run(['rsvg-convert', '-w', str(size), '-h', str(size)],
                         input=svg.encode(), capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(png)).convert('RGBA'), svg

def font(size, weight):
    f = ImageFont.truetype('assets/fonts/outfit/Outfit-Variable.ttf', size)
    f.set_variation_by_name(weight)
    return f

NAVY, TEAL = (12, 77, 140), (15, 150, 128)

def lockup(white_only=False):
    """The mark with "Caresgrid" under it, cropped to its bounds."""
    colors = dict(blue='#ffffff', teal='#ffffff', plus='#ffffff') if white_only else {}
    art = render(2048, 1.0, **colors)[0]
    art = art.crop(art.getbbox())
    f = font(330, 'Bold')
    first, second = 'Cares', 'grid'
    width = int(f.getlength(first + second))
    text = Image.new('RGBA', (width + 20, 480), (0, 0, 0, 0))
    d = ImageDraw.Draw(text)
    d.text((0, 0), first, font=f, fill='white' if white_only else NAVY)
    d.text((f.getlength(first), 0), second, font=f, fill='white' if white_only else TEAL)
    text = text.crop(text.getbbox())
    w = max(art.width, text.width)
    gap = 110
    out = Image.new('RGBA', (w, art.height + gap + text.height), (0, 0, 0, 0))
    out.alpha_composite(art, ((w - art.width) // 2, 0))
    out.alpha_composite(text, ((w - text.width) // 2, art.height + gap))
    return out

def place(size, art, width=None, circle=None, background=None):
    """Centres [art]: a share of the width, or inside a safe circle."""
    if circle:
        scale = circle * size / (art.width ** 2 + art.height ** 2) ** 0.5
    else:
        scale = width * size / art.width
    art = art.resize((max(1, round(art.width * scale)), max(1, round(art.height * scale))), Image.LANCZOS)
    canvas = Image.new('RGBA', (size, size), background or (0, 0, 0, 0))
    canvas.alpha_composite(art, ((size - art.width) // 2, (size - art.height) // 2))
    return canvas

# Store listing icons: square, no rounded corners (the stores add them).
_, svg = render(1024, 0.92, '#ffffff')
open('store_assets/mark.svg', 'w').write(svg)
icon = place(1024, lockup(), width=0.80, background='white')
icon.convert('RGB').save('store_assets/appstore-icon-1024.png')
icon.resize((512, 512), Image.LANCZOS).save('store_assets/play-icon-512.png')
# Under 80px the name is unreadable, so those sizes keep the mark alone.
mark_only = render(1024, 0.92, '#ffffff')[0]

# Play feature graphic 1024x500, no alpha. Drawn at 2x, then reduced.
W, H = 2048, 1000
banner = Image.new('RGBA', (W, H))
d = ImageDraw.Draw(banner)
start, end = (16, 33, 56), (14, 124, 123)
for i in range(W + H):
    t = i / (W + H - 1)
    d.line([(i, 0), (i - H, H)], width=2,
           fill=tuple(round(a + (b - a) * t) for a, b in zip(start, end)))

def overlay(draw_fn):
    layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(layer))
    banner.alpha_composite(layer)

def circles(c):
    c.ellipse([1380, -320, 2300, 600], fill=(255, 255, 255, 14))
    c.ellipse([-260, 720, 340, 1320], fill=(34, 189, 164, 36))
overlay(circles)
d = ImageDraw.Draw(banner)

# Brand row.
d.rounded_rectangle([110, 100, 290, 280], radius=42, fill='white')
banner.alpha_composite(place(180, render(1024, 1.0)[0], width=0.95), (110, 100))
d.text((325, 118), 'Caresgrid', font=font(120, 'Bold'), fill='white')

# Headline and what the app does.
d.text((110, 340), 'Run your care home', font=font(100, 'SemiBold'), fill='white')
d.text((110, 455), 'from your phone', font=font(100, 'SemiBold'), fill=(94, 234, 212))

features = ['Rostering', 'Clock in & out', 'Medication (MAR)',
            'Incidents', 'Daily care logs', 'Family messaging']
# One size for every label: the largest at which the longest one fits.
size = 46
while max(font(size, 'Medium').getlength(t) for t in features) > 270:
    size -= 1
for n, label in enumerate(features):
    x, y = 110 + (n % 3) * 390, 650 + (n // 3) * 120
    overlay(lambda c: c.rounded_rectangle([x, y, x + 370, y + 92], radius=46,
                                          fill=(255, 255, 255, 30), outline=(255, 255, 255, 60), width=2))
    d = ImageDraw.Draw(banner)
    d.ellipse([x + 20, y + 24, x + 64, y + 68], fill=(45, 212, 191))
    d.line([(x + 31, y + 47), (x + 39, y + 55), (x + 54, y + 38)], fill=(16, 33, 56), width=6, joint='curve')
    d.text((x + 80, y + 46), label, font=font(size, 'Medium'), fill='white', anchor='lm')
d.text((112, 920), 'For managers, care staff and families', font=font(42, 'Regular'), fill=(186, 222, 220), anchor='lm')

# Phone preview (illustrative, no real data).
phone = Image.new('RGBA', (560, 1040), (0, 0, 0, 0))
p = ImageDraw.Draw(phone)
p.rounded_rectangle([0, 0, 559, 1039], radius=86, fill=(9, 19, 33))
p.rounded_rectangle([18, 18, 541, 1021], radius=70, fill=(244, 247, 249))
p.rounded_rectangle([200, 40, 360, 74], radius=17, fill=(9, 19, 33))
p.text((56, 110), 'Today', font=font(58, 'Bold'), fill=(22, 41, 63))

def card(y, title, value, note, accent, soft):
    p.rounded_rectangle([46, y, 514, y + 180], radius=34, fill='white')
    p.rounded_rectangle([72, y + 40, 172, y + 140], radius=26, fill=soft)
    p.ellipse([102, y + 70, 142, y + 110], fill=accent)
    p.text((200, y + 34), title, font=font(34, 'Medium'), fill=(100, 116, 139))
    p.text((200, y + 76), value, font=font(52, 'Bold'), fill=(22, 41, 63))
    p.text((200, y + 134), note, font=font(28, 'Medium'), fill=accent)

card(210, 'Shifts covered', '12 / 12', 'All staffed', (15, 150, 128), (220, 243, 239))
card(415, 'Medication round', '94%', '2 doses due', (42, 93, 166), (226, 236, 250))
card(620, 'Open incidents', '1', 'Needs review', (214, 122, 24), (253, 238, 218))
p.rounded_rectangle([46, 830, 514, 930], radius=50, fill=(14, 124, 123))
p.text((280, 880), 'Clock in', font=font(42, 'SemiBold'), fill='white', anchor='mm')

phone = phone.resize((486, 902), Image.LANCZOS).rotate(-7, resample=Image.BICUBIC, expand=True)
# Padded so the blur fades out instead of stopping at the phone's edge.
pad = 100
mask = Image.new('L', (phone.width + 2 * pad, phone.height + 2 * pad), 0)
mask.paste(phone.split()[3].point(lambda a: a * 110 // 255), (pad, pad))
shadow = Image.new('RGBA', mask.size, (0, 0, 0, 0))
shadow.putalpha(mask.filter(ImageFilter.GaussianBlur(28)))
px, py = 1380, 40
banner.alpha_composite(shadow.crop((0, 0, min(shadow.width, W - (px + 24 - pad)), H)),
                       (px + 24 - pad, max(0, py + 30 - pad)))
banner.alpha_composite(phone.crop((0, 0, min(phone.width, W - px), H - py)), (px, py))
banner.convert('RGB').resize((1024, 500), Image.LANCZOS).save('store_assets/play-feature-graphic-1024x500.png')

# iOS app icons (opaque).
ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for name in os.listdir(ios):
    if name.endswith('.png'):
        size = Image.open(f'{ios}/{name}').size[0]
        source = icon if size >= 80 else mark_only
        source.convert('RGB').resize((size, size), Image.LANCZOS).save(f'{ios}/{name}')

# Android launcher icons. Adaptive layers keep the mark inside the safe zone.
res = 'android/app/src/main/res'
for density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']:
    folder = f'{res}/mipmap-{density}'
    legacy = Image.open(f'{folder}/ic_launcher.png').size[0]
    layer = Image.open(f'{folder}/ic_launcher_foreground.png').size[0]
    icon.resize((legacy, legacy), Image.LANCZOS).save(f'{folder}/ic_launcher.png')
    place(layer, lockup(), circle=0.60).save(f'{folder}/ic_launcher_foreground.png')
    place(layer, lockup(white_only=True), circle=0.60).save(f'{folder}/ic_launcher_monochrome.png')
    Image.new('RGB', (layer, layer), 'white').save(f'{folder}/ic_launcher_background.png')
