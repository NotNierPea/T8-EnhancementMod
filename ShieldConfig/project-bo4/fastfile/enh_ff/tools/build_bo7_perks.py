"""
Classic Mode's Vulture Aid and Elemental Pop machines from Black Ops 7 (Saluki's casts, Warden Boss's cast_gltf.py), for
enh_ff: Vulture Aid's machine (BO7's "a_mod", rigged) off and powered with its inactive / power on / purchasing anims,
Elemental Pop's off and on models and its ad's frames. The casts are in centimetres; the machines face +x.

Vulture's body is one BO7 material of three layers picked by vertex colour: red 0 the body atlas (albedo, extra9 packed,
extra10 glow), red 255 the gears (extra19, extra20, extra21: the logo and the eyes), green 255 the cable strip (extra30,
extra31, extra32). BO7's packed map: R gloss, G normal y, B occlusion, A normal x.

python build_bo7_perks.py
"""
import json
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
CUSTOM_MAPS = r'C:\Users\yesma\Documents\GitHub\BO4 Custom Maps'
CORE = os.path.join(CUSTOM_MAPS, 'Core')
sys.path.insert(0, os.path.join(CORE, 'tools'))
sys.path.insert(0, os.path.join(CUSTOM_MAPS, 'Warden Boss (BO4)', 'tools'))
import cast  # noqa: E402
import cast_gltf  # noqa: E402

BO7 = r'C:\Users\yesma\Desktop\bo7 ports\new tools\Cordycep-2.9.3.0\exported_files\bo7'
MODELS_IN = os.path.join(BO7, 'models')
ANIMS_IN = os.path.join(BO7, 'animations')
OUT = os.path.join(ENH, 'bo7_perks')
IMAGES = os.path.join(ENH, 'images', 'bo7_perks')
ZONE = os.path.join(ENH, 'enh_ff.zone')
# (the generic anim tree only takes the anims a loaded scriptbundle names: animation::play's "unable to find animation")
ANIM_BUNDLE = 'enh_bo7_perk_anims'
BEGIN = '// bo7 perks: begin'
END = '// bo7 perks: end'
SCALE = 1 / 2.54
MAX_TEXTURE = 2048
FLAT = {'glossMap': '#hash_903dd7f6bd2ee1ed', 'normalMap': '#hash_8c3c2dcaa1919434', 'aoMap': '#hash_bfd1eb9d1e41b805'}
GLOSS_RANGE = [0, 10]
GLASS_GLOSS = [10, 10]
GLASS_ALPHA = 0.35
EMISSIVE_ON = [1.5, 1.5, 1.5]
GLOW_MIN = 40
SCREEN_CELL = (3, 1, 8)
# Elemental Pop's ad: BO7's 8x8 flipbook (top-down) on a stock BO4 screen shader (core_common 7845f65b937108ae's, forward
# lit, "water" pass) that flips its emissive map: frame = time / frameTime, rows counted from the image's bottom
SCREEN_VALUES = {'flipbookRows': [8], 'flipbookCols': [8], 'frameTime': [0.1], 'emissiveScale': [8], 'fresnelPower': [0],
                 'luminanceTint': [0], 'fresnelInvert': [0], 'parallax': [0], 'emissiveTint1': [1, 1, 1], 'colorTint': [1, 1, 1]}

# our model: (BO7 model, {our anim: BO7 anim})
MODELS = {
    'enh_bo7_vulture': ('t10_zm_machine_a_mod_fxanim', {
        'inactive': 't10_fxanim_zm_machine_a_mod_inactive', 'power_on': 't10_fxanim_zm_machine_a_mod_power_on',
        'purchasing': 't10_fxanim_zm_machine_a_mod_purchasing', 'attack': 't10_fxanim_zm_machine_a_mod_attack'}),
    'enh_bo7_elemental': ('t10_zm_machine_elemental_pop', {}),
    'enh_bo7_elemental_on': ('t10_zm_machine_elemental_pop_on', {}),
}
# the xmodels: name -> (glTF, powered)
XMODELS = {'enh_bo7_vending_vulture': ('enh_bo7_vulture', False), 'enh_bo7_vending_vulture_on': ('enh_bo7_vulture', True),
           'enh_bo7_vending_elemental': ('enh_bo7_elemental', False), 'enh_bo7_vending_elemental_on': ('enh_bo7_elemental_on', True)}
LAYERED = 't10_zm_machine_a_mod'
LAYERS = {'a': ('albedo', 'extra9', 'extra10'), 'b': ('extra19', 'extra20', 'extra21'), 'c': ('extra30', 'extra31', 'extra32')}
LAYER_NAMES = {'%s_%s' % (LAYERED, k): k for k in LAYERS}


def write_json(path, d):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + '.tmp', 'w', newline='\n') as f:
        json.dump(d, f, indent=4)
        f.write('\n')
    os.replace(path + '.tmp', path)


def slug(name):
    return re.sub(r'[^a-z0-9_]', '_', name.lower().replace('t10_zm_machine_', '').replace('mtl_wpn_t10_zmb_perk_', ''))


def fit(im):
    from PIL import Image
    if max(im.size) <= MAX_TEXTURE:
        return im
    s = MAX_TEXTURE / float(max(im.size))
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)


def image(model_dir, rel):
    if not rel or os.path.basename(rel.replace('\\', '/')).startswith('$'):
        return None
    p = os.path.join(model_dir, rel.replace('\\', '/'))
    return p if os.path.isfile(p) else None


def save(im, name):
    os.makedirs(IMAGES, exist_ok=True)
    im.save(os.path.join(IMAGES, name))
    return 'bo7_perks/' + name


def made(name):
    return os.path.isfile(os.path.join(IMAGES, name))


def color_map(src, name, crop=None, alpha=None):
    from PIL import Image
    if made(name + '_c.png'):
        return 'bo7_perks/' + name + '_c.png'
    # (BO7's albedo alpha is a mask: material_emissive_lit cut the powered models' surfaces where it was under half)
    im = Image.open(src).convert('RGB' if alpha is None else 'RGBA')
    if crop:
        im = im.crop(crop)
    im = fit(im)
    if alpha is not None:
        im.putalpha(alpha.resize(im.size, Image.BILINEAR) if hasattr(alpha, 'resize') else Image.new('L', im.size, alpha))
    return save(im, name + '_c.png')


def surface_maps(src, name):
    import numpy as np
    from PIL import Image
    opts = (('n', 'normalMap', 'linear'), ('g', 'glossMap', 'bc4'), ('o', 'aoMap', 'bc4'))
    if all(made('%s_%s.png' % (name, x)) for x, _, _ in opts):
        return {slot: 'bo7_perks/%s_%s.png,%s' % (name, x, o) for x, slot, o in opts}
    a = np.asarray(fit(Image.open(src).convert('RGBA'))).astype(np.float32) / 255.0
    if a.shape[0] < 8:
        return {}
    x, y = a[..., 3] * 2 - 1, a[..., 1] * 2 - 1
    z = np.sqrt(np.clip(1 - x * x - y * y, 0, 1))
    out = {}
    for suffix, slot, pixels, option in (('n', 'normalMap', np.stack([x, y, z], -1) * 0.5 + 0.5, 'linear'),
                                         ('g', 'glossMap', a[..., 0], 'bc4'), ('o', 'aoMap', a[..., 2], 'bc4')):
        out[slot] = save(Image.fromarray(np.round(pixels * 255).astype(np.uint8)), '%s_%s.png' % (name, suffix)) + ',' + option
    return out


def glow_map(src, name, color=None, crop=None):
    """a glow image (or the colour map times it), None when it's dark"""
    from PIL import Image, ImageChops
    if made(name + '_e.png'):
        return 'bo7_perks/' + name + '_e.png'
    g = Image.open(src).convert('RGB')
    if crop:
        g = g.crop(crop)
    g = fit(g)
    if max(hi for _, hi in g.getextrema()) <= GLOW_MIN:
        return None
    if color:
        c = fit(Image.open(color).convert('RGB').crop(crop) if crop else Image.open(color).convert('RGB'))
        g = ImageChops.multiply(c.resize(g.size), g.convert('L').convert('RGB'))
    return save(g, name + '_e.png')


def material(name, template, textures, values=None):
    d = {'name': name, 'template': '../templates/%s.json' % template,
         'textures': {k: v if v.startswith('#') else v + ',stream' for k, v in textures.items() if v}}
    if values:
        d['values'] = values
    write_json(os.path.join(OUT, 'materials', name + '.json'), d)
    return 'bo7_perks/materials/%s.json' % name


def build_material(model_dir, gname, files, powered):
    """our material for a glTF material of a model: its json path"""
    own = 'enh_bo7_' + slug(gname)
    screen = 'screen' in gname
    if gname in LAYER_NAMES:
        cslot, pslot, gslot = LAYERS[LAYER_NAMES[gname]]
    else:
        cslot, pslot, gslot = 'albedo', 'extra9', 'extra10'
    color_src, packed_src, glow_src = image(model_dir, files.get(cslot)), image(model_dir, files.get(pslot)), image(model_dir, files.get(gslot))
    crop = None
    if screen and color_src:
        from PIL import Image
        w = Image.open(color_src).size[0] // SCREEN_CELL[2]
        if w >= 64:
            crop = (SCREEN_CELL[0] * w, SCREEN_CELL[1] * w, (SCREEN_CELL[0] + 1) * w, (SCREEN_CELL[1] + 1) * w)
    if 'glass' in gname:
        alpha = None
        op = image(model_dir, files.get('extra11'))
        if op:
            from PIL import Image
            alpha = Image.open(op).convert('L')
        else:
            alpha = round(GLASS_ALPHA * 255)
        return material(own, 'material_trans', {'colorMap': color_map(color_src, own, alpha=alpha)}, {'glossRange': GLASS_GLOSS})
    if not color_src:
        from PIL import Image
        color = save(Image.new('RGBA', (4, 4), (40, 40, 40, 255)), own + '_c.png')
    else:
        color = color_map(color_src, own, crop=crop)
    tex = dict(FLAT, colorMap=color)
    if packed_src:
        tex.update(surface_maps(packed_src, own))
    if screen and powered and color_src:
        return material(own + '_flip', 'material_screen_flipbook', {
            'colorMap': save(Image.new('RGBA', (4, 4), (8, 8, 10, 255)), own + '_flip_c.png'),
            'emissiveMap': screen_sheet(color_src, own + '_flip_e.png'), 'normalMap': FLAT['normalMap']}, SCREEN_VALUES)
    if powered and glow_src:
        lit = 'light' in gname
        glow = glow_map(glow_src, own, color=color_src if lit else None, crop=crop)
        if glow:
            tex['emissiveMap'] = glow
            return material(own + '_on', 'material_emissive_lit', tex, {'glossRange': GLOSS_RANGE, 'emissiveTint1': EMISSIVE_ON})
    return material(own, 'material_model', tex, {'glossRange': GLOSS_RANGE})


def vertex_layers(path):
    """the layered meshes' vertex layers ('a' / 'b' / 'c' by vertex colour): {mesh index: [layer]}"""
    out = {}
    mnodes = cast.read(path)[0].find('modl')[0].find('mesh')
    for i, me in enumerate(mnodes):
        cols = me.props.get('c0')
        if cols:
            out[i] = ['c' if (c >> 8) & 0xFF > 127 else 'b' if c & 0xFF > 127 else 'a' for c in cols]
    return out


def convert(base, src, anims):
    path = os.path.join(MODELS_IN, src, src + '_LOD0.cast')
    layers = vertex_layers(path)

    def split(mesh_i, mname, faces):
        if mname != LAYERED or mesh_i not in layers:
            return None
        groups = {'a': [], 'b': [], 'c': []}
        lv = layers[mesh_i]
        for f in faces:
            ls = [lv[v] for v in f]
            groups[max(set(ls), key=ls.count)].append(f)
        return [('%s_%s' % (LAYERED, k), fs) for k, fs in groups.items() if fs]

    paths = {'%s_%s' % (base.replace('enh_bo7_', ''), a): os.path.join(ANIMS_IN, b + '.cast') for a, b in anims.items()}
    info = cast_gltf.convert(path, paths, os.path.join(OUT, 'models'), base, lambda n: n.split('\\')[-1], scale=SCALE,
                             face_split=split)
    m = cast.model(path, raw=True)
    files = {mat['name'].split('\\')[-1]: mat['files'] for mat in m['materials'].values()}
    print('bo7 perks: %s from %s, %d bones, %d anims, materials %s' % (base, src, len(info['bones']), len(info['anims']),
                                                                      sorted(info['materials'])))
    return info, os.path.join(MODELS_IN, src), files


def screen_sheet(src, name):
    """the flipbook with its rows bottom-up (BO4's shader counts rows from the image's bottom, BO7's sheet runs top-down)"""
    from PIL import Image
    im = fit(Image.open(src).convert('RGB'))
    n, cell = SCREEN_CELL[2], im.height // SCREEN_CELL[2]
    out = Image.new('RGB', im.size)
    for r in range(n):
        out.paste(im.crop((0, r * cell, im.width, (r + 1) * cell)), (0, (n - 1 - r) * cell))
    return save(out, name)


def templates():
    os.makedirs(os.path.join(OUT, 'templates'), exist_ok=True)
    for t in ('material_model', 'material_trans', 'material_emissive_lit', 'material_screen_flipbook', 'xmodel_rigid',
              'xmodelmesh_rigid'):
        shutil.copy2(os.path.join(CORE, 'templates', t + '.json'), os.path.join(OUT, 'templates', t + '.json'))


def zone_block(lines):
    text = open(ZONE, encoding='utf-8').read()
    block = '\n'.join([BEGIN] + lines + [END])
    if BEGIN in text:
        head, rest = text.split(BEGIN, 1)
        text = head + block + rest.split(END, 1)[1]
    else:
        text = text.rstrip('\n') + '\n\n' + block + '\n'
    with open(ZONE + '.tmp', 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    os.replace(ZONE + '.tmp', ZONE)


def main():
    for sub in ('materials', 'xmodels', 'models', 'anims', 'fx'):
        shutil.rmtree(os.path.join(OUT, sub), ignore_errors=True)
    shutil.rmtree(IMAGES, ignore_errors=True)
    templates()
    converted = {base: convert(base, src, anims) for base, (src, anims) in MODELS.items()}
    lines, rows = [], []
    for name, (base, powered) in XMODELS.items():
        info, model_dir, files = converted[base]
        mats = {}
        for gname in info['materials']:
            src_name = LAYERED if gname in LAYER_NAMES else gname
            mats[gname] = build_material(model_dir, gname, files.get(src_name, {}), powered)
        write_json(os.path.join(OUT, 'xmodels', name + '.json'), {
            'name': name, 'templateModel': '../templates/xmodel_rigid.json', 'templateMesh': '../templates/xmodelmesh_rigid.json',
            'gltf': '../models/%s.gltf' % base, 'scale': 1.0, 'materials': mats, 'stream': True, 'collision': 'hull'})
        lines.append('xmodel,bo7_perks/xmodels/%s.json' % name)
        rows.append('model,' + name)
    bundle = {}
    for base, (info, _, _) in converted.items():
        for aname in info['anims']:
            xanim = 'enh_bo7_' + aname
            write_json(os.path.join(OUT, 'anims', xanim + '.json'), {
                'name': xanim, 'gltf': '../models/%s.gltf' % base, 'animation': aname, 'framerate': 30, 'scale': 1.0, 'loop': False})
            lines.append('xanim,bo7_perks/anims/%s.json' % xanim)
            rows.append('xanim,' + xanim)
            bundle['anim_' + xanim] = 'anim#' + xanim
            print('bo7 perks: anim %s (%d frames)' % (xanim, info['anims'][aname]['frames']))
    write_json(os.path.join(ENH, 'scriptbundle', 'default', ANIM_BUNDLE + '.json'), bundle)
    lines.append('scriptbundle,default/' + ANIM_BUNDLE)
    with open(os.path.join(OUT, 'bgcache.csv'), 'w', newline='\n') as f:
        f.write('\n'.join(rows) + '\n')
    lines.append('bgcache,bo7_perks/bgcache.csv')
    zone_block(lines)
    print('bo7 perks: %d zone lines, %d bgcache rows' % (len(lines), len(rows)))


if __name__ == '__main__':
    main()
