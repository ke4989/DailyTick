"""Generate both Android launcher families and matching Flutter previews.

Requires Pillow. Supplied originals stay in tool/icon, outside Flutter assets.
Only the transparent ring/check design has a faithful monochrome silhouette;
the filled calendar is kept in its supplied colors instead of inventing a glyph.
"""
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib
import json
import math

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / 'android/app/src/main/res'
BACKGROUND = '#FFFFFF'
ARTWORK_SCALE = 0.95
DENSITIES = [('mdpi', 1), ('hdpi', 1.5), ('xhdpi', 2), ('xxhdpi', 3), ('xxxhdpi', 4)]
ICONS = [('calendar', 'icon-test-01.png', False), ('tick', 'icon-test-02.png', True)]


def resize(image, size):
    return image.convert('RGBa').resize(size, Image.Resampling.LANCZOS).convert('RGBA')


def foreground(art, canvas_size, scale):
    size = (max(1, round(art.width * scale)), max(1, round(art.height * scale)))
    output = Image.new('RGBA', (canvas_size, canvas_size))
    image = resize(art, size)
    output.alpha_composite(image, ((canvas_size - size[0]) // 2, (canvas_size - size[1]) // 2))
    return output


def generate(icon_id, filename, monochrome):
    source_path = ROOT / 'tool/icon' / filename
    source = Image.open(source_path)
    assert source.format == 'PNG' and source.mode == 'RGBA'
    alpha = source.getchannel('A')
    assert alpha.getextrema() == (0, 255)  # Both inspected sources are transparent.
    visible = alpha.point(lambda value: 255 if value >= 32 else 0).getbbox()
    assert visible is not None
    crop = (max(0, visible[0] - 2), max(0, visible[1] - 2),
            min(source.width, visible[2] + 2), min(source.height, visible[3] + 2))
    art = source.crop(crop)
    # Remove barely visible stray alpha in the supplied cutouts; Lanczos recreates
    # smooth edges from the retained artwork without adding a white matte.
    art.putalpha(art.getchannel('A').point(lambda value: value if value >= 32 else 0))
    art_alpha = art.getchannel('A')
    radius = max(math.hypot(x + .5 - art.width / 2, y + .5 - art.height / 2)
                 for y in range(art.height) for x in range(art.width)
                 if art_alpha.getpixel((x, y)) >= 32)
    # 108dp layer, 72dp viewport, 66dp guaranteed central safe circle.
    # Release 2020: 95% of the confirmed Release2019 visible artwork size.
    dp_scale = min(52 / art.width, 52 / art.height, 31.5 / radius) * ARTWORK_SCALE
    prefix = f'ic_launcher_{icon_id}'
    resources = []

    def save(image, relative):
        file = RES / relative
        file.parent.mkdir(parents=True, exist_ok=True)
        image.save(file, optimize=True)
        resources.append({'path': relative, 'pixels': image.size,
                          'sha256': hashlib.sha256(file.read_bytes()).hexdigest()})

    for density, factor in DENSITIES:
        layer = foreground(art, round(108 * factor), dp_scale * factor)
        save(layer, f'drawable-{density}/{prefix}_foreground.png')
        if monochrome:
            mono = Image.new('RGBA', layer.size, 'white')
            mono.putalpha(layer.getchannel('A'))
            save(mono, f'drawable-{density}/{prefix}_monochrome.png')
        size = round(48 * factor)
        for rounded in [False, True]:
            high = size * 4
            mask = Image.new('L', (high, high))
            draw = ImageDraw.Draw(mask)
            if rounded:
                draw.ellipse((0, 0, high - 1, high - 1), fill=255)
            else:
                draw.rounded_rectangle((0, 0, high - 1, high - 1), radius=high * .22, fill=255)
            icon = Image.new('RGBA', (size, size), BACKGROUND)
            icon.putalpha(mask.resize((size, size), Image.Resampling.LANCZOS))
            icon.alpha_composite(foreground(art, size, dp_scale * size / 72))
            name = f'{prefix}_round.png' if rounded else f'{prefix}.png'
            save(icon, f'mipmap-{density}/{name}')
            if density == 'xxxhdpi' and not rounded:
                preview = ROOT / f'assets/icons/launcher_{icon_id}.png'
                preview.parent.mkdir(parents=True, exist_ok=True)
                icon.save(preview, optimize=True)

    def adaptive(version, with_mono):
        content = f'''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/{prefix}_foreground" />
'''
        if with_mono:
            content += f'    <monochrome android:drawable="@drawable/{prefix}_monochrome" />\n'
        content += '</adaptive-icon>\n'
        directory = RES / f'mipmap-anydpi-v{version}'
        directory.mkdir(parents=True, exist_ok=True)
        for name in [f'{prefix}.xml', f'{prefix}_round.xml']:
            (directory / name).write_text(content, encoding='utf-8')
    adaptive(26, False)
    if monochrome:
        adaptive(33, True)
    return {'id': icon_id, 'source': source_path.relative_to(ROOT).as_posix(),
            'source_sha256': hashlib.sha256(source_path.read_bytes()).hexdigest(),
            'source_pixels': source.size, 'alpha_range': alpha.getextrema(),
            'visible_bounds': visible, 'crop': crop, 'background': BACKGROUND,
            'relative_artwork_scale': ARTWORK_SCALE,
            'artwork_dp': [round(art.width * dp_scale, 2), round(art.height * dp_scale, 2)],
            'maximum_visible_radius_dp': round(radius * dp_scale, 2),
            'monochrome': monochrome, 'resources': resources}


def main():
    icons = [generate(*spec) for spec in ICONS]
    (RES / 'values/icon_colors.xml').write_text(f'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">{BACKGROUND}</color>
</resources>
''', encoding='utf-8')
    print(json.dumps({'default': 'tick', 'icons': icons}, indent=2))


if __name__ == '__main__':
    main()
