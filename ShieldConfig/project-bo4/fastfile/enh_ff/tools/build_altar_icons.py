"""
The glowing symbols BO4 shows in front of its perk altars, for Classic Mode's six machines: the stock Quick Revive symbol's
model and material (tools/stock) with each classic perk's own picture.

python build_altar_icons.py
"""
import copy
import json
import os

import numpy as np
from PIL import Image, ImageFilter

from build_bo3_perks import ENH, ICONS, STOCK, ZONE, fnv, swap_hashes, write_json

OUT = os.path.join(ENH, 'altar_icons')
IMAGES = os.path.join(ENH, 'images', 'altar_icons')
MODEL, MATERIAL = 'hash_27bc5d3ed0fc8a2e', 'hash_2cd494aec3c60b33'
BEGIN, END = '// altar icons: begin', '// altar icons: end'
SIZE = 1024
# the stock symbols fill this much of their picture
FILL = 0.51
# thin shapes made bold like the stock ones (pixels of the 1024 source), and specks thinner than this left out
BOLD = {'jugg': 7, 'speed': 3, 'double': 17, 'vulture': 5, 'whos_who': 5, 'elemental': 3}
SPECK = {'jugg': 5, 'elemental': 9}
# a shield's white shape: the darkest channel, from where to where, and the frame cut off (left, top, right, bottom)
WHITE = {'jugg': (150, 205), 'speed': (150, 205), 'double': (185, 225), 'vulture': (150, 205), 'whos_who': (160, 210), 'elemental': (205, 240)}
FRAME = (0.05, 0.06, 0.95, 0.9)


def blur(a, sy, sx):
    fy, fx = np.fft.fftfreq(a.shape[0])[:, None], np.fft.rfftfreq(a.shape[1])[None]
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * (np.pi * np.pi) * ((sy * fy) ** 2 + (sx * fx) ** 2)), a.shape)


def grown(m, r):
    yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]
    yy, xx = np.minimum(yy, m.shape[0] - yy), np.minimum(xx, m.shape[1] - xx)
    disc = (yy * yy + xx * xx <= r * r).astype(float)
    return np.fft.irfft2(np.fft.rfft2(m.astype(float)) * np.fft.rfft2(disc), m.shape) > 0.5


def without_specks(m, size):
    left = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(size))) > 0
    while True:
        more = np.asarray(Image.fromarray((left * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))).astype(bool) & m
        if (more == left).all():
            return left
        left = more


def noise(rng, *sigma):
    n = blur(rng.standard_normal((SIZE, SIZE)), *sigma)
    return (n - n.mean()) / n.std()


def slanted(a):
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    return a[(yy + xx // 5) % SIZE, xx]


def wear(seed):
    """the stock symbols' chipped paint: chips and scratches gathered in a few places, and grey stains"""
    rng = np.random.default_rng(seed)
    place = noise(rng, 34, 34)
    chip = noise(rng, 4, 5) + 0.8 * noise(rng, 1.8, 2.2)
    scratch = slanted(noise(rng, 1.3, 13))
    gone = np.maximum(chip * 0.75 + place * 0.95 - 2.65, scratch * 0.62 + place * 0.8 - 2.5)
    stain = noise(rng, 13, 18) * 0.6 + noise(rng, 3, 4) * 0.45 + noise(rng, 40, 40) * 0.6
    return np.clip(0.5 - gone * 5, 0, 1), 1 - 0.22 * np.clip((stain - 1.15) * 1.6, 0, 1)


def symbol(perk):
    src = Image.open(os.path.join(ENH, 'images', ICONS[perk] + '.png')).convert('RGBA').resize((1024, 1024), Image.LANCZOS)
    a = np.asarray(src).astype(float)
    lo, hi = WHITE[perk]
    m = np.clip((a[..., :3].min(2) - lo) / (hi - lo), 0, 1) * (a[..., 3] / 255)
    x0, y0, x1, y1 = (int(v * 1024) for v in FRAME)
    keep = np.zeros_like(m)
    keep[y0:y1, x0:x1] = 1
    m = blur(m * keep, 2.5, 2.5) > 0.5
    big = without_specks(m, SPECK.get(perk, 3))
    m = blur(grown(big, BOLD[perk]).astype(float), 2, 2)
    m = Image.fromarray((np.clip((m - 0.35) / 0.3, 0, 1) * 255).astype(np.uint8))
    m = m.crop(m.point(lambda v: 255 * (v > 128)).getbbox())
    k = SIZE * FILL / max(m.size)
    m = m.resize((max(1, round(m.width * k)), max(1, round(m.height * k))), Image.LANCZOS)
    out = Image.new('L', (SIZE, SIZE))
    out.paste(m, ((SIZE - m.width) // 2, (SIZE - m.height) // 2))
    v = np.asarray(out) / 255.0
    chips, stains = wear(sum(perk.encode()))
    v = v * chips
    # (stock: grey 235 in the middle to 180 at the ends, the alpha a little under)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    far = np.clip(np.hypot(xx - SIZE / 2, yy - SIZE / 2) / (SIZE * FILL / 2), 0, 1.2)
    grey = v * (236 - 46 * far) * stains
    alpha = v * (222 - 78 * far) * stains
    os.makedirs(IMAGES, exist_ok=True)
    name = 'enh_vapor_altar_icon_%s_c' % perk
    Image.fromarray(np.dstack([grey, grey, grey, alpha]).astype(np.uint8), 'RGBA').save(os.path.join(IMAGES, name + '.png'))
    return 'altar_icons/%s.png' % name


def stock(kind, name):
    return json.load(open(os.path.join(STOCK, kind, name + '.json')))


def renamed(x, old, name):
    x = copy.deepcopy(x)
    x['name'] = name
    x['header'] = swap_hashes(bytes.fromhex(x['header']), {int(old[5:], 16): fnv(name)}).hex()
    return x


def main():
    lines, rows = [], []
    for perk in ICONS:
        name = 'enh_vapor_altar_icon_' + perk
        mat = renamed(stock('materials', MATERIAL), MATERIAL, 'mtl_' + name)
        image = symbol(perk)
        for t in mat['textureTable']:
            if t['type'] in ('colorMap', 'emissiveMap'):
                t['image'] = image
        write_json(os.path.join(OUT, 'materials', mat['name'] + '.json'), mat)
        x = renamed(stock('xmodels', MODEL), MODEL, name)
        x['meshes'] = [',' + m[1:] if m else m for m in x['meshes']]
        x['meshMaterials'][0]['materials'] = [mat['name']]
        write_json(os.path.join(OUT, 'xmodels', name + '.json'), x)
        lines += ['material,altar_icons/materials/%s.json' % mat['name'], 'xmodel,altar_icons/xmodels/%s.json' % name]
        rows.append('model,' + name)
    with open(os.path.join(OUT, 'bgcache.csv'), 'w', newline='\n') as f:
        f.write('\n'.join(rows) + '\n')
    lines.append('bgcache,altar_icons/bgcache.csv')
    text = open(ZONE, encoding='utf-8', newline='').read()
    eol = '\r\n' if '\r\n' in text else '\n'
    block = eol.join([BEGIN] + lines + [END])
    if BEGIN in text:
        text = text.split(BEGIN, 1)[0] + block + text.split(END, 1)[1]
    else:
        text = text.rstrip() + eol + eol + block + eol
    tmp = ZONE + '.tmp'
    with open(tmp, 'w', encoding='utf-8', newline='') as f:
        f.write(text)
    os.replace(tmp, ZONE)
    print('altar icons: %d' % len(rows))


if __name__ == '__main__':
    main()
