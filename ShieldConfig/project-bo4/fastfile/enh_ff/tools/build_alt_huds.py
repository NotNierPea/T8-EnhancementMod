"""
The BO2 and Infinite Warfare styles of the alternative HUD (Lua/In-Game Side/AltHud/T6Hud.Lua, IW7Hud.Lua): their images
and fonts. Kingslayer Kyle's BO3 mod tools HUDs (Downloads/huds) bring their own PNGs and fonts; the BO3 stock images
the BO2 one draws (blood, dpad, chalk, score bar, rings) come from the Giant port's BO3 dumps, as in build_bo3_hud.py.

    python build_alt_huds.py        writes enh_ff/images/t6_hud/enh_t6_*.png, images/iw7_hud/enh_iw_*.png,
                                    fonts/enh_t6_*.ttf, fonts/enh_iw_*.ttf and the "// alt huds: begin/end" block of
                                    enh_ff.zone
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
CORE = r'C:\Users\yesma\Documents\GitHub\BO4 Custom Maps\Core\tools'
BLOCKS = r'C:\Users\yesma\Desktop\bo3 giant\dump\bo3\blocks'
HUDS = r'C:\Users\yesma\Downloads\huds'
T6 = os.path.join(HUDS, 'Call of Duty Black Ops 2')
IW = os.path.join(HUDS, 'Call of Duty Infinite Warfare')
T6_ART = os.path.join(T6, '_custom', 'kingslayer_kyle', 'ui', 't6', 'hud')
IW_ART = os.path.join(IW, '_custom', 'kingslayer_kyle', 'ui', 'iw7', 'hud')

# our name (enh_t6_<key>): the pack's PNG
T6_PNG = {
    'perk_quick': '_Perks/specialty_quickrevive_zombies', 'perk_jugg': '_Perks/specialty_juggernaut_zombies',
    'perk_speed': '_Perks/specialty_fastreload_zombies', 'perk_double': '_Perks/specialty_doubletap_zombies',
    'perk_stamin': '_Perks/specialty_marathon_zombies', 'perk_mule': '_Perks/specialty_mulekick_zombies',
    'perk_dead': '_Perks/specialty_ads_zombies', 'perk_widow': '_Perks/specialty_widows_wine_zombies',
    'perk_cherry': '_Perks/specialty_electric_cherry_zombies',
    'pu_insta': '_Powerups/specialty_instakill_zombies', 'pu_double': '_Powerups/specialty_2x_zombies',
    'pu_firesale': '_Powerups/specialty_firesale_zombies', 'pu_minigun': '_Powerups/specialty_deathmachine_zombies',
    'pu_blood': '_Powerups/specialty_zomblood_zombies',
    'grenade': '_Weapons/grenadeicon', 'monkey': '_Weapons/hud_cymbal_monkey',
}
# our name: BO3's stock image
T6_BO3 = {
    'blood': 'hud_dpad_blood', 'dpad': 'lui_dpad_circle', 'arrow': 'lui_arrow_global', 'scorebar': 'scorebar_zom_5',
    'ring': 'uie_t7_zm_hud_ammo_bbgummeterring', 'emblem': 'uie_t7_mp_icon_header_emblem',
    'panelcircle': 'uie_t7_core_hud_ammowidget_panelcircle',
}
for _n in range(1, 6):
    T6_BO3['chalk%d' % _n] = 'chalkmarks_%d' % _n
T6_FONTS = {'enh_t6_bigfont': 'bigFont.ttf'}

IW_PNG = {
    'score_bg': 'zm_pc_score_bg',
    'clap_arm': 'clapboard_arm', 'clap_base': 'clapboard_base', 'clap_small': 'clapboard_condensed',
    'perk_revive': 'cp_zmb_perk_icon_revive', 'perk_tough': 'cp_zmb_perk_icon_tough',
    'perk_flash': 'cp_zmb_perk_icon_flash', 'perk_ratatat': 'cp_zmb_perk_icon_ratatat',
    'perk_run': 'cp_zmb_perk_icon_run', 'perk_more': 'cp_zmb_perk_icon_more', 'perk_deadeye': 'cp_zmb_perk_icon_deadeye',
    'perk_widow': 'cp_zmb_perk_icon_widow', 'perk_zap': 'cp_zmb_perk_icon_zap', 'perk_boom': 'cp_zmb_perk_icon_boom',
    'pu_insta': 'zm_powerup_instakill', 'pu_double': 'zm_powerup_double_cash', 'pu_firesale': 'zm_powerup_fire_sale',
    'pu_maxammo': 'zm_powerup_max_ammo', 'pu_nuke': 'zm_powerup_nuke', 'pu_carpenter': 'zm_powerup_window_board',
    'pu_infinite': 'zm_powerup_infinite_ammo', 'pu_upgrade': 'zm_powerup_weapon_upgrade',
    'pu_glow': 'zm_powerup_glow_element', 'spinner': 'zm_tix_arcane_spinner',
    'wc_fan': 'zm_wc_fan', 'wc_card': 'zm_wc_fate_card_base', 'wc_triangle': 'zm_wc_triangle',
    'wc_circle': 'zm_wc_circle_bg', 'wc_glow_ring': 'zm_wc_card_glow_ring', 'wc_hoop': 'zm_wc_red_hoop',
    'wc_devil_top': 'zm_wc_devil_head_top', 'wc_devil_bottom': 'zm_wc_devil_head_bottom',
    'wc_devil_sad': 'zm_wc_devil_head_sad',
}
for _c in ('dempsey', 'nikolai', 'richtofen', 'takeo'):
    for _old in ('', '_old'):
        IW_PNG['main_%s%s' % (_c, _old)] = '_Characters/Main/zm_main_%s%s' % (_c, _old)
        IW_PNG['team_%s%s' % (_c, _old)] = '_Characters/Team/zm_team_%s%s' % (_c, _old)
IW_BO3 = {'ring': 'uie_t7_zm_hud_revive_ringtop'}
IW_FONTS = {'enh_iw_blender_bold': 'blender_pro_bold.ttf', 'enh_iw_blender_medium': 'blender_pro_medium.ttf',
            'enh_iw_clean': 'zm_clean.ttf'}
# the largest side an image keeps (twice or more its size on a 1080p screen is lost)
LIMIT = {'main_': 192, 'wc_devil_top': 256, 'wc_devil_bottom': 256, 'spinner': 256, 'wc_card': 192, 'wc_fan': 192}


def clean(im):
    """no fringes: empty pixels take the colour of their nearest drawn one (filtering draws them along the edges)"""
    import numpy as np
    from PIL import Image
    a = np.asarray(im.convert('RGBA')).astype(np.float64)
    filled = a[..., 3] > 0
    if filled.all() or not filled.any():
        return im.convert('RGBA')
    rgb = a[..., :3].copy()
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
    a[..., :3] = rgb
    return Image.fromarray(np.rint(np.clip(a, 0, 255)).astype('uint8'), 'RGBA')


def limit(im, key):
    from PIL import Image
    for prefix, side in LIMIT.items():
        if key.startswith(prefix) and max(im.size) > side:
            scale = side / max(im.size)
            return im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)
    return im


def bo3_images():
    sys.path.insert(0, CORE)
    import bo3_level
    import bo3xpak
    import bo3zone
    conv = bo3_level.Level.__new__(bo3_level.Level)
    conv.paks = bo3xpak.Paks(os.path.join(bo3zone.BO3, 'zone'))
    zones = []
    for name in ('zm_common', 'zm_levelcommon', 'core_ui', 'core_common'):
        z = bo3zone.Zone(os.path.join(BLOCKS, name + '.blocks'))
        index = {}
        for h in z.assets(bo3zone.IMAGE):
            try:
                n = z.cstr(z.u64(h + 0xF8))
            except KeyError:
                continue
            if n and not n.startswith(','):
                index.setdefault(n, h)
        zones.append((z, index))

    def load(name):
        for z, index in zones:
            if name in index:
                im = conv.decode(z, index[name])
                if im is not None:
                    return im
        raise SystemExit('no BO3 image ' + name)
    return load


def fire_frames(out, lines):
    """IW's fire flipbook (4 frames side by side) as 4 images: the HUD steps through them itself"""
    from PIL import Image
    im = Image.open(os.path.join(IW_ART, 'zm_wc_fire_loop.png')).convert('RGBA')
    side = im.height
    for frame in range(im.width // side):
        part = clean(im.crop((frame * side, 0, (frame + 1) * side, side)))
        part.save(os.path.join(out, 'enh_iw_wc_fire%d.png' % frame))
        lines.append('image,iw7_hud/enh_iw_wc_fire%d.png,rgba' % frame)


MAIN_INSIDE = (14, 17, 242, 357)  # inside a big card's white line, of 256x371 (IW7Hud.Lua CARD_INSIDE)
TEAM_CORNERS = [(30, 17), (126, 17), (94, 112), (0, 112)]  # a small card's parallelogram, of 128x128 (TEAM_INSIDE)


def halftone(w, h, mask):
    """IW's card back: a dark red gradient under dots growing to the bottom"""
    from PIL import Image
    im = Image.new('RGBA', (w, h))
    px = im.load()
    top, bottom = (24, 20, 26), (78, 26, 34)
    for y in range(h):
        t = y / max(1, h - 1)
        base = [top[i] + (bottom[i] - top[i]) * t for i in range(3)]
        r = 0.12 + 0.3 * t
        for x in range(w):
            gx, gy = (x + y) / 7.0, (x - y) / 7.0
            dx, dy = gx - round(gx), gy - round(gy)
            k = 1.55 if dx * dx + dy * dy < r * r else 1
            px[x, y] = tuple(min(255, int(v * k)) for v in base) + (255,)
    im.putalpha(mask)
    return im


def iw_cards(out, lines):
    """IW's character cards for characters it has no art of: the big card's frame (Dempsey's, emptied inside its line) and
    back, the small card's outline and back; the game's portrait goes between (IW7Hud.Lua)"""
    from PIL import Image, ImageDraw
    src = Image.open(os.path.join(IW_ART, '_Characters', 'Main', 'zm_main_dempsey.png')).convert('RGBA')
    frame = src.copy()
    px = frame.load()
    x0, y0, x1, y1 = MAIN_INSIDE
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = (0, 0, 0, 0)
    mask = Image.new('L', src.size, 0)
    ImageDraw.Draw(mask).rectangle((x0 - 1, y0 - 1, x1, y1), fill=255)
    cards = {'card_frame': frame, 'card_back': halftone(src.width, src.height, mask)}
    s = 4
    big = Image.new('L', (128 * s, 128 * s), 0)
    ImageDraw.Draw(big).polygon([(x * s, y * s) for x, y in TEAM_CORNERS], fill=255)
    cards['team_back'] = halftone(128, 128, big.resize((128, 128), Image.LANCZOS))
    line = Image.new('L', (128 * s, 128 * s), 0)
    ImageDraw.Draw(line).polygon([(x * s, y * s) for x, y in TEAM_CORNERS], outline=255, width=2 * s)
    outline = Image.new('RGBA', (128, 128), (255, 255, 255, 0))
    outline.putalpha(line.resize((128, 128), Image.LANCZOS))
    cards['team_frame'] = outline
    for key, im in cards.items():
        im = limit(im, 'main_' if key.startswith('card') else key)
        im.save(os.path.join(out, 'enh_iw_%s.png' % key))
        lines.append('image,iw7_hud/enh_iw_%s.png,rgba' % key)


def square(out, lines):
    from PIL import Image
    Image.new('RGBA', (8, 8), (255, 255, 255, 255)).save(os.path.join(out, 'enh_iw_square.png'))
    lines.append('image,iw7_hud/enh_iw_square.png,rgba')


PREVIEWS = ('bo4', 'enh', 'bo3', 'bo2', 'iw')


def previews(lines):
    """the HUD menu's pictures (Lua/Frontend Side/Settings Menu/HudMenu.lua): images/hud_previews/source/<style>.png
    (a screenshot, any size: it's fitted to 16:9) -> enh_hudpreview_<style>.png, 1280x720, the linker's usual format"""
    from PIL import Image
    folder = os.path.join(ENH, 'images', 'hud_previews')
    for key in PREVIEWS:
        for ext in ('png', 'jpg', 'webp'):
            path = os.path.join(folder, 'source', '%s.%s' % (key, ext))
            if os.path.exists(path):
                break
        else:
            raise SystemExit('no preview source for ' + key)
        Image.open(path).convert('RGB').resize((1280, 720), Image.LANCZOS).save(
            os.path.join(folder, 'enh_hudpreview_%s.png' % key))
        lines.append('image,hud_previews/enh_hudpreview_%s.png' % key)


def build(prefix, folder, png_dir, pngs, bo3, fonts, font_dir, load, lines):
    from PIL import Image
    out = os.path.join(ENH, 'images', folder)
    os.makedirs(out, exist_ok=True)
    for key, name in pngs.items():
        im = Image.open(os.path.join(png_dir, name.replace('/', os.sep) + '.png'))
        im = limit(clean(im), key)
        im.save(os.path.join(out, '%s_%s.png' % (prefix, key)))
        lines.append('image,%s/%s_%s.png,rgba' % (folder, prefix, key))
    for key, name in bo3.items():
        im = limit(clean(load(name)), key)
        im.save(os.path.join(out, '%s_%s.png' % (prefix, key)))
        lines.append('image,%s/%s_%s.png,rgba' % (folder, prefix, key))
    for key, name in fonts.items():
        with open(os.path.join(font_dir, name), 'rb') as f:
            data = f.read()
        with open(os.path.join(ENH, 'fonts', key + '.ttf'), 'wb') as f:
            f.write(data)
        lines.append('ttf,fonts/%s.ttf' % key)
    return out


def main():
    load = bo3_images()
    lines = ['// alt huds: begin', '// bo2 (t6)']
    build('enh_t6', 't6_hud', T6_ART, T6_PNG, T6_BO3, T6_FONTS, os.path.join(T6, 'your_maps_folder', 'fonts'), load,
          lines)
    lines.append('// infinite warfare (iw7)')
    out = build('enh_iw', 'iw7_hud', IW_ART, IW_PNG, IW_BO3, IW_FONTS, os.path.join(IW, 'your_maps_folder', 'fonts'),
                load, lines)
    fire_frames(out, lines)
    iw_cards(out, lines)
    square(out, lines)
    lines.append('// the hud menu\'s previews')
    previews(lines)
    lines.append('// alt huds: end')

    path = os.path.join(ENH, 'enh_ff.zone')
    with open(path, newline='') as f:
        text = f.read()
    eol = '\r\n' if '\r\n' in text else '\n'
    block = eol.join(lines)
    if '// alt huds: begin' in text:
        head, rest = text.split('// alt huds: begin', 1)
        text = head + block + rest.split('// alt huds: end', 1)[1]
    else:
        at = text.index('// objectives')
        text = text[:at] + block + eol + eol + text[at:]
    tmp = path + '.tmp'
    with open(tmp, 'w', newline='') as f:
        f.write(text)
    os.replace(tmp, path)
    print('%d lines' % (len(lines) - 4))


if __name__ == '__main__':
    main()
