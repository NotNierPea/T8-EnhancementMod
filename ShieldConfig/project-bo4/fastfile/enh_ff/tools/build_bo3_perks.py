"""
Classic Mode's perk machines, bottles and totems for enh_ff: BO3's machines (off and powered on), BO3's bottles on the
stock bottle weapon, the stock Quick Revive totem with each perk's icon, BO3's machine lights. Who's Who's machine,
light and bottle skin come from Harry's perks pack (HB21).

python build_bo3_perks.py
"""
import copy
import json
import os
import re
import shutil
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
CORE = r'C:\Users\yesma\Documents\GitHub\BO4 Custom Maps\Core'
sys.path.insert(0, os.path.join(CORE, 'tools'))
import bo3zone as B  # noqa: E402
import bo3xpak  # noqa: E402
import bo3_level  # noqa: E402
import bo3_fx  # noqa: E402
import xbin  # noqa: E402
import efx  # noqa: E402
import build_dg2 as D  # noqa: E402
import weapondef_fields  # noqa: E402

BLOCKS = r'C:\Users\yesma\Desktop\bo3 nacht\dump\bo3\blocks'
WORK = r'C:\Users\yesma\Desktop\bo3 nacht\enh_perks_work'
STOCK = os.path.join(HERE, 'stock')
OUT = os.path.join(ENH, 'bo3_perks')
IMAGES = os.path.join(ENH, 'images', 'bo3_perks')
ZONE = os.path.join(ENH, 'enh_ff.zone')
BEGIN = '// bo3 perks: begin'
END = '// bo3 perks: end'
MASK = 0x7FFFFFFFFFFFFFFF

MACHINES = {'jugg': 'p7_zm_vending_jugg', 'speed': 'p7_zm_vending_sleight', 'double': 'p7_zm_vending_doubletap2',
            'vulture': 'p7_zm_vending_nuke', 'elemental': 'p7_zm_vending_marathon', 'wonderfizz': 'p7_zm_vending_wonder'}
LIGHTS = {'jugg': 'zombie/fx_perk_juggernaut_zmb', 'speed': 'zombie/fx_perk_sleight_of_hand_zmb',
          'double': 'zombie/fx_perk_doubletap2_zmb', 'vulture': 'zombie/fx_perk_mule_kick_zmb',
          'elemental': 'zombie/fx_perk_stamin_up_zmb', 'wonderfizz': 'dlc1/castle/fx_wonder_fizz_light_green'}
# Who's Who from Harry's perks pack (BO3 mod tools files): BO2's machine (one mesh off and on; on = its _m glow map),
# its light effect (.efx), BO3's bottle in Who's Who's skin
HB21 = r'C:\Users\yesma\Desktop\hb21_perks_v3.1.1'
HB21_MODELS = os.path.join(HB21, 'model_export', 'black_ops_2', 'p6_zm_vending_chugabud')
HB21_MACHINES = {'whos_who': 'p6_zm_vending_chugabud'}
HB21_MATERIALS = {'mtl_p6_zm_vending_chugabud': ('i_mtl_zombie_vending_chug_a_bud', False),
                  'mtl_p6_zm_chugabud_glass': ('i_mtl_p6_zm_chugabud_glass', True)}
HB21_LIGHTS = {'whos_who': os.path.join(HB21, 'share', 'raw', 'fx', 'harry', 'zm_perks', 'fx_perk_whos_who_light.efx')}
HB21_SKINS = {'whos_who': {part: 'i_wpn_t7_zmb_perk_bottle_%s_whoswho_c' % part for part in ('metal', 'paper', 'water')}}
# (BO3 fx materials BO4 hasn't, as BO4's nearest)
HB21_FX_MATERIALS = {'gfx_smk_billow_whisp_anim_lit': 'ei/gfx_smk_whisp_anim_lit'}
# (BO3's fx light intensities, 28-64 here, against BO4's stock 2 at radius 50; BO3's aimed spots become omni lights here,
# so their 90 unit radii lit whole walls and the ceiling: 1/16, then 1/32 capped 1.25 were still too bright)
HB21_LIGHT_SCALE, HB21_LIGHT_MAX, HB21_LIGHT_RADIUS = 1 / 64, 0.6, 50.0
# a light element's samples (arrays[2]): halves of 0x34, the intensity at 0x20, the radius at 0x28
LIGHT_SAMPLE, LIGHT_INTENSITY, LIGHT_RADIUS = 0x34, 0x20, 0x28
BOTTLES = {'jugg': 'jugg', 'speed': 'speed', 'double': '2tap', 'vulture': 'mule', 'whos_who': 'rev', 'elemental': 'stimup'}
ICONS = {'jugg': 'jugg_classic', 'speed': 'speed_classic', 'double': 'double_classic', 'vulture': 'vult_classic',
         'whos_who': 'who_classic', 'elemental': 'elem_classic'}

BOTTLE_WEAPON = 'zombie_perk_bottle_revive'
TOTEM_WEAPON = 'zombie_perk_totem_quick_revive'
BOTTLE_VIEW_SKELETON = 'hash_562b2ac4b47b2a08'
TOTEM_VIEW, TOTEM_WORLD = 'hash_293c4245074d0fba', 'hash_5ab0c97c0495b86d'
TOTEM_ICON_MATERIAL = 'hash_4aeb3fb94d8df2c0'
WEAPON_NOT_REFS = {'a58', 'a60'}
TUNABLES_NAME = 0x40
VIEW_SLOT, WORLD_SLOT = 'a70', 'cc8'

FLAT = {'glossMap': '#hash_903dd7f6bd2ee1ed', 'normalMap': '#hash_8c3c2dcaa1919434', 'aoMap': '#hash_bfd1eb9d1e41b805'}
GLOSS_RANGE = [0, 4]
EMISSIVE_ON = [1.0, 1.0, 1.0]
GLOW_PARTS = ('sign', 'logo', '_light')
GLOW_MASK_MEAN = 200
NORMAL, GLOSS, AO, THICKNESS = 0x59D30D0F, 0x6D0A6C98, 0x07176BF2, 0x2335512A
ALPHA = 0x34D849D5
EMISSIVE_MAPS = (0x34614347, 0xC089AC16)
TRANS_GLOSS = {'glass': [10, 10], 'decal': [2, 2]}


def fnv(s):
    h = 0xcbf29ce484222325
    for c in s.lower().encode():
        h = ((h ^ c) * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF
    return h & MASK


def hname(n):
    return 'hash_%x' % fnv(n)


def write_json(path, d):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', newline='\n') as f:
        json.dump(d, f, indent=4)
        f.write('\n')


class Converter:
    def __init__(self):
        os.makedirs(os.path.join(WORK, 'images'), exist_ok=True)
        self.z = B.Zone(os.path.join(BLOCKS, 'zm_levelcommon.blocks'))
        self.extra = [B.Zone(os.path.join(BLOCKS, n + '.blocks')) for n in ('zm_prototype', 'zm_common', 'core_common')]
        self.paks = bo3xpak.Paks(os.path.join(B.BO3, 'zone'))
        self.level = bo3_level.Level(self.extra[0], self.paks, [self.z] + self.extra)
        self.level.out = WORK
        self.index = {}
        for zz in [self.z] + self.extra:
            for h in zz.assets(B.MATERIAL):
                n = zz.cstr(zz.u64(h)) or ''
                if n and not n.startswith(','):
                    self.index.setdefault(n, (zz, h))
        self.materials = {}
        self.colors = {}
        self.lines = []
        self.rows = []
        # a bottle skin: {part ("metal" ...): HB21 colour image}, for the materials named _<part>_
        self.skin = None

    def decoded(self, zone, img):
        name = (zone.cstr(zone.u64(img + 0xF8)) or '').lstrip(',')
        if not name or name.startswith('$'):
            return None
        got = self.level.resolve(B.IMAGE, None, zone, img)
        if got[0] is None:
            return None
        png = self.level.image(got)
        return os.path.join(WORK, 'images', png) if png else None

    def image(self, zone, img, suffix=''):
        path = self.decoded(zone, img)
        if not path:
            return None
        ours = 'enh_bo3_' + os.path.basename(path)
        os.makedirs(IMAGES, exist_ok=True)
        shutil.copy2(path, os.path.join(IMAGES, ours))
        return 'bo3_perks/' + ours + suffix

    def average(self, zone, img):
        path = self.decoded(zone, img)
        if not path:
            return None
        from PIL import Image
        return Image.open(path).convert('RGB').resize((1, 1), Image.BOX).getpixel((0, 0))

    def bake(self, name, zone, m, imgs, cs):
        from PIL import Image
        ct = (cs.get('colorTint') or [1.0, 1.0, 1.0])[:3]
        ct1 = (cs.get('colorTint1') or [1.0, 1.0, 1.0])[:3]
        mask_path = self.decoded(zone, imgs[bo3_level.MASK])
        if not mask_path:
            return None
        mk = Image.open(mask_path).convert('L')
        size = (min(1024, mk.size[0]), min(1024, mk.size[1]))
        mk = mk.resize(size, Image.BOX)
        base_name = (zone.cstr(zone.u64(imgs[bo3_level.COLOR] + 0xF8)) or '').lstrip(',') if bo3_level.COLOR in imgs else '$black_color'
        if base_name.startswith('$'):
            g = bo3_level._lin(bo3_level.BAKE_CONSTANTS.get(base_name, 128))
            rgb = [g * ct[c] for c in range(3)]
            spec = cs.get('specColorTint')
            if max(rgb) < 0.01 and spec:
                rgb = [spec[c] * bo3_level.METAL_ALBEDO for c in range(3)]
            base = Image.new('RGB', size, tuple(bo3_level._srgb(v) for v in rgb))
        elif 'micro' in base_name:
            avg = self.average(zone, imgs[bo3_level.COLOR])
            base = Image.new('RGB', size, tuple(bo3_level._srgb(bo3_level._lin(avg[c]) * ct[c]) for c in range(3)))
        else:
            path = self.decoded(zone, imgs[bo3_level.COLOR])
            base = Image.open(path).convert('RGB').resize(size, Image.BOX)
            luts = [[bo3_level._srgb(bo3_level._lin(v) * ct[c]) for v in range(256)] for c in range(3)]
            base = Image.merge('RGB', [base.getchannel(c).point(luts[c]) for c in range(3)])
        if bo3_level.DETAIL in imgs and not (zone.cstr(zone.u64(imgs[bo3_level.DETAIL] + 0xF8)) or '').lstrip(',').startswith('$'):
            avg = self.average(zone, imgs[bo3_level.DETAIL])
            layer = Image.new('RGB', size, tuple(bo3_level._srgb(bo3_level._lin(avg[c]) * ct1[c]) for c in range(3)))
        else:
            layer = Image.new('RGB', size, tuple(bo3_level._srgb(v) for v in ct1))
        png = 'enh_bo3_bake_%s.png' % name
        Image.composite(layer, base, mk).save(os.path.join(IMAGES, png))
        return 'bo3_perks/' + png

    def emissive(self, name, color_path, zone, imgs):
        for sem in EMISSIVE_MAPS:
            if sem in imgs:
                em = self.image(zone, imgs[sem])
                if em:
                    return em
        if any(k in name for k in GLOW_PARTS):
            return color_path
        thick = imgs.get(THICKNESS)
        tpath = self.decoded(zone, thick) if thick else None
        if not tpath:
            return None
        from PIL import Image, ImageChops, ImageStat
        t = Image.open(tpath).convert('L')
        if ImageStat.Stat(t).mean[0] > GLOW_MASK_MEAN:
            return None
        top = t.getextrema()[1] or 1
        c = Image.open(os.path.join(ENH, 'images', color_path.split(',')[0])).convert('RGB')
        t = t.point(lambda v: min(255, v * 255 // top)).resize(c.size, Image.BILINEAR)
        png = 'enh_bo3_glow_%s.png' % name
        ImageChops.multiply(c, Image.merge('RGB', (t, t, t))).save(os.path.join(IMAGES, png))
        return 'bo3_perks/' + png

    def with_alpha(self, name, color, zone, img):
        path = self.decoded(zone, img)
        if not path:
            return color
        from PIL import Image
        c = Image.open(os.path.join(ENH, 'images', color)).convert('RGBA')
        a = Image.open(path).convert('L').resize(c.size, Image.BILINEAR)
        c.putalpha(a)
        png = 'enh_bo3_%s_ca.png' % name
        c.save(os.path.join(IMAGES, png))
        return 'bo3_perks/' + png

    def material(self, z, addr, on=False):
        raw = (z.cstr(z.u64(addr)) or '').lstrip(',')
        name = bo3_level.clean(raw)
        found = self.index.get(raw)
        if not found:
            return None
        zone, m = found
        ts = zone.u64(m + 0x278)
        tech = (zone.name(ts) if zone.valid(ts, 8) else '').lower().split('/')[-1]
        glow = ('backlit' in tech or 'emissive' in tech) and 'decal' not in tech and 'glass' not in tech
        skin = next((s for part, s in (self.skin or {}).items() if '_%s_' % part in name + '_'), None)
        key = name + ('_on' if on and glow else '') + ('_' + skin if skin else '')
        if key in self.materials:
            return self.materials[key]
        imgs = {}
        for j in range(zone.u8(m + 0x270)):
            e = zone.u64(m + 0x280) + 0x20 * j
            imgs[zone.u32(e + 8)] = zone.u64(e)
        if on and glow:
            off = self.material(z, addr, False)
            em = self.emissive(name, self.colors[off], zone, imgs)
            if not em:
                self.materials[key] = off
                return off
        cs = bo3_level.shader_constants(zone, m)
        ours = 'enh_bo3_' + name.replace('mtl_', '') + ('_on' if on and glow else '') + ('_hb21' if skin else '')
        textures = {}
        values = {}
        if 'micro_tile_blend' in tech and bo3_level.MASK in imgs:
            color = self.bake(name, zone, m, imgs, cs)
        else:
            color = None
            for sem in (bo3_level.COLOR, bo3_level.DETAIL):
                if sem in imgs:
                    color = self.image(zone, imgs[sem])
                    if color:
                        break
            ct = (cs.get('colorTint') or [1.0, 1.0, 1.0])[:3]
            if any(abs(v - 1) > 0.02 for v in ct):
                values['colorTint'] = [round(v, 4) for v in ct]
        if not color:
            grey = bo3_level.CONSTANTS.get((zone.cstr(zone.u64(imgs[bo3_level.COLOR] + 0xF8)) or '').lstrip(','), 150) if bo3_level.COLOR in imgs else 150
            from PIL import Image
            png = 'enh_bo3_const_%d.png' % grey
            Image.new('RGBA', (4, 4), (grey, grey, grey, 255)).save(os.path.join(IMAGES, png))
            color = 'bo3_perks/' + png
        if skin:
            color = hb21_image(skin)
        if ('decal' in tech or 'glass' in tech or 'transparent' in tech) and 'emissive' not in tech:
            template = 'material_trans'
            textures['colorMap'] = self.with_alpha(name, color, zone, imgs[ALPHA]) if ALPHA in imgs and not skin else color
            values = {'glossRange': TRANS_GLOSS['glass' if 'glass' in tech else 'decal']}
        else:
            template = 'material_clip' if 'alphatest' in tech else 'material_emissive_lit' if on and glow else 'material_model'
            textures = dict(FLAT, colorMap=color)
            for sem, slot, opt in ((NORMAL, 'normalMap', ',linear'), (GLOSS, 'glossMap', ',bc4'), (AO, 'aoMap', ',bc4')):
                if sem in imgs and 'micro' not in (zone.cstr(zone.u64(imgs[sem] + 0xF8)) or ''):
                    got = self.image(zone, imgs[sem], opt)
                    if got:
                        textures[slot] = got
            values['glossRange'] = GLOSS_RANGE
            if on and glow:
                textures['emissiveMap'] = em
                values['emissiveTint1'] = EMISSIVE_ON
        self.colors[ours] = color
        textures = {k: v if v.startswith('#') else v + ',stream' for k, v in textures.items()}
        d = {'name': ours, 'template': '../templates/%s.json' % template, 'textures': textures}
        if values:
            d['values'] = values
        write_json(os.path.join(OUT, 'materials', ours + '.json'), d)
        self.lines.append('material,bo3_perks/materials/%s.json' % ours)
        self.materials[key] = ours
        return ours

    def model(self, bo3, name, rigid=True, on=False, skeleton=None, rename=None, collision='none'):
        model, addrs = D.decode_model(self.z, self.paks, bo3)
        if rigid:
            for v in model['verts']:
                v['weights'] = [(0, 1.0)]
            model['bones'] = [dict(model['bones'][0], name='tag_origin', parent=-1, offset=(0.0, 0.0, 0.0),
                                   x=(1.0, 0.0, 0.0), y=(0.0, 1.0, 0.0), z=(0.0, 0.0, 1.0))]
        for b in model['bones']:
            b['name'] = (rename or {}).get(b['name'], b['name'])
        mats = {}
        keep = []
        for i, (mat, addr) in enumerate(zip(model['materials'], addrs)):
            ours = self.material(self.z, addr, on)
            if ours:
                mats[mat['name']] = 'bo3_perks/materials/%s.json' % ours
                keep.append(i)
        index = {old: new for new, old in enumerate(keep)}
        model['faces'] = [dict(f, material=index[f['material']]) for f in model['faces'] if f['material'] in index]
        model['materials'] = [model['materials'][i] for i in keep]
        os.makedirs(os.path.join(OUT, 'models'), exist_ok=True)
        xbin.write_gltf(model, os.path.join(OUT, 'models', name + '.gltf'))
        d = {'name': name, 'templateModel': '../templates/xmodel_rigid.json', 'templateMesh': '../templates/xmodelmesh_rigid.json',
             'gltf': '../models/%s.gltf' % name, 'materials': mats, 'collision': collision}
        if skeleton:
            d['skeleton'] = skeleton
        write_json(os.path.join(OUT, 'xmodels', name + '.json'), d)
        self.lines.append('xmodel,bo3_perks/xmodels/%s.json' % name)
        self.rows.append('model,' + name)
        print('bo3 perks: %s from %s, %d tris, %d materials' % (name, bo3, len(model['faces']), len(mats)))


def stock(path):
    return json.load(open(os.path.join(STOCK, path)))


def swap_hashes(blob, renames):
    out = bytearray(blob)
    for off in range(0, len(out) - 7, 8):
        v = struct.unpack_from('<Q', out, off)[0]
        if v and (v & MASK) in renames:
            struct.pack_into('<Q', out, off, renames[v & MASK] | (v & ~MASK))
    return out


def ref(v, models):
    if isinstance(v, str) and v.startswith('#hash_'):
        h = int(v[6:], 16) & MASK
        return ',' + models.get(h, 'hash_%x' % h)
    if isinstance(v, list):
        return [ref(e, models) for e in v]
    if isinstance(v, dict):
        return {k: ref(e, models) if k == 'models' else e for k, e in v.items()}
    return v


def weapon(source, name, view, world):
    x = copy.deepcopy(stock('weapons/%s.json' % source))
    renames = {fnv(source): fnv(name)}
    x['header'] = swap_hashes(bytes.fromhex(x['header']), renames).hex()
    for k, slot in enumerate(sorted(WEAPON_NOT_REFS)):
        t = x['slots'].get(slot)
        if t:
            tun = bytearray(bytes.fromhex(t['header']))
            own = fnv('%s_tunables%s' % (name, k or ''))
            struct.pack_into('<Q', tun, TUNABLES_NAME, own | (struct.unpack_from('<Q', tun, TUNABLES_NAME)[0] & ~MASK))
            t['header'] = tun.hex()
            if 'tunables%d' % (k + 1) in x:
                x['tunables%d' % (k + 1)] = '#' + 'hash_%x' % own
    x['name'] = '#' + hname(name)
    x['slots'] = {k: v if k in WEAPON_NOT_REFS else ref(v, {}) for k, v in x['slots'].items()}
    x['slots'][VIEW_SLOT] = [',' + view]
    x['slots'][WORLD_SLOT] = [',' + world]
    weapondef_fields.sync(x)
    write_json(os.path.join(OUT, 'weapons', name + '.json'), x)
    return 'weapon,bo3_perks/weapons/%s.json' % name


def totem_model(source, name, icon_material):
    x = copy.deepcopy(stock('xmodels/%s.json' % source))
    x['name'] = name
    x['header'] = swap_hashes(bytes.fromhex(x['header']), {int(source[5:], 16): fnv(name)}).hex()
    x['meshes'] = [(',' + m[1:]) if isinstance(m, str) and m.startswith('#') else m for m in x['meshes']]
    for mm in x['meshMaterials']:
        mm['materials'] = [icon_material if isinstance(m, str) and m.lstrip('#') == TOTEM_ICON_MATERIAL else m for m in mm['materials']]
    write_json(os.path.join(OUT, 'xmodels', name + '.json'), x)
    return 'xmodel,bo3_perks/xmodels/%s.json' % name


def totem_icon(perk):
    from PIL import Image
    src = Image.open(os.path.join(ENH, 'images', ICONS[perk] + '.png')).convert('RGBA').resize((512, 512), Image.LANCZOS)
    color = Image.new('RGBA', src.size, (0, 0, 0, 255))
    color.alpha_composite(src)
    color = color.convert('RGB')
    lo = color.point(lambda v: max(0, min(255, (v - 170) * 3)))
    r, g, b = lo.split()
    from PIL import ImageChops
    e = ImageChops.darker(ImageChops.darker(r, g), b)
    os.makedirs(IMAGES, exist_ok=True)
    color.save(os.path.join(IMAGES, 'enh_totem_icon_%s.png' % perk))
    Image.merge('RGB', (e, e, e)).save(os.path.join(IMAGES, 'enh_totem_icon_%s_e.png' % perk))
    x = copy.deepcopy(stock('materials/%s.json' % TOTEM_ICON_MATERIAL))
    name = 'enh_totem_icon_%s' % perk
    x['name'] = name
    x['header'] = swap_hashes(bytes.fromhex(x['header']), {int(TOTEM_ICON_MATERIAL[5:], 16): fnv(name)}).hex()
    for t in x['textureTable']:
        if t['type'] == 'colorMap':
            t['image'] = 'bo3_perks/enh_totem_icon_%s.png' % perk
        elif t['type'] == 'emissiveMap':
            t['image'] = 'bo3_perks/enh_totem_icon_%s_e.png' % perk
    write_json(os.path.join(OUT, 'materials', name + '.json'), x)
    return name


def hb21_image(stem, suffix='', mode=None):
    """an image of Harry's pack (a .tif of the machine's _images) as our png"""
    from PIL import Image
    folder = os.path.join(HB21_MODELS, '_images')
    src = [f for f in os.listdir(folder) if f.rsplit('.', 1)[0] == stem][0]
    im = Image.open(os.path.join(folder, src))
    im = im.convert(mode or ('RGBA' if 'A' in im.getbands() else 'RGB'))
    os.makedirs(IMAGES, exist_ok=True)
    png = 'enh_hb21_%s.png' % stem[2:]
    im.save(os.path.join(IMAGES, png))
    return 'bo3_perks/' + png + suffix


def hb21_material(conv, mat_name, on):
    stem, glass = HB21_MATERIALS[mat_name]
    ours = 'enh_hb21_' + mat_name.replace('mtl_', '') + ('_on' if on and not glass else '')
    if 'hb21:' + ours in conv.materials:
        return ours
    if glass:
        template, values = 'material_trans', {'glossRange': TRANS_GLOSS['glass']}
        textures = {'colorMap': hb21_image(stem + '_c', mode='RGBA')}
    else:
        # (RGB colour: material_emissive_lit cuts where the colour's alpha is under half)
        template, values = 'material_model', {'glossRange': GLOSS_RANGE}
        textures = dict(FLAT, colorMap=hb21_image(stem + '_c', mode='RGB'), normalMap=hb21_image(stem + '_n', ',linear', 'RGB'),
                        glossMap=hb21_image(stem + '_g', ',bc4', 'L'))
        if on:
            template = 'material_emissive_lit'
            textures['emissiveMap'] = hb21_image(stem + '_m', mode='RGB')
            values['emissiveTint1'] = EMISSIVE_ON
    textures = {k: v if v.startswith('#') else v + ',stream' for k, v in textures.items()}
    write_json(os.path.join(OUT, 'materials', ours + '.json'), {'name': ours, 'template': '../templates/%s.json' % template,
                                                                'textures': textures, 'values': values})
    conv.lines.append('material,bo3_perks/materials/%s.json' % ours)
    conv.materials['hb21:' + ours] = ours
    return ours


def hb21_model(conv, src, name, on=False):
    """a machine of Harry's pack (an xmodel_bin) as our rigid model"""
    model = xbin.read_model(os.path.join(HB21_MODELS, src + '.XMODEL_BIN'))
    for v in model['verts']:
        v['weights'] = [(0, 1.0)]
    model['bones'] = [dict(model['bones'][0], name='tag_origin', parent=-1, offset=(0.0, 0.0, 0.0),
                           x=(1.0, 0.0, 0.0), y=(0.0, 1.0, 0.0), z=(0.0, 0.0, 1.0))]
    mats = {m['name']: 'bo3_perks/materials/%s.json' % hb21_material(conv, m['name'], on) for m in model['materials']}
    os.makedirs(os.path.join(OUT, 'models'), exist_ok=True)
    xbin.write_gltf(model, os.path.join(OUT, 'models', name + '.gltf'))
    write_json(os.path.join(OUT, 'xmodels', name + '.json'), {
        'name': name, 'templateModel': '../templates/xmodel_rigid.json', 'templateMesh': '../templates/xmodelmesh_rigid.json',
        'gltf': '../models/%s.gltf' % name, 'materials': mats, 'collision': 'hull'})
    conv.lines.append('xmodel,bo3_perks/xmodels/%s.json' % name)
    conv.rows.append('model,' + name)
    print('bo3 perks: %s from HB21 %s, %d tris, %d materials' % (name, src, len(model['faces']), len(mats)))


def lights(conv):
    fxc = bo3_fx.Converter(conv.z)
    made = {}

    def own(raw, cloud=False):
        base = raw.lstrip(',').split('/')[-1]
        if base in made:
            return made[base]
        found = conv.index.get(raw.lstrip(','))
        png = None
        if found:
            zz, m = found
            for j in range(zz.u8(m + 0x270)):
                e = zz.u64(m + 0x280) + 0x20 * j
                if zz.u32(e + 8) == bo3_level.COLOR:
                    png = conv.image(zz, zz.u64(e))
        if not png:
            made[base] = None
            return None
        name = 'enh_bo3_fx_' + base
        kind = 'pcloud' if cloud else 'em'
        textures = {'colorMap': png} if kind == 'pcloud' else {'colorMap': png, 'emissiveMap': png}
        write_json(os.path.join(OUT, 'materials', name + '.json'), {'name': name, 'template': '../templates/material_fx_%s.json' % kind,
                                                                   'textures': textures})
        made[base] = name
        return name

    lines, names = [], {}
    for perk, bo3 in LIGHTS.items():
        name = 'enh/bo3_perk_light_%s' % perk
        d = fxc.convert(bo3, name, own)
        if not d:
            print('bo3 perks: no light for %s (%s)' % (perk, bo3))
            continue
        write_json(os.path.join(OUT, 'fx', 'bo3_perk_light_%s.json' % perk), d)
        lines.append('fx,bo3_perks/fx/bo3_perk_light_%s.json' % perk)
        names[perk] = name
    for perk, path in HB21_LIGHTS.items():
        name = 'enh/bo3_perk_light_%s' % perk
        mats = dict(HB21_FX_MATERIALS)
        for n in sorted(set(re.findall(r'"(gfx_\w+)"', open(path).read())) - set(mats)):
            got = fxc.material(n, None)
            if got:
                mats[n] = got
            else:
                print('bo3 perks: HB21 fx material %s: none in BO4' % n)
        d = efx.convert(path, name, mats)
        for e in d['elems']:
            if e.get('lightDef'):
                a = bytearray(bytes.fromhex(e['arrays'][2]))
                for half in range(0, len(a) - LIGHT_SAMPLE + 1, LIGHT_SAMPLE):
                    i, r = half + LIGHT_INTENSITY, half + LIGHT_RADIUS
                    struct.pack_into('<f', a, i, min(HB21_LIGHT_MAX, struct.unpack_from('<f', a, i)[0] * HB21_LIGHT_SCALE))
                    struct.pack_into('<f', a, r, min(HB21_LIGHT_RADIUS, struct.unpack_from('<f', a, r)[0]))
                e['arrays'][2] = a.hex()
        write_json(os.path.join(OUT, 'fx', 'bo3_perk_light_%s.json' % perk), d)
        lines.append('fx,bo3_perks/fx/bo3_perk_light_%s.json' % perk)
        names[perk] = name
    for name, d in sorted(fxc.children.items()):
        f = name.split('/')[-1]
        write_json(os.path.join(OUT, 'fx', f + '.json'), d)
        lines.append('fx,bo3_perks/fx/%s.json' % f)
    for w in fxc.warnings:
        print('bo3 perks: fx: ' + w)
    mats = ['material,bo3_perks/materials/%s.json' % n for n in sorted(v for v in made.values() if v)]
    return mats + lines, names


def templates():
    os.makedirs(os.path.join(OUT, 'templates'), exist_ok=True)
    for t in ('material_model', 'material_trans', 'material_clip', 'material_emissive_lit', 'material_fx_em',
              'material_fx_pcloud', 'xmodel_rigid', 'xmodelmesh_rigid'):
        shutil.copy2(os.path.join(CORE, 'templates', t + '.json'), os.path.join(OUT, 'templates', t + '.json'))
    os.makedirs(os.path.join(OUT, 'skeletons'), exist_ok=True)
    shutil.copy2(os.path.join(STOCK, 'xmodels', BOTTLE_VIEW_SKELETON + '.json'), os.path.join(OUT, 'skeletons', 'bottle_view.json'))


def zone_block(lines):
    text = open(ZONE, encoding='utf-8').read()
    block = '\n'.join([BEGIN] + lines + [END])
    if BEGIN in text:
        head, rest = text.split(BEGIN, 1)
        text = head + block + rest.split(END, 1)[1]
    else:
        text = text.rstrip('\n') + '\n\n' + block + '\n'
    with open(ZONE, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


def main():
    for sub in ('materials', 'xmodels', 'models', 'weapons', 'fx'):
        shutil.rmtree(os.path.join(OUT, sub), ignore_errors=True)
    shutil.rmtree(IMAGES, ignore_errors=True)
    templates()
    conv = Converter()
    for perk, bo3 in MACHINES.items():
        conv.model(bo3, 'enh_bo3_vending_%s' % perk, collision='hull')
        conv.model(bo3, 'enh_bo3_vending_%s_on' % perk, on=True, collision='hull')
    for perk, src in HB21_MACHINES.items():
        hb21_model(conv, src, 'enh_bo3_vending_%s' % perk)
        hb21_model(conv, src, 'enh_bo3_vending_%s_on' % perk, on=True)
    weapons = []
    for perk, b in BOTTLES.items():
        view, world = 'enh_bo3_bottle_%s_view' % perk, 'enh_bo3_bottle_%s_world' % perk
        conv.skin = HB21_SKINS.get(perk)
        conv.model('wpn_t7_zmb_perk_bottle_%s_view' % b, view, rigid=False, skeleton='../skeletons/bottle_view.json',
                   rename={'tag_weapon': 'tag_accessory'})
        conv.model('wpn_t7_zmb_perk_bottle_%s_world' % b, world)
        conv.skin = None
        weapons.append(weapon(BOTTLE_WEAPON, 'enh_perk_bottle_%s' % perk, view, world))
        conv.rows.append('weapon,enh_perk_bottle_%s' % perk)
    totems = []
    for perk in BOTTLES:
        mat = totem_icon(perk)
        totems.append('material,bo3_perks/materials/%s.json' % mat)
        view, world = 'enh_totem_%s_view' % perk, 'enh_totem_%s_world' % perk
        totems.append(totem_model(TOTEM_VIEW, view, mat))
        totems.append(totem_model(TOTEM_WORLD, world, mat))
        conv.rows += ['model,' + view, 'model,' + world]
        weapons.append(weapon(TOTEM_WEAPON, 'enh_perk_totem_%s' % perk, view, world))
        conv.rows.append('weapon,enh_perk_totem_%s' % perk)
    fx_lines, fx_names = lights(conv)
    conv.rows += ['fx,' + n for n in fx_names.values()]
    with open(os.path.join(OUT, 'bgcache.csv'), 'w', newline='\n') as f:
        f.write('\n'.join(conv.rows) + '\n')
    lines = [l for l in conv.lines if l.startswith('xmodel,')]
    lines += totems + fx_lines + weapons + ['bgcache,bo3_perks/bgcache.csv']
    zone_block(lines)
    print('bo3 perks: %d zone lines, %d bgcache rows' % (len(lines), len(conv.rows)))


if __name__ == '__main__':
    main()
