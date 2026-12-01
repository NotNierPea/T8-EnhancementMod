"""
BO3's HUD (The Giant's and the other aether maps'): its images and fonts out of BO3's own zones for the BO3 style of the
alternative HUD (Lua/In-Game Side/AltHud/BO3Hud.Lua).

    python build_bo3_hud.py         writes enh_ff/images/bo3_hud/enh_bo3_*.png, enh_ff/fonts/enh_bo3_*.ttf and the
                                    "// bo3 hud: begin/end" block of enh_ff.zone

The zones are the Giant port's dumps (Desktop/bo3 giant/dump/bo3/blocks, acts' BO3 build), read with Core's bo3zone.
The images BO4's zombies HUD registers itself (panelglow, abilityswirl, projection particles, notification lightning,
sparks, flashes, the round's chalk) are BO4's, not copied here.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
CORE = r'C:\Users\yesma\Documents\GitHub\BO4 Custom Maps\Core\tools'
BLOCKS = r'C:\Users\yesma\Desktop\bo3 giant\dump\bo3\blocks'
sys.path.insert(0, CORE)

import bo3_level  # noqa: E402
import bo3xpak    # noqa: E402
import bo3zone    # noqa: E402

TTF = 80
D = 'uie_t7_zm_derriese_hud_ammo_'

# our name (enh_bo3_<key>): BO3's image
IMAGES = {
    'dpadbase': D + 'dpadbase', 'dpadglow': D + 'dpadbaseglowanim', 'dpadreflect': D + 'dpadbasereflect',
    'dpadmtr': D + 'dpadmtr', 'dpadmtr_flash': D + 'dpadmtr_flash', 'dpadmtr_edge': D + 'dpadmtr_edge',
    'dpadmtr_red': D + 'dpadmtr_red',
    'dpad_bottom_bad': D + 'dpadmtr_bottom_unavailable', 'dpad_bottom_new': D + 'dpadmtr_bottom_flash',
    'dpad_top_bad': D + 'dpadmtr_top_unavailable', 'dpad_top_new': D + 'dpadmtr_top_flash',
    'icon_gum': D + 'icon_ggb', 'icon_gum_off': D + 'icon_ggb_inactive',
    'icon_shield': D + 'icon_shield', 'icon_shield_off': D + 'icon_shield_inactive',
    'projection_small': D + 'projection_small', 'projection_lrg': D + 'projection_lrg',
    'number0': D + 'number0', 'number1': D + 'number1', 'number2': D + 'number2', 'number3': D + 'number3',
    'number4': D + 'number4', 'number5': D + 'number5',
    'equip_ring': 'uie_t7_zm_hud_ammo_elminvcrc', 'glowfilm': 'uie_t7_zm_hud_notif_glowfilm',
    'notif_back': 'uie_t7_zm_hud_notif_backdesign_factory', 'notif_txtbacking': 'uie_t7_zm_hud_notif_txtbacking',
    'perk_quick': 'specialty_giant_quickrevive_zombies', 'perk_jugg': 'specialty_giant_juggernaut_zombies',
    'perk_speed': 'specialty_giant_fastreload_zombies', 'perk_double': 'specialty_giant_doubletap_zombies',
    'perk_stamin': 'specialty_giant_marathon_zombies', 'perk_mule': 'specialty_giant_three_guns_zombies',
    'perk_dead': 'specialty_giant_ads_zombies', 'perk_widow': 'specialty_giant_widows_wine_zombies',
    'perk_cherry': 'specialty_blue_electric_cherry_zombies',
}
# the rounds' chalk (BO4's of the same names is a bright red)
for _n in range(1, 6):
    IMAGES['rnd_mrk%d' % _n] = 'uie_t7_zm_hud_rnd_mrk%ddef' % _n
for _n in range(10):
    IMAGES['rnd_nmbr%d' % _n] = 'uie_t7_zm_hud_rnd_nmbr%d' % _n
# lights: their faintest pixels are part of them
SOFT = ('dpadglow', 'dpadreflect', 'projection_small', 'projection_lrg', 'glowfilm', 'equip_ring', 'notif_txtbacking')
# the specialist's disc: BO3's (the Annihilator's) without the gun, BO4's icon goes on it
DISCS = {'disc': D + 'icon_gun_ready', 'disc_flash': D + 'icon_gun_readyflash'}
FONTS = {'enh_bo3_trippin': ('en_zm_levelcommon', 'fonts/wearetrippinshort.ttf'),
         'enh_bo3_refrigerator': ('en_core_patch', 'fonts/refrigeratordeluxe-regular.ttf')}


# BO3's UI reads its pictures and blends in linear light, BO4's doesn't: its halos come out weak, its darks crushed.
# The power a halo's alpha is raised to (never its faintest part: that is noise and a wide ring), the solid ones' brightening
LIGHT = {'dpadglow': 0.75, 'dpadmtr': 0.8, 'dpadmtr_flash': 0.8, 'dpadmtr_edge': 0.8, 'dpadmtr_red': 0.8,
         'icon_gum': 0.85, 'icon_shield': 0.85, 'number1': 0.85, 'number2': 0.85, 'number3': 0.85, 'number4': 0.85,
         'disc_flash': 0.85}
# the projector's light: (its faint ring and noise go below, the cone is this much stronger)
CONE = {'projection_small': 1.6, 'projection_lrg': 1.8}
# the chalk: too dark to read on BO4's floors
CHALK = 1.6
BRIGHT = {'dpadbase': 0.82, 'disc': 0.85}


def smooth(x, lo, hi):
    import numpy as np
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def as_bo3(im, key):
    import numpy as np
    from PIL import Image, ImageFilter
    a = np.asarray(im.convert('RGBA')).astype(np.float64) / 255
    if key in LIGHT:
        al = a[..., 3]
        t = smooth(al, 0.04, 0.2)
        a[..., 3] = al * (1 - t) + al ** LIGHT[key] * t
    if key in CONE:
        # the alpha without its blocks, its ring (under 14 of 255) and the stray dashes at its ends
        al = np.asarray(im.split()[3].filter(ImageFilter.GaussianBlur(2))).astype(np.float64) / 255
        keep = np.where(a[..., 3] > 0.12, a[..., 3], al)
        a[..., 3] = np.clip(keep * smooth(al, 0.035, 0.12) * CONE[key], 0, 1)
        # the colour in its faint parts is compression noise: the cone's, smoothed
        soft = np.asarray(im.convert('RGB').filter(ImageFilter.GaussianBlur(6))).astype(np.float64) / 255
        w = smooth(al, 0.05, 0.25)[..., None]
        a[..., :3] = soft * (1 - w) + a[..., :3] * w
    if key in BRIGHT:
        a[..., :3] = a[..., :3] ** BRIGHT[key]
    if key.startswith('rnd_'):
        a[..., :3] = a[..., :3] * CHALK
    return Image.fromarray(np.rint(np.clip(a, 0, 1) * 255).astype('uint8'), 'RGBA')


def portrait_fade():
    """what BO3's portraits have and BO4's don't: their edges fade into the panel (black over them, strongest at the
    bottom and the sides)"""
    import numpy as np
    from PIL import Image
    n = 96
    yy, xx = (np.mgrid[0:n, 0:n] + 0.5) / n
    side = np.maximum(1 - smooth(xx, 0.04, 0.24), smooth(xx, 0.76, 0.96))
    bottom = smooth(yy, 0.66, 0.95)
    al = (1 - (1 - side * 0.6) * (1 - bottom * 0.85)) * soft_box(xx, yy)
    out = np.zeros((n, n, 4))
    out[..., 3] = al * 255
    return Image.fromarray(np.rint(out).astype('uint8'), 'RGBA')


def soft_box(xx, yy):
    """a box with soft edges (BO3's score panels are blurred glass)"""
    import numpy as np
    edge = 0.10
    dx, dy = np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy)
    return smooth(dx, 0, edge) * smooth(dy, 0, edge)


def panel():
    import numpy as np
    from PIL import Image
    n = 96
    yy, xx = (np.mgrid[0:n, 0:n] + 0.5) / n
    out = np.zeros((n, n, 4))
    out[..., 3] = soft_box(xx, yy) * 0.62 * 255
    return Image.fromarray(np.rint(out).astype('uint8'), 'RGBA')


def clean(im, soft):
    """no light fringes: BO3's empty pixels are white, filtering draws them along the edges. They take the colour of their
    nearest drawn pixel; a solid picture's faintest pixels (its compression's noise, in its corners) become empty"""
    import numpy as np
    from PIL import Image
    a = np.asarray(im.convert('RGBA')).astype(np.int32).copy()
    a[..., 3][a[..., 3] <= (1 if soft else 8)] = 0
    filled = a[..., 3] > 0
    if filled.any():
        rgb = a[..., :3].astype(np.float64)
        rgb[~filled] = 0
        for _ in range(max(im.size)):
            if filled.all():
                break
            w = filled.astype(np.float64)
            total, weight = np.zeros_like(rgb), np.zeros_like(w)
            for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                sy, sx = slice(max(0, dy), a.shape[0] + min(0, dy)), slice(max(0, dx), a.shape[1] + min(0, dx))
                ty, tx = slice(max(0, -dy), a.shape[0] + min(0, -dy)), slice(max(0, -dx), a.shape[1] + min(0, -dx))
                total[ty, tx] += rgb[sy, sx] * w[sy, sx][..., None]
                weight[ty, tx] += w[sy, sx]
            new = ~filled & (weight > 0)
            rgb[new] = total[new] / weight[new][..., None]
            filled = filled | new
        a[..., :3] = np.rint(rgb)
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'), 'RGBA')


def without_gun(im):
    """the disc alone: each pixel far from its ring's usual colour takes the ring's (rings by their place in the ellipse)"""
    import numpy as np
    from PIL import Image, ImageFilter
    a = np.asarray(im.convert('RGBA')).astype(np.float32)
    h, w = a.shape[:2]
    solid = a[:, :, 3] > 150
    ys, xs = np.nonzero(solid)
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    rx, ry = (xs.max() - xs.min()) / 2, (ys.max() - ys.min()) / 2
    yy, xx = np.mgrid[0:h, 0:w]
    rho = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
    inside = rho < 0.86
    out = a.copy()
    # the colour down the disc by rows, from its rim (the gun is in the middle)
    rim = (rho > 0.74) & (rho < 0.90)
    rows = {}
    for y in range(h):
        sel = rim[y]
        if sel.any():
            rows[y] = np.median(a[y][sel], axis=0)
    ids = sorted(rows)
    for y in range(h):
        sel = inside[y]
        if not sel.any():
            continue
        base = rows[min(ids, key=lambda k: abs(k - y))]
        t = np.clip(rho[y][sel] / 0.86, 0, 1)[:, None]
        centre = base * np.array([0.72, 0.80, 0.86, 1.0])
        out[y][sel] = centre * (1 - t) + base * t
    soft = Image.fromarray(np.clip(out, 0, 255).astype('uint8'), 'RGBA')
    blur = soft.filter(ImageFilter.GaussianBlur(1.6))
    mask = Image.fromarray((np.clip((0.90 - rho) / 0.08, 0, 1) * 255).astype('uint8'), 'L')
    return Image.composite(blur, soft, mask)


def main():
    conv = bo3_level.Level.__new__(bo3_level.Level)
    conv.paks = bo3xpak.Paks(os.path.join(bo3zone.BO3, 'zone'))
    zones = []
    for name in ('zm_levelcommon', 'zm_factory', 'zm_common'):
        z = bo3zone.Zone(os.path.join(BLOCKS, name + '.blocks'))
        index = {}
        for h in z.assets(bo3zone.IMAGE):
            try:
                n = z.cstr(z.u64(h + 0xF8))
            except KeyError:
                continue
            if n and not n.startswith(','):
                index[n] = h
        zones.append((z, index))

    def load(name):
        for z, index in zones:
            if name in index:
                im = conv.decode(z, index[name])
                if im is not None:
                    return im
        raise SystemExit('no BO3 image ' + name)

    out = os.path.join(ENH, 'images', 'bo3_hud')
    os.makedirs(out, exist_ok=True)
    lines = ['// bo3 hud: begin']
    for key, name in list(IMAGES.items()) + list(DISCS.items()):
        im = load(name)
        if key in DISCS:
            im = without_gun(im)
        im = as_bo3(clean(im, key in SOFT), key)
        im.save(os.path.join(out, 'enh_bo3_%s.png' % key))
        lines.append('image,bo3_hud/enh_bo3_%s.png,rgba' % key)
    portrait_fade().save(os.path.join(out, 'enh_bo3_portrait_fade.png'))
    lines.append('image,bo3_hud/enh_bo3_portrait_fade.png,rgba')
    panel().save(os.path.join(out, 'enh_bo3_panel.png'))
    lines.append('image,bo3_hud/enh_bo3_panel.png,rgba')
    for key, (zone, name) in FONTS.items():
        z = bo3zone.Zone(os.path.join(BLOCKS, zone + '.blocks'))
        for h in z.assets(TTF):
            if z.cstr(z.u64(h)) == name:
                with open(os.path.join(ENH, 'fonts', key + '.ttf'), 'wb') as f:
                    f.write(z.read(z.u64(h + 16), z.u32(h + 8)))
                lines.append('ttf,fonts/%s.ttf' % key)
                break
        else:
            raise SystemExit('no BO3 font ' + name)
    lines.append('// bo3 hud: end')

    path = os.path.join(ENH, 'enh_ff.zone')
    with open(path, newline='') as f:
        text = f.read()
    eol = '\r\n' if '\r\n' in text else '\n'
    block = eol.join(lines)
    if '// bo3 hud: begin' in text:
        head, rest = text.split('// bo3 hud: begin', 1)
        text = head + block + rest.split('// bo3 hud: end', 1)[1]
    else:
        at = text.index('// objectives')
        text = text[:at] + block + eol + eol + text[at:]
    tmp = path + '.tmp'
    with open(tmp, 'w', newline='') as f:
        f.write(text)
    os.replace(tmp, path)
    print('%d images, %d fonts' % (len(IMAGES) + len(DISCS), len(FONTS)))


if __name__ == '__main__':
    main()
