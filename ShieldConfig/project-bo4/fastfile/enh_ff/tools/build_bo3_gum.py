"""
BO3's GobbleGum machine (zmcore_bgb_machine, The Giant's effects) for enh_ff: the random elixir machine's look, as BO3 has
it. BO3's is a zbarrier of six pieces on one origin; the ones a machine that never moves uses:

- enh_bo3_gum_machine: the body (no_lion) with the settled gumballs (the pile's bind pose is the last frame of its fill
  anim), rigid
- enh_bo3_gum_lion: the lion's head, skinned; enh_bo3_gum_ball_<limit type>_<look>: the gumball in its mouth, on the same
  bones (tag_gumball), so both play enh_bo3_gum_leave (offered, then back) and enh_bo3_gum_take
- enh_bo3_gum_flying_<limit type>_<n>: the ten gumballs flying in the glass (the first one's colour the given elixir's,
  the others mixed: BO3 takes them off the player's pack), enh_bo3_gum_flying_01 / _02
- its effects as enh/bo3_gum_*: BO3 turns the bulbs on and off by script on seven tags; here one effect has the seven
  bulbs and blinks by itself (BO3's times)
- the bulbs lit: BO3's are opaque and its glow is inside them (only their surroundings lit up): enh_bo3_gum_bulbs_<type>
  (the seven) and enh_bo3_gum_bulbs_idle_<n> (the bottom, middle and top pair and the one on top), shown by the script
  with the blinking; the glow is brought out in front of them

BO3's materials by what its shaders do with them (disassembled): the colour map's alpha is the colour tint's mask, a
"lit" without a gloss map has its gloss range's top, the nickel and the rubber are baked from their layers.

python build_bo3_gum.py
"""
import json
import math
import os
import re
import shutil
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
CORE = r'C:\Users\yesma\Documents\GitHub\BO4 Custom Maps\Core'
sys.path.insert(0, os.path.join(CORE, 'tools'))
import bo3zone as B  # noqa: E402
import bo3xpak  # noqa: E402
import bo3_level  # noqa: E402
import bo3_fx  # noqa: E402
import bo3_xanim as X  # noqa: E402
import xbin  # noqa: E402
import efx  # noqa: E402
import build_dg2 as D  # noqa: E402

BLOCKS = r'C:\Users\yesma\Desktop\bo3 giant\dump\bo3\blocks'
WORK = r'C:\Users\yesma\Desktop\bo3 giant\enh_gum_work'
SUB = 'bo3_gum'
OUT = os.path.join(ENH, SUB)
IMAGES = os.path.join(ENH, 'images', SUB)
ZONE = os.path.join(ENH, 'enh_ff.zone')
BEGIN = '// bo3 gum machine: begin'
END = '// bo3 gum machine: end'
# (the generic anim tree only takes the anims a loaded scriptbundle names)
ANIM_BUNDLE = 'enh_bo3_gum_anims'
PREFIX = 'enh_bo3_gum_'

BO3_MODEL = 'p7_zm_zod_bubblegum_machine_'
BO3_ANIM = 'p7_fxanim_zm_zod_bgb_machine_'
# BO3's limit types (the colours) and looks (rarities: regular, mega, rare mega, ultra rare mega, whimsical)
TYPES = ('activated', 'event', 'rounds', 'time')
LOOKS = ('base', 'speckled', 'shiny', 'swirl', 'pinwheel')
LION_BONES = ('tag_origin', 'tag_animate', 'glass_base_jnt', 'lion_head_jnt', 'tag_gumballs', 'lion_mouth_jnt', 'lion_tongue_jnt',
              'tag_fx_light_lion_lft_eye_jnt', 'tag_fx_light_lion_rt_eye_jnt', 'lion_tongue_tip_jnt')
BALL_TAG = 'tag_gumball'
FLYING_BALLS = 10
FLYING_MIXES = 3
BULB_TAGS = ('tag_fx_light_top_jnt', 'tag_fx_light_side_lft_top_jnt', 'tag_fx_light_side_lft_mid_jnt', 'tag_fx_light_side_lft_btm_jnt',
             'tag_fx_light_side_rt_top_jnt', 'tag_fx_light_side_rt_mid_jnt', 'tag_fx_light_side_rt_btm_jnt')
GLASS_TAG = 'tag_fx_glass_cntr_jnt'

# ours -> BO3's effect (the Giant's where it has its own)
EFFECTS = {'light': 'zombie/fx_bgb_machine_light_interior_factory_zmb',
           'elec': 'zombie/fx_bgb_machine_flying_elec_zmb', 'halo': 'zombie/fx_bgb_machine_gumball_halo_zmb',
           'eye_activated': 'zombie/fx_bgb_machine_eye_activated_zmb', 'eye_event': 'zombie/fx_bgb_machine_eye_event_zmb',
           'eye_rounds': 'zombie/fx_bgb_machine_eye_rounds_zmb', 'eye_time': 'zombie/fx_bgb_machine_eye_time_zmb'}
# the seven bulbs: ours -> (BO3's, how long on and off: bgb_machine_bulb_flash's flash_time)
BULBS = {'bulbs_spin': ('zombie/fx_bgb_machine_bulb_available_factory_zmb', 200),
         'bulbs_activated': ('zombie/fx_bgb_machine_bulb_activated_factory_zmb', 400),
         'bulbs_event': ('zombie/fx_bgb_machine_bulb_event_factory_zmb', 400),
         'bulbs_rounds': ('zombie/fx_bgb_machine_bulb_rounds_factory_zmb', 400),
         'bulbs_time': ('zombie/fx_bgb_machine_bulb_time_factory_zmb', 400)}
# idle: BO3's is a runner of this every IDLE_EVERY ms; here its elements loop by themselves. The bulbs are opaque and
# hide BO3's half unit sprite at their middle: IDLE_SIZE times it
IDLE, IDLE_EVERY, IDLE_SIZE = 'zombie/fx_bgb_machine_available_cycle_factory_zmb', 4500, 2.0
# the lit bulbs: how far over the bulbs, how bright; the glow before them (out of the machine, its soft edge), the eyes'
BULB_OUT, BULB_BRIGHT = 0.04, 6.0
GLOW_OUT, GLOW_FEATHER, EYE_OUT = 1.1, 1.0, 0.6
# (lights as strong as the others drew discs on the glossy paint and the wall)
BULB_LIGHT, EYE_LIGHT = 0.3, 0.3
# the colours (BO3's bulb effects'), the idle groups (the bulbs' heights)
BULB_COLORS = {'activated': (150, 0, 255), 'event': (255, 150, 20), 'rounds': (0, 84, 255), 'time': (0, 255, 0), 'idle': (255, 225, 60)}
IDLE_GROUPS = ((10.0, 20.0), (20.0, 28.0), (28.0, 40.0), (60.0, 80.0))
# (the light inside: BO3's is a spot under the globe's top, an omni there burnt a disc into it: lower)
LIGHT_DOWN = 8.0
# (BO3's effect lights are 36 to 8192; BO4's stock one is 2 at radius 50 and BO3's values lit whole walls)
LIGHT_MAX, LIGHT_REF = 0.6, 256.0
# the bulbs' effect's bounding box (half sizes, centre)
BULBS_BOX = (20.0, 20.0, 45.0, 0.0, 0.0, 42.0)
# retail fx element offsets (bo3_fx.FIELDS): spawn interval, delay, life, the spawn origin's (base, amplitude) pairs
SPAWN, DELAY, LIFE, ORIGIN = 0x108, 0x120, 0x128, 0x148
# (a visual sample's halves)
SAMPLE = 0x34
FEATHER, LIGHT_AT = 0x220, 0x20

COLOR, NORMAL, GLOSS, SPEC = 0xA0AB1041, 0x59D30D0F, 0x6D0A6C98, 0xEC443804
MIX, DETAIL_COLOR, DETAIL_GLOSS, MACRO = 0x04429A80, 0x80951342, 0x56B697BB, 0x02BE9AF4
FLAT = {'glossMap': '#hash_903dd7f6bd2ee1ed', 'normalMap': '#hash_8c3c2dcaa1919434', 'aoMap': '#hash_bfd1eb9d1e41b805'}
GLOSS_TOP = 17.0
DECAL_GLOSS = [0, 8]


def write_json(path, d):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + '.tmp', 'w', newline='\n') as f:
        json.dump(d, f, indent=4)
        f.write('\n')
    os.replace(path + '.tmp', path)


def lin(a):
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)


def srgb(a):
    a = np.clip(a, 0, 1)
    return np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055)


class Source:
    """BO3's zones, pictures and materials"""

    def __init__(self):
        os.makedirs(os.path.join(WORK, 'images'), exist_ok=True)
        self.z = B.Zone(os.path.join(BLOCKS, 'zm_levelcommon.blocks'))
        self.extra = [B.Zone(os.path.join(BLOCKS, n + '.blocks')) for n in ('zm_common', 'core_common')]
        self.paks = bo3xpak.Paks(os.path.join(B.BO3, 'zone'))
        # (without a map: only its pictures)
        lv = bo3_level.Level.__new__(bo3_level.Level)
        lv.z, lv.paks, lv.extra, lv.extra_index = self.z, self.paks, self.extra, {}
        lv.images, lv.materials, lv.out = {}, {}, WORK
        self.level = lv
        self.index = {}
        for zz in [self.z] + self.extra:
            for h in zz.assets(B.MATERIAL):
                n = zz.cstr(zz.u64(h)) or ''
                if n and not n.startswith(','):
                    self.index.setdefault(n, (zz, h))
        self.made = {}

    def png(self, zone, img):
        """a BO3 picture as its png's path, None for an engine constant ($white...)"""
        name = (zone.cstr(zone.u64(img + 0xF8)) or '').lstrip(',')
        if not name or name.startswith('$'):
            return None
        got = self.level.resolve(B.IMAGE, None, zone, img)
        png = self.level.image(got) if got[0] is not None else None
        return os.path.join(WORK, 'images', png) if png else None

    def pixels(self, zone, img):
        """(linear RGB, alpha) of a picture, None for a constant"""
        from PIL import Image
        path = self.png(zone, img)
        if not path:
            return None
        a = np.asarray(Image.open(path).convert('RGBA')).astype(np.float64) / 255.0
        return lin(a[..., :3]), a[..., 3]

    def material(self, raw):
        """(images by semantic, technique, constants) of a BO3 material"""
        zone, m = self.index[raw]
        imgs = {}
        for j in range(zone.u8(m + 0x270)):
            e = zone.u64(m + 0x280) + 0x20 * j
            imgs[zone.u32(e + 8)] = zone.u64(e)
        tech = zone.name(zone.u64(m + 0x278)).lower().split('/')[-1].split('#')[0]
        named = bo3_level.shader_constants(zone, m)
        if not named:
            # (its technique set is in no dumped zone: the common layout, colorTint 160 then glossRange, lit_advanced's
            # specColorTint between them)
            for t in range(12):
                p = zone.u64(m + 0x30 + 0x30 * t + 0x20)
                if p and zone.valid(p, 0x40) and zone.u32(p + 0x30) >= 176 and zone.valid(zone.u64(p + 0x28), zone.u32(p + 0x30)):
                    size = zone.u32(p + 0x30)
                    f = struct.unpack('<%df' % (size // 4), zone.read(zone.u64(p + 0x28), size))
                    named = {'colorTint': list(f[40:43])}
                    if tech == 'lit_advanced' and size >= 200:
                        named.update(specColorTint=list(f[44:47]), glossRange=list(f[48:50]))
                    elif size >= 184:
                        named['glossRange'] = list(f[44:46])
                    break
        return zone, imgs, tech, named


def save(rgb_or_rgba, name):
    from PIL import Image
    os.makedirs(IMAGES, exist_ok=True)
    a = np.clip(np.round(rgb_or_rgba * 255.0), 0, 255).astype(np.uint8)
    Image.fromarray(a).save(os.path.join(IMAGES, PREFIX + name + '.png'))
    return '%s/%s%s.png' % (SUB, PREFIX, name)


def copy_png(path, name, mode):
    from PIL import Image
    os.makedirs(IMAGES, exist_ok=True)
    Image.open(path).convert(mode).save(os.path.join(IMAGES, PREFIX + name + '.png'))
    return '%s/%s%s.png' % (SUB, PREFIX, name)


def tinted(c, tint):
    """a colour map's linear RGB with its tint where its alpha says (BO3's colour)"""
    rgb, a = c
    return rgb * (1 + (np.array(tint) - 1) * a[..., None])


def tiled(a, size, times):
    """a picture sampled `times` times across a size x size one (its own texels averaged)"""
    n = a.shape[0]
    cell = max(1, int(round(size / times)))
    f = max(1, n // cell)
    small = a[:n // f * f, :n // f * f].reshape(n // f, f, n // f, f, *a.shape[2:]).mean(axis=(1, 3))
    i = ((np.arange(size) / size * times) % 1.0 * small.shape[0]).astype(int)
    return small[np.ix_(i, i)]


def fit(a, size):
    """a square picture at size x size (nearest up, averaged down)"""
    n = a.shape[0]
    if n > size:
        f = n // size
        return a.reshape(size, f, size, f, *a.shape[2:]).mean(axis=(1, 3))
    i = (np.arange(size) * n // size)
    return a[np.ix_(i, i)] if n < size else a


def build_material(src, raw):
    """our material of a BO3 one: its name"""
    raw = raw.lstrip(',')
    if raw in src.made:
        return src.made[raw]
    zone, imgs, tech, c = src.material(raw)
    short = bo3_level.clean(raw).replace('mtl_p7_zm_zod_bubblegum_machine_', '').replace('mtl_p7_zm_bgb_', 'ball_').replace('mtl_', '')
    name = PREFIX + short
    tint = (c.get('colorTint') or [1.0, 1.0, 1.0])[:3]
    gloss = c.get('glossRange') or [0.0, 12.0]
    color = src.pixels(zone, imgs[COLOR]) if COLOR in imgs else None
    textures, values, template = dict(FLAT), {}, 'material_model'

    def picture(sem, suffix, mode, option):
        p = src.png(zone, imgs[sem]) if sem in imgs else None
        return copy_png(p, short + suffix, mode) + option if p else None
    if tech in ('glass', 'lit_detail_decal'):
        # (BO4's own of both; material_trans is a decal shader: the globe was a film on the wall behind it)
        template = 'material_glass' if tech == 'glass' else 'material_decal'
        rgb, a = color
        textures = {'colorMap': save(np.dstack([srgb(tinted((rgb, np.ones_like(a)), tint)), a]), short + '_c')}
        if tech == 'glass':
            textures['glossMap'] = FLAT['glossMap']
        values['glossRange'] = gloss if tech == 'glass' else DECAL_GLOSS
    elif tech == 'lit_micro_tile_blend_advanced':
        size = 1024
        mix = fit(src.pixels(zone, imgs[MIX])[0][..., :1], size)
        mix = srgb(mix)
        one = tinted(color, tint)
        two = tinted(src.pixels(zone, imgs[DETAIL_COLOR]), c['colorTint1'][:3])
        t1, t2 = c['detailScale1'][0], c['detailScale2'][0]
        rgb = tiled(one, size, t1) * (1 - mix) + tiled(two, size, t2) * mix
        spec = np.array(c['specColorTint'][:3]) * (1 - mix) + np.array(c['specColorTint1'][:3]) * mix
        g1 = srgb(src.pixels(zone, imgs[GLOSS])[0][..., :1])
        g2 = srgb(src.pixels(zone, imgs[DETAIL_GLOSS])[0][..., :1])
        r2 = c.get('glossRange2') or gloss
        g = (gloss[0] + (gloss[1] - gloss[0]) * tiled(g1, size, t1)) * (1 - mix) + (r2[0] + (r2[1] - r2[0]) * tiled(g2, size, t1)) * mix
        textures.update(colorMap=save(srgb(rgb), short + '_c'), specColorMap=save(srgb(spec), short + '_s'),
                        glossMap=save(g[..., 0] / GLOSS_TOP, short + '_g') + ',bc4')
        values['glossRange'] = [0, GLOSS_TOP]
    elif tech == 'lit_micro_tiled_macro_color_plus':
        size = 1024
        macro, ma = src.pixels(zone, imgs[MACRO])
        ma = fit(ma[..., None], size)
        micro = tiled(tinted(color, tint), size, c['detailScale'][0])
        rgb = micro * (1 - ma) + fit(macro, size) * np.array(c['colorTint1'][:3]) * ma
        textures['colorMap'] = save(srgb(rgb), short + '_c')
        base = gloss[0] + (gloss[1] - gloss[0]) * c.get('baseGloss', [0.5])[0]
        values['glossRange'] = [base, base]
    else:
        if color is None:
            # (a constant white: the tint)
            textures['colorMap'] = save(np.tile(srgb(np.array(tint)), (8, 8, 1)), short + '_c')
        else:
            textures['colorMap'] = save(srgb(tinted(color, tint)), short + '_c')
        if tech == 'lit_advanced':
            white = (zone.cstr(zone.u64(imgs[GLOSS] + 0xF8)) or '').endswith('white_gloss') if GLOSS in imgs else True
            top = gloss[1] if white else gloss[0]
            values['glossRange'] = [top, top]
            s = src.pixels(zone, imgs[SPEC]) if SPEC in imgs else None
            if s:
                textures['specColorMap'] = save(srgb(s[0] * np.array(c['specColorTint'][:3])), short + '_s')
        elif tech == 'lit_plus':
            g = picture(GLOSS, '_g', 'L', ',bc4')
            if g:
                textures['glossMap'] = g
            values['glossRange'] = gloss
        else:
            values['glossRange'] = [gloss[1], gloss[1]]
    if template in ('material_model', 'material_glass', 'material_decal'):
        n = picture(NORMAL, '_n', 'RGB', ',linear')
        if n:
            textures['normalMap'] = n
    write_json(os.path.join(OUT, 'materials', name + '.json'), {
        'name': name, 'template': '../templates/%s.json' % template,
        'textures': {k: v if v.startswith('#') else v + ',stream' for k, v in textures.items()},
        'values': {k: [round(float(x), 4) for x in v] for k, v in values.items()}})
    src.made[raw] = name
    return name


class Model:
    """a BO3 model's meshes by bone, taken apart and put together"""

    def __init__(self, src, bo3):
        self.model, addrs = D.decode_model(src.z, src.paks, BO3_MODEL + bo3)
        self.raw = [(src.z.cstr(src.z.u64(a)) or '').lstrip(',') for a in addrs]
        self.names = [b['name'] for b in self.model['bones']]
        self.skel = X.skeleton(src.z, X.find(src.z, X.XMODEL, BO3_MODEL + bo3))

    def bones_of(self, face):
        return {self.names[b] for c in face['corners'] for b, w in self.model['verts'][c['v']]['weights'] if w > 0}


def put(faces, bones, weights=None):
    """an xbin model of (Model, face) pairs on bones; weights: a vertex's weights -> ours (rigid on the first without)"""
    verts, index, out, mats, mat_index = [], {}, [], [], {}
    for m, f in faces:
        raw = m.raw[f['material']]
        if raw not in mat_index:
            mat_index[raw] = len(mats)
            mats.append(raw)
        corners = []
        for c in f['corners']:
            key = (id(m), c['v'])
            if key not in index:
                v = m.model['verts'][c['v']]
                index[key] = len(verts)
                verts.append({'pos': v['pos'], 'weights': weights(m, v['weights']) if weights else [(0, 1.0)]})
            corners.append(dict(c, v=index[key]))
        out.append({'material': mat_index[raw], 'corners': corners})
    return {'bones': bones, 'verts': verts, 'faces': out, 'materials': [{'name': bo3_level.clean(r), 'image': ''} for r in mats]}, mats


def bone(name, parent=-1, like=None):
    b = {'offset': (0.0, 0.0, 0.0), 'x': (1.0, 0.0, 0.0), 'y': (0.0, 1.0, 0.0), 'z': (0.0, 0.0, 1.0)}
    if like:
        b = {k: like[k] for k in ('offset', 'x', 'y', 'z')}
    return dict(b, name=name, parent=parent)


class Build:
    def __init__(self):
        self.src = Source()
        self.lines, self.rows = [], []

    def xmodel(self, name, model, raws, collision='none', anims=()):
        os.makedirs(os.path.join(OUT, 'models'), exist_ok=True)
        xbin.write_gltf(model, os.path.join(OUT, 'models', name + '.gltf'), anims)
        mats = {bo3_level.clean(r): '%s/materials/%s.json' % (SUB, build_material(self.src, r)) for r in raws}
        write_json(os.path.join(OUT, 'xmodels', name + '.json'), {
            'name': name, 'templateModel': '../templates/xmodel_rigid.json', 'templateMesh': '../templates/xmodelmesh_rigid.json',
            'gltf': '../models/%s.gltf' % name, 'materials': mats, 'collision': collision})
        self.lines.append('xmodel,%s/xmodels/%s.json' % (SUB, name))
        self.rows.append('model,' + name)
        lo, hi = xbin.bounds(model)
        print('bo3 gum: %s %d bones, %d tris, %d materials, %s to %s' % (name, len(model['bones']), len(model['faces']), len(mats),
                                                                       [round(v, 1) for v in lo], [round(v, 1) for v in hi]))

    def anim(self, bo3, name, gltf):
        write_json(os.path.join(OUT, 'anims', name + '.json'), {
            'name': name, 'gltf': '../models/%s.gltf' % gltf, 'animation': name, 'framerate': 30, 'scale': 1.0, 'loop': False})
        self.lines.append('xanim,%s/anims/%s.json' % (SUB, name))
        self.rows.append('xanim,' + name)

    def machine(self):
        body, pile = Model(self.src, 'no_lion'), Model(self.src, 'gumballs')
        faces = [(body, f) for f in body.model['faces']] + [(pile, f) for f in pile.model['faces']]
        model, raws = put(faces, [bone('tag_origin')])
        self.xmodel(PREFIX + 'machine', model, raws, collision='hull')
        self.tags = {n: b['offset'] for n, b in zip(body.names, body.model['bones'])}

    def bulbs(self):
        """the lit bulbs: the bulb faces a little bigger, black with their glass glowing"""
        from PIL import Image
        m = Model(self.src, 'no_lion')
        raw = next(r for r in m.raw if r.endswith('_light_bulb'))
        mi = m.raw.index(raw)
        zone, imgs, _, _ = self.src.material(raw)
        pic = np.asarray(Image.open(self.src.png(zone, imgs[COLOR])).convert('RGB')).astype(np.float64)
        # (the glass is the orange part of the picture, the sockets dark)
        mask = np.clip((pic[..., 0] - pic[..., 2] - 60) / 80.0, 0, 1)[..., None]
        os.makedirs(IMAGES, exist_ok=True)
        for kind, rgb in BULB_COLORS.items():
            save(mask * np.array(rgb) / 255.0, 'bulb_lit_%s_e' % kind)
            # (whiter in the middle of what it lights)
            save(mask * (np.array(rgb) / 255.0 * 0.5 + 0.1), 'bulb_lit_%s_c' % kind)
            write_json(os.path.join(OUT, 'materials', PREFIX + 'bulb_lit_%s.json' % kind), {
                'name': PREFIX + 'bulb_lit_' + kind, 'template': '../templates/material_emissive_lit.json',
                'textures': dict(FLAT, colorMap='%s/%sbulb_lit_%s_c.png,stream' % (SUB, PREFIX, kind),
                                 emissiveMap='%s/%sbulb_lit_%s_e.png,stream' % (SUB, PREFIX, kind)),
                'values': {'glossRange': [0, 10], 'emissiveTint1': [BULB_BRIGHT] * 3}})
        faces = [f for f in m.model['faces'] if f['material'] == mi]
        normals = {}
        for f in faces:
            for c in f['corners']:
                normals[c['v']] = normals.get(c['v'], np.zeros(3)) + np.array(c['n'])

        def make(name, kind, pick):
            keep = [(m, f) for f in faces if pick(f)]
            model, raws = put(keep, [bone('tag_origin')])
            # (put keeps the vertices' order of first use: the same walk for their normals)
            seen, order = set(), []
            for _, f in keep:
                for c in f['corners']:
                    if c['v'] not in seen:
                        seen.add(c['v'])
                        order.append(c['v'])
            for v, old in zip(model['verts'], order):
                n = normals[old] / max(1e-6, np.linalg.norm(normals[old]))
                v['pos'] = tuple(float(x) for x in np.array(v['pos']) + n * BULB_OUT)
            os.makedirs(os.path.join(OUT, 'models'), exist_ok=True)
            xbin.write_gltf(model, os.path.join(OUT, 'models', name + '.gltf'))
            write_json(os.path.join(OUT, 'xmodels', name + '.json'), {
                'name': name, 'templateModel': '../templates/xmodel_rigid.json', 'templateMesh': '../templates/xmodelmesh_rigid.json',
                'gltf': '../models/%s.gltf' % name, 'collision': 'none',
                'materials': {bo3_level.clean(raws[0]): '%s/materials/%sbulb_lit_%s.json' % (SUB, PREFIX, kind)}})
            self.lines.append('xmodel,%s/xmodels/%s.json' % (SUB, name))
            self.rows.append('model,' + name)
            print('bo3 gum: %s %d tris' % (name, len(model['faces'])))

        def height(f):
            return sum(m.model['verts'][c['v']]['pos'][2] for c in f['corners']) / len(f['corners'])
        for t in TYPES:
            make('%sbulbs_%s' % (PREFIX, t), t, lambda f: True)
        for k, (lo, hi) in enumerate(IDLE_GROUPS):
            make('%sbulbs_idle_%d' % (PREFIX, k), 'idle', lambda f: lo <= height(f) < hi)

    def lion(self):
        m = Model(self.src, 'lion_head_gumball')
        names = list(LION_BONES)
        by = {b['name']: b for b in m.model['bones']}
        parents = {b['name']: (m.names[b['parent']] if b['parent'] >= 0 else None) for b in m.model['bones']}
        balls = [n for n in m.names if n.startswith('tag_gumball_')]
        bones = [bone(n, names.index(parents[n]) if parents[n] else -1, by[n]) for n in names]
        first = by['tag_gumball_activated_base']
        for n in balls:
            if max(abs(a - b) for a, b in zip(by[n]['offset'], first['offset'])) > 0.01:
                raise SystemExit('bo3 gum: %s is elsewhere' % n)
        bones.append(bone(BALL_TAG, names.index('tag_gumballs'), first))

        def weights(_, ws):
            return [(names.index(m.names[b]), w) for b, w in ws if w > 0]

        # the anims: the lion's bones and one gumball's (all of them move alike)
        anims = []
        for bo3, ours in (('lion_head_gumball_leave', 'leave'), ('lion_head_gumball_take', 'take')):
            a = X.read_anim(self.src.z, BO3_ANIM + bo3 + '_anim', m.skel)
            at = {p: i for i, p in enumerate(a['parts'])}
            one = at['tag_gumball_activated_base']
            worst = 0.0
            for f in a['frames']:
                for n in balls:
                    if n in at:
                        worst = max(worst, max(abs(x - y) for x, y in zip(f[at[n]]['offset'], f[one]['offset'])))
            keep = [n for n in names if n in at]
            parts = keep + [BALL_TAG]
            frames = [[f[at[n]] for n in keep] + [f[one]] for f in a['frames']]
            end = frames[-1]
            away = max(math.dist(end[i]['offset'], by[n]['offset']) for i, n in enumerate(keep))
            turn = min(sum(x * y for x, y in zip(end[i][k], by[n][k])) for i, n in enumerate(keep) for k in 'xyz')
            print('bo3 gum: %s: %d frames, gumballs at most %.3f apart, ends %.3f / %.4f from rest, the gumball %s to %s' % (
                ours, len(frames), worst, away, turn, [round(v, 1) for v in frames[0][-1]['offset']], [round(v, 1) for v in end[-1]['offset']]))
            anims.append((PREFIX + ours, {'parts': parts, 'framerate': a['framerate'], 'frames': frames}))
        head = [(m, f) for f in m.model['faces'] if not any(n in balls for n in m.bones_of(f))]
        model, raws = put(head, bones, weights)
        self.xmodel(PREFIX + 'lion', model, raws, anims=anims)
        for name, _ in anims:
            self.anim(None, name, PREFIX + 'lion')
        for t in TYPES:
            for look in LOOKS:
                tag = 'tag_gumball_%s_%s' % (t, look)
                faces = [(m, f) for f in m.model['faces'] if m.bones_of(f) == {tag}]
                if not faces:
                    raise SystemExit('bo3 gum: no gumball ' + tag)
                model, raws = put(faces, [dict(b) for b in bones], lambda _, ws: [(len(bones) - 1, 1.0)])
                self.xmodel('%sball_%s_%s' % (PREFIX, t, look), model, raws)

    def flying(self):
        m = Model(self.src, 'gumballs_flying')
        by = {b['name']: b for b in m.model['bones']}
        parents = {b['name']: (m.names[b['parent']] if b['parent'] >= 0 else None) for b in m.model['bones']}
        keep = [n for n in m.names if not n.startswith('tag_gumball_')]
        ours = {'tag_gumball_activated_%d' % i: 'tag_gumball_%d' % i for i in range(FLYING_BALLS)}
        names = keep + [ours[n] for n in sorted(ours)]
        bones = []
        for n in keep + sorted(ours):
            p = parents[n]
            bones.append(bone(ours.get(n, n), names.index(p) if p else -1, by[n]))
        anims = []
        for k in ('01', '02'):
            a = X.read_anim(self.src.z, BO3_ANIM + 'gumballs_flying_%s_anim' % k, m.skel)
            at = {p: i for i, p in enumerate(a['parts'])}
            worst = 0.0
            for f in a['frames']:
                for i in range(FLYING_BALLS):
                    one = f[at['tag_gumball_activated_%d' % i]]['offset']
                    for t in TYPES[1:]:
                        worst = max(worst, max(abs(x - y) for x, y in zip(f[at['tag_gumball_%s_%d' % (t, i)]]['offset'], one)))
            order = [n for n in keep + sorted(ours) if n in at]
            frames = [[f[at[n]] for n in order] for f in a['frames']]
            anims.append((PREFIX + 'flying_' + k, {'parts': [ours.get(n, n) for n in order], 'framerate': a['framerate'], 'frames': frames}))
            print('bo3 gum: flying %s: %d frames, the types at most %.3f apart' % (k, len(frames), worst))
        src_faces = {}
        for f in m.model['faces']:
            n = m.bones_of(f)
            if len(n) != 1:
                raise SystemExit('bo3 gum: a flying face of %s' % n)
            src_faces.setdefault(n.pop(), []).append(f)
        import random
        rng = random.Random(1945)
        done = False
        for t in TYPES:
            for mix in range(FLYING_MIXES):
                pick = [t] + [rng.choice(TYPES) for _ in range(FLYING_BALLS - 1)]
                faces = [(m, f) for i, p in enumerate(pick) for f in src_faces['tag_gumball_%s_%d' % (p, i)]]
                model, raws = put(faces, [dict(b) for b in bones],
                                  lambda mm, ws: [(names.index('tag_gumball_' + mm.names[ws[0][0]].rsplit('_', 1)[1]), 1.0)])
                name = '%sflying_%s_%d' % (PREFIX, t, mix)
                self.xmodel(name, model, raws, anims=() if done else anims)
                if not done:
                    for an, _ in anims:
                        self.anim(None, an, name)
                    done = True
        self.anims = [PREFIX + n for n in ('leave', 'take', 'flying_01', 'flying_02')]

    def effects(self):
        src = self.src

        class Lights:
            omni = efx.LIGHT

            def intensity(self, i):
                return min(LIGHT_MAX, LIGHT_MAX * math.sqrt(max(i, 0.0) / LIGHT_REF))

            def spot(self, cone):
                return self.omni, {}
        conv = bo3_fx.Converter(src.z, lights=Lights(), exact=True)
        made = {}

        def own(raw, cloud=False):
            base = raw.lstrip(',').split('/')[-1]
            if base in made:
                return made[base]
            made[base] = None
            # (BO3's brighter or dimmer ones are the same pictures: the brightness is the element's)
            plain = re.sub(r'_i\d+$', '', base)
            for prefix in ('ei/', 'el/', 'ec/'):
                if plain != base and bo3_fx.fnv(prefix + plain) in conv.have:
                    made[base] = prefix + plain
                    return made[base]
            found = src.index.get(raw.lstrip(','))
            if not found:
                return None
            zz, m = found
            p = None
            for j in range(zz.u8(m + 0x270)):
                e = zz.u64(m + 0x280) + 0x20 * j
                if zz.u32(e + 8) == COLOR:
                    p = src.png(zz, zz.u64(e))
            if not p:
                return None
            png = copy_png(p, 'fx_' + base, 'RGBA')
            name = PREFIX + 'fx_' + base
            kind = 'pcloud' if cloud else 'em'
            write_json(os.path.join(OUT, 'materials', name + '.json'), {
                'name': name, 'template': '../templates/material_fx_%s.json' % kind,
                'textures': {'colorMap': png} if cloud else {'colorMap': png, 'emissiveMap': png}})
            made[base] = name
            return name
        def brought(e, offset, light):
            """an element moved, a sprite's soft edge shortened, a light's strength scaled"""
            h = bytearray(bytes.fromhex(e['header']))
            for k in range(3):
                o = struct.unpack_from('<f', h, ORIGIN + 8 * k)[0]
                struct.pack_into('<f', h, ORIGIN + 8 * k, o + (0.0 if h[0x264] == 8 else offset[k]))
            e = dict(e, arrays=list(e['arrays']))
            if h[0x264] == 8:
                a = bytearray(bytes.fromhex(e['arrays'][2]))
                for half in range(0, len(a) - SAMPLE + 1, SAMPLE):
                    struct.pack_into('<f', a, half + LIGHT_AT, struct.unpack_from('<f', a, half + LIGHT_AT)[0] * light)
                e['arrays'][2] = a.hex()
            else:
                struct.pack_into('<f', h, FEATHER, min(GLOW_FEATHER, struct.unpack_from('<f', h, FEATHER)[0]))
            return dict(e, header=h.hex())

        def out_of(p):
            """the way out of the machine at a bulb (its front is -y)"""
            v = np.array([np.sign(p[0]) if abs(p[0]) > 1 else 0.0, -1.0, 0.0])
            return v / np.linalg.norm(v) * GLOW_OUT
        out = {}
        for ours, bo3 in EFFECTS.items():
            d = conv.convert(bo3, 'enh/bo3_gum_' + ours, own)
            if not d:
                raise SystemExit('bo3 gum: effect %s: %s' % (bo3, conv.warnings))
            out[ours] = d
        for ours in EFFECTS:
            if ours.startswith('eye_'):
                out[ours]['elems'] = [brought(e, (0.0, -EYE_OUT, 0.0), EYE_LIGHT) for e in out[ours]['elems']]
        for e in out['light']['elems']:
            h = bytearray(bytes.fromhex(e['header']))
            z = struct.unpack_from('<f', h, ORIGIN + 16)[0]
            struct.pack_into('<f', h, ORIGIN + 16, z - LIGHT_DOWN)
            e['header'] = h.hex()
        d = conv.convert(IDLE, 'enh/bo3_gum_available', own)
        for e in d['elems']:
            h = bytearray(bytes.fromhex(e['header']))
            struct.pack_into('<4i', h, SPAWN, IDLE_EVERY, 0x7FFFFFFF, 1, 0)
            e['header'] = h.hex()
            a = bytearray(bytes.fromhex(e['arrays'][2]))
            for half in range(0, len(a), SAMPLE):
                for o in (half + 0x0C, half + 0x10):
                    struct.pack_into('<f', a, o, struct.unpack_from('<f', a, o)[0] * IDLE_SIZE)
            e['arrays'][2] = a.hex()
        idle = []
        for e in d['elems']:
            at = struct.unpack_from('<f', bytes.fromhex(e['header']), ORIGIN)
            idle.append(brought(e, out_of(at), 1.0))
        d['elems'] = idle
        head = bytearray(bytes.fromhex(d['header']))
        efx.put(head, 0x24, '<3h', len(d['elems']), 0, 0)
        efx.put(head, 0x38, '<6f', *BULBS_BOX)
        out['available'] = dict(d, header=head.hex())
        for ours, (bo3, flash) in BULBS.items():
            d = conv.convert(bo3, 'enh/bo3_gum_' + ours, own)
            if not d:
                raise SystemExit('bo3 gum: effect %s: %s' % (bo3, conv.warnings))
            elems = []
            for tag in BULB_TAGS:
                for e in d['elems']:
                    h = bytearray(bytes.fromhex(e['header']))
                    struct.pack_into('<i', h, SPAWN, 2 * flash)
                    struct.pack_into('<2i', h, DELAY, 0, 0)
                    struct.pack_into('<2i', h, LIFE, flash, 0)
                    for k in range(3):
                        o = struct.unpack_from('<f', h, ORIGIN + 8 * k)[0]
                        struct.pack_into('<f', h, ORIGIN + 8 * k, o + self.tags[tag][k])
                    elems.append(brought(dict(e, header=h.hex()), out_of(self.tags[tag]), BULB_LIGHT))
            head = bytearray(bytes.fromhex(d['header']))
            efx.put(head, 0x24, '<3h', len(elems), 0, 0)
            efx.put(head, 0x38, '<6f', *BULBS_BOX)
            out[ours] = dict(d, header=head.hex(), elems=elems)
        mine = sorted(v for v in made.values() if v and v.startswith(PREFIX))
        lines = ['material,%s/materials/%s.json' % (SUB, n) for n in mine]
        for n, d in sorted(conv.children.items()):
            f = n.split('/')[-1]
            write_json(os.path.join(OUT, 'fx', f + '.json'), d)
            lines.append('fx,%s/fx/%s.json' % (SUB, f))
        for ours, d in out.items():
            write_json(os.path.join(OUT, 'fx', 'bo3_gum_%s.json' % ours), d)
            lines.append('fx,%s/fx/bo3_gum_%s.json' % (SUB, ours))
            self.rows.append('fx,enh/bo3_gum_' + ours)
        for w in conv.warnings:
            print('bo3 gum: effects: ' + w)
        print('bo3 gum: %d effects (%d of their runners), own materials %s' % (len(out), len(conv.children), mine))
        return lines


def templates():
    os.makedirs(os.path.join(OUT, 'templates'), exist_ok=True)
    for t in ('material_model', 'material_emissive_lit', 'material_glass', 'material_decal', 'material_fx_em', 'material_fx_pcloud', 'xmodel_rigid', 'xmodelmesh_rigid'):
        shutil.copy2(os.path.join(CORE, 'templates', t + '.json'), os.path.join(OUT, 'templates', t + '.json'))


def zone_block(lines):
    raw = open(ZONE, encoding='utf-8', newline='').read()
    nl = '\r\n' if '\r\n' in raw else '\n'
    text = raw.replace('\r\n', '\n')
    block = '\n'.join([BEGIN] + lines + [END])
    if BEGIN in text:
        head, rest = text.split(BEGIN, 1)
        text = head + block + rest.split(END, 1)[1]
    else:
        text = text.rstrip('\n') + '\n\n' + block + '\n'
    with open(ZONE + '.tmp', 'w', encoding='utf-8', newline='') as f:
        f.write(text.replace('\n', nl))
    os.replace(ZONE + '.tmp', ZONE)


def main():
    for sub in ('materials', 'xmodels', 'models', 'anims', 'fx'):
        shutil.rmtree(os.path.join(OUT, sub), ignore_errors=True)
    shutil.rmtree(IMAGES, ignore_errors=True)
    templates()
    b = Build()
    b.machine()
    b.bulbs()
    b.lion()
    b.flying()
    fx_lines = b.effects()
    write_json(os.path.join(ENH, 'scriptbundle', 'default', ANIM_BUNDLE + '.json'), {'anim_' + n: 'anim#' + n for n in b.anims})
    with open(os.path.join(OUT, 'bgcache.csv'), 'w', newline='\n') as f:
        f.write('\n'.join(b.rows) + '\n')
    # (no material lines for the models' materials: they link with the models)
    lines = b.lines + fx_lines + ['scriptbundle,default/' + ANIM_BUNDLE, 'bgcache,%s/bgcache.csv' % SUB]
    zone_block(lines)
    print('bo3 gum: %d zone lines, %d bgcache rows, %d materials' % (len(lines), len(b.rows), len(b.src.made)))


if __name__ == '__main__':
    main()
