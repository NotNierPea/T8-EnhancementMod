"""
Taking an elixir out of the gum machine: the game's elixir drink without the drinking (the user's idea). The hand brings
the bottle up and holds it, then puts it away: the raise backwards. (The part after the drinking starts with the bottle
still tipped: cutting to it showed a split second of drinking.)

The drink is an offhand weapon per rarity (zm_bgb.gsc's level.var_ddff6359) whose gesture table plays a view anim (72
frames, one per rarity; a right hand one of 94 for two guns) and a third person one (58). Ours are copies of the six
weapons, enh_elixir_take_<rarity>, with tables and gestures of their own on the anims spliced: the same length, so the
weapons' times and the anims' marks stay as they are. In a spliced anim:

- the raise, the hold there and back (slower, it fills the drinking's time), the raise backwards, then, the hand out of
  view, a few frames into the end of the game's
- everything of the bottle goes with it, so it stays full (the drink empties it)
- its sound is the drink's up to the gulping (build_enh_sounds.py --gum)

The bottle labels are camo sets: the game's 55 and the support mod's after them (build_elixirs.py), each in the one table
of its rarity, empty in the others. A weapon's camo list says which of the sets its table has, and the game reads both
unchecked: a set the list has and the table hasn't is a crash, and the bottle in the hand is asked for the next one's
label as that one comes. So the copies have the support mod's own lists (build that first when its elixirs change), then
none up to CAMO_SETS.

python build_elixir_take.py
"""
import copy
import glob
import json
import os
import shutil
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
CORE = r'C:\Users\yesma\Documents\GitHub\BO4 Custom Maps\Core'
sys.path.insert(0, os.path.join(CORE, 'tools'))
import bo4_xanim as XA  # noqa: E402
import xanim_spin as XS  # noqa: E402
import weapondef_fields  # noqa: E402
import build_bo3_perks as P  # noqa: E402

STOCK = os.path.join(HERE, 'stock', 'elixir')
SUB = 'elixir_take'
OUT = os.path.join(ENH, SUB)
ZONE = os.path.join(ENH, 'enh_ff.zone')
BEGIN = '// elixir take: begin'
END = '// elixir take: end'
# (the linker's type order follows the zone's first lines: the tables first in it, or it links the weapons before the
# tables they name, an empty one of the name before the real one: two of a name in the zone)
TABLES_BEGIN = '// elixir take tables (first, so they link before the weapons): begin'
TABLES_END = '// elixir take tables: end'
NAME = 'enh_elixir_take_'
MASK = 0x7FFFFFFFFFFFFFFF

# the rarities' weapons, as zm_bgb.gsc has them (classic, whimsical, common, rare, legendary, epic)
WEAPONS = ['d0f29de78e218ad', '5e07292c519531e6', '305e5faa9ecb625a', '23cc1f9c16b375c3', '155cc0a9ba3c3260', '2394c41f048f7d2']
CAMO_SETS = 160
SUPPORT = r'C:\Users\yesma\Documents\GitHub\shield-support-mod\ShieldConfig\project-bo4\fastfile\support_ff\elixirs'
GESTURES, TABLES = '968', '978'
TUNABLES_NAME = 0x40
# a gesture's anims: the view one, another hand's, the third person one
VIEW, THIRD = '20', 'c0'
# the cuts, in frames of the anim: the raise up to "up", the hold's last source frame "held" (there and back by "back"),
# the raise backwards to the source frame "down" at "end" (the bottle still in the hand), the game's own from "rest" on
# after BLEND frames; whether it has a bottle
CUTS = {72: {'up': 14, 'held': 24, 'back': 44, 'down': 6, 'end': 52, 'rest': 55, 'bottle': True},
        94: {'up': 24, 'held': 39, 'back': 60, 'down': 18, 'end': 66, 'rest': 73, 'bottle': True},
        58: {'up': 8, 'held': 10, 'back': 36, 'down': 0, 'end': 44, 'rest': 50, 'bottle': False}}
# (the hold's share going there)
THERE, BLEND = 0.62, 5
# header: the name, streams' counts, the notifies' count
H_NAME, H_INTS, H_RANDOM_BYTES, H_NOTIFIES = 0x70, 0xE8, 0xF4, 0x110
SOUND_NOTES = ('2d sound', 'sound')
SOUNDS = {72: 'enh_elixir_take', 94: 'enh_elixir_take_ri', 58: 'enh_elixir_take_npc'}


def fnv(s):
    h = 0xcbf29ce484222325
    for c in s.lower().encode():
        h = ((h ^ c) * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF
    return h & MASK


def write_json(path, d):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + '.tmp', 'w', newline='\n') as f:
        json.dump(d, f, indent=1)
        f.write('\n')
    os.replace(path + '.tmp', path)


def stock(kind, h):
    return json.load(open(os.path.join(STOCK, kind, h.replace('#', '').replace('hash_', '') + '.json')))


# ---- the streams (bo4_xanim's, its 2D keys as they are: the z as a float, its bit 30 w's sign)

def unpack2(v):
    u = struct.unpack('<I', v)[0]
    z = struct.unpack('<f', struct.pack('<I', u & ~(1 << 30)))[0]
    z = max(-1.0, min(1.0, z))
    w = (1 - z * z) ** 0.5
    return np.array([0.0, 0.0, z, -w if u >> 30 & 1 else w])


def pack2(q):
    u = struct.unpack('<I', struct.pack('<f', float(max(-1.0, min(1.0, q[2])))))[0] & ~(1 << 30)
    return struct.pack('<I', u | (1 << 30 if q[3] < 0 else 0))


XA._q2d = unpack2


def decode(d):
    XS.check(d)
    a = XA.decode(d)
    got = a['used']
    # (a third person anim's dataInt ends with a float3 more, kept as it is)
    if got[1] - got[0] not in (0, 12) or got[2] != got[3] or got[4] != got[5]:
        raise SystemExit('elixir take: %s: streams %s' % (d['name'], got))
    return a


def reduce(values, tol):
    """the frames to key: the ends of runs that don't change"""
    n = len(values)
    keep = [f for f in range(n) if f in (0, n - 1) or np.abs(values[f] - values[f - 1]).max() > tol or np.abs(values[f + 1] - values[f]).max() > tol]
    return keep


def encode(d, rot, trans, name):
    """d with its bones' values on every frame (rot {bone: n x 4}, trans {bone: n x 3}; a bone in neither as it was)"""
    d = copy.deepcopy(d)
    head = bytearray(bytes.fromhex(d['header']))
    c = list(struct.unpack_from('<10H', head, XS.COUNTS))
    nf = d['numframes']
    names = d['names']
    old = decode(d)
    _, _, _, ds_old, db_old, _ = XS._streams(d)
    lay = XS._layout(c, nf, ds_old, db_old)
    ds, db, rs, ri, di = [], [], b'', b'', b''
    # rotations: cat 1 and 2 keyed, the statics as they are
    key1, key2 = b'', b''
    for i in range(c[0], c[0] + c[1] + c[2]):
        q = np.array(rot[names[i]], dtype=np.float64)
        for k in range(1, len(q)):
            if np.dot(q[k], q[k - 1]) < 0:
                q[k] = -q[k]
        fr = reduce(q, 1e-7)
        ds.append(len(fr) - 1)
        db += fr
        if i < c[0] + c[1]:
            key1 += b''.join(pack2(q[f]) for f in fr)
        else:
            key2 += b''.join(struct.pack('<Q', XS.pack_quat(q[f] / np.linalg.norm(q[f]))) for f in fr)
    ds += ds_old[lay['ds_rot']:lay['ds_rot'] + c[3] * 2 + c[4] * 4]
    # translations: cat 5 (bytes) and 6 (shorts) keyed, the statics as they are
    key6 = b''
    for j in range(c[5] + c[6]):
        idx = db_old[lay['idx56'][j]]
        v = np.array(trans[names[idx]], dtype=np.float64)
        fr = reduce(v, 1e-7)
        ds.append(len(fr) - 1)
        db += [idx] + fr
        mn, mx = v.min(axis=0), v.max(axis=0)
        top = 255.0 if j < c[5] else 65535.0
        size = np.where(mx > mn, (mx - mn) / top, 0.0)
        di += struct.pack('<6f', *mn, *size)
        raw = np.rint(np.divide(v - mn, size, out=np.zeros_like(v), where=size > 0)).clip(0, top).astype(int)
        if j < c[5]:
            ri += b''.join(bytes(int(x) for x in raw[f]) for f in fr)
        else:
            key6 += b''.join(struct.pack('<3H', *(int(x) for x in raw[f])) for f in fr)
    db += db_old[lay['c7']:]
    di += bytes.fromhex(d['dataInt'])[24 * (c[5] + c[6]):]
    rs = key1 + key2 + key6
    struct.pack_into('<I', head, XS.RANDOM_SHORTS, len(rs) // 2)
    struct.pack_into('<I', head, XS.DATA_BYTES, len(db))
    struct.pack_into('<I', head, H_INTS, len(di) // 4)
    struct.pack_into('<I', head, XS.DATA_SHORTS, len(ds))
    struct.pack_into('<I', head, H_RANDOM_BYTES, len(ri))
    for n in d['notify']:
        if n['param3'] in SOUND_NOTES:
            raw = bytearray(bytes.fromhex(n['raw']))
            struct.pack_into('<Q', raw, 0, fnv(SOUNDS[nf]))
            n['raw'] = raw.hex()
    struct.pack_into('<H', head, H_NOTIFIES, len(d['notify']))
    struct.pack_into('<Q', head, H_NAME, fnv(name))
    d.update(name=name, header=head.hex(), dataByte=bytes(db).hex(), dataShort=struct.pack('<%dH' % len(ds), *ds).hex(),
             dataInt=di.hex(), randomDataByte=ri.hex(), randomDataShort=rs.hex())
    del old
    return d


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def mix(a, b, t, quat):
    if quat and np.dot(a, b) < 0:
        b = -b
    r = a * (1 - t) + b * t
    return r / np.linalg.norm(r) if quat else r


def splice(d, name):
    a = decode(d)
    nf = a['numframes']
    cut = CUTS[nf]
    up, held, back, down, end, rest = (float(cut[k]) for k in ('up', 'held', 'back', 'down', 'end', 'rest'))
    turn = up + (back - up) * THERE

    def source(f):
        """the source frame of a frame up to the end"""
        if f <= up:
            return float(f)
        if f <= turn:
            return up + (f - up) * (held - up) / (turn - up)
        if f <= back:
            return held + (f - turn) * (up - held) / (back - turn)
        return up + (f - back) * (down - up) / (end - back)

    def value(keys, f, quat, bottle):
        at = lambda t: XA.sample(keys, t, quat)  # noqa: E731
        if f <= end:
            return at(source(f))
        if bottle:
            return at(down)
        return mix(at(down), at(max(float(f), rest)), ease((f - end) / float(BLEND)), quat)
    rot, trans = {}, {}
    for n, keys in a['rot'].items():
        if keys is not None:
            rot[n] = np.array([value(keys, f, True, n.startswith('tag_fluid') or n == 'tag_lid') for f in range(nf + 1)])
    for n, keys in a['trans'].items():
        if keys is not None:
            trans[n] = np.array([value(keys, f, False, n.startswith('tag_fluid') or n == 'tag_lid') for f in range(nf + 1)])
    out = encode(d, rot, trans, name)
    if cut['bottle']:
        for mark in out['list30']:
            if mark['str0'] == 'show offhand':
                raw = bytearray(bytes.fromhex(mark['raw']))
                struct.pack_into('<f', raw, 8, end / float(nf))
                mark['raw'] = raw.hex()
    # (read back: the bones where they should be)
    b = decode(out)
    worst = [0.0, 0.0, '', '']
    for n, want in rot.items():
        if len(a['rot'][n][0]) < 2:
            continue
        for f in range(nf + 1):
            e = 1 - abs(np.dot(XA.sample(b['rot'][n], f, True), want[f] / np.linalg.norm(want[f])))
            if e > worst[0]:
                worst[0], worst[2] = e, n
    for n, want in trans.items():
        if len(a['trans'][n][0]) < 2:
            continue
        for f in range(nf + 1):
            e = np.abs(XA.sample(b['trans'][n], f) - want[f]).max()
            if e > worst[1]:
                worst[1], worst[3] = e, n
    print('elixir take: %s: %d frames, %d bones, %d bytes, off by at most %.6f (%s) / %.3f (%s)' % (
        name, nf, len(a['names']), sum(len(out[k]) // 2 for k in ('dataByte', 'dataInt', 'dataShort', 'randomDataByte', 'randomDataShort')),
        worst[0], worst[2], worst[1], worst[3]))
    if worst[0] > 1e-3 or worst[1] > 0.6:
        raise SystemExit('elixir take: %s reads back wrong' % name)
    return out


def raw_named(d, name):
    raw = bytearray(bytes.fromhex(d['raw']))
    struct.pack_into('<Q', raw, 0, fnv(name))
    return dict(d, name=name, raw=raw.hex())


class Build:
    def __init__(self):
        self.anims, self.gestures, self.lines, self.rows = {}, {}, [], []

    def anim(self, h):
        """our anim of a stock one, the stock one itself when it has nothing to cut"""
        key = h.replace('#hash_', '')
        if key in self.anims:
            return self.anims[key]
        d = stock('xanim', key)
        moving = [n for n, k in decode(d)['rot'].items() if k is not None and len(k[0]) > 1] if d['names'] else []
        if not any(n.startswith(('j_wrist_le', 'j_wrist_ri')) for n in moving) or d['numframes'] not in CUTS:
            self.anims[key] = h
            return h
        name = NAME + 'anim_%d' % len([v for v in self.anims.values() if not v.startswith('#')])
        write_json(os.path.join(OUT, 'anims', name + '.json'), splice(d, name))
        self.lines.append('xanim,%s/anims/%s.json' % (SUB, name))
        self.rows.append('xanim,' + name)
        self.anims[key] = name
        return name

    def gesture(self, h):
        key = h.replace('#hash_', '')
        if key not in self.gestures:
            name = NAME + 'gesture_%d' % len(self.gestures)
            d = raw_named(stock('gesture', key), name)
            d['xanims'] = {o: self.anim(x) for o, x in d['xanims'].items()}
            write_json(os.path.join(OUT, 'gestures', name + '.json'), d)
            self.lines.append('gesture,%s/gestures/%s.json' % (SUB, name))
            self.rows.append('gesture,' + name)
            self.gestures[key] = name
        return self.gestures[key]

    def weapon(self, rarity, h):
        x = stock('weapon', h)
        name = NAME + str(rarity)
        table = [t for t in x['slots'][TABLES] if t][0]
        own = [g for g in x['slots'][GESTURES] if g][0]
        tname = NAME + 'table_%d' % rarity
        t = raw_named(stock('gesturetable', table), tname)
        t['gestures'] = {o: self.gesture(g) for o, g in t['gestures'].items()}
        write_json(os.path.join(OUT, 'tables', tname + '.json'), t)
        self.lines.append('gesturetable,%s/tables/%s.json' % (SUB, tname))
        self.rows.append('gesturetable,' + tname)
        x['header'] = P.swap_hashes(bytes.fromhex(x['header']), {int(h, 16) & MASK: fnv(name)}).hex()
        for k, slot in enumerate(('a58', 'a60')):
            tun = x['slots'].get(slot)
            if tun:
                raw = bytearray(bytes.fromhex(tun['header']))
                n = fnv('%s_tunables%d' % (name, k))
                struct.pack_into('<Q', raw, TUNABLES_NAME, n | (struct.unpack_from('<Q', raw, TUNABLES_NAME)[0] & ~MASK & 0xFFFFFFFFFFFFFFFF))
                tun['header'] = raw.hex()
                if 'tunables%d' % (k + 1) in x:
                    x['tunables%d' % (k + 1)] = '#hash_%x' % n
        x['name'] = '#hash_%x' % fnv(name)
        x['slots'] = {k: v if k in ('a58', 'a60') else P.ref(v, {}) for k, v in x['slots'].items()}
        x['slots'][GESTURES] = [',' + self.gesture(own)] + [None] * (len(x['slots'][GESTURES]) - 1)
        x['slots'][TABLES] = [',' + tname] + [None] * (len(x['slots'][TABLES]) - 1)
        x['camoList'] = labels(h, x['camoList'])
        weapondef_fields.sync(x)
        write_json(os.path.join(OUT, 'weapons', name + '.json'), x)
        self.lines.append('weapon,%s/weapons/%s.json' % (SUB, name))
        self.rows.append('weapon,' + name)
        print('elixir take: %s (%s)' % (name, h))


def labels(weapon, stock_list):
    """the camo list of a bottle weapon with the support mod's labels, checked against its table"""
    out = stock_list
    p = os.path.join(SUPPORT, 'weapon', weapon + '.json')
    if os.path.isfile(p):
        d = json.load(open(p))
        out = d['camoList']
        camo = d['slots']['a28'].lstrip(',').replace('#', '').replace('hash_', '')
        sets = json.load(open(os.path.join(SUPPORT, 'weaponcamo', camo + '.json')))['camoMaterials']
        has = [bool(c and c[0]['camoMaterial'][0]) for c in out]
        if has != [bool(m['materials']) for m in sets] or out[:len(stock_list)] != stock_list:
            raise SystemExit('elixir take: the labels of %s are not as the support mod has them' % weapon)
    if len(out) > CAMO_SETS:
        raise SystemExit('elixir take: more than %d labels' % CAMO_SETS)
    return out + [[{'camoMaterial': [0, 0]}] for _ in range(CAMO_SETS - len(out))]


def without(text, begin, end):
    if begin not in text:
        return text
    head, rest = text.split(begin, 1)
    return head.rstrip('\n') + '\n' + rest.split(end, 1)[1].lstrip('\n')


def zone_block(lines, tables):
    raw = open(ZONE, encoding='utf-8', newline='').read()
    nl = '\r\n' if '\r\n' in raw else '\n'
    text = raw.replace('\r\n', '\n')
    text = without(without(text, TABLES_BEGIN, TABLES_END), BEGIN, END)
    rows = text.split('\n')
    first = next(i for i, r in enumerate(rows) if r.startswith('image,'))
    rows[first:first] = [TABLES_BEGIN] + tables + [TABLES_END]
    text = '\n'.join(rows).rstrip('\n') + '\n\n' + '\n'.join([BEGIN] + lines + [END]) + '\n'
    with open(ZONE + '.tmp', 'w', encoding='utf-8', newline='') as f:
        f.write(text.replace('\n', nl))
    os.replace(ZONE + '.tmp', ZONE)


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    b = Build()
    for rarity, h in enumerate(WEAPONS):
        b.weapon(rarity, h)
    with open(os.path.join(OUT, 'bgcache.csv'), 'w', newline='\n') as f:
        f.write('\n'.join(b.rows) + '\n')
    # (anims, then the gestures that name them, their tables, the weapons)
    order = ('xanim', 'gesture', 'gesturetable', 'weapon')
    lines = sorted(b.lines, key=lambda l: order.index(l.split(',')[0]))
    tables = [l for l in lines if l.startswith('gesturetable,')]
    zone_block([l for l in lines if l not in tables] + ['bgcache,%s/bgcache.csv' % SUB], tables)
    print('elixir take: %d anims, %d gestures, %d weapons' % (len([1 for l in lines if l.startswith('xanim')]), len(b.gestures), len(WEAPONS)))


if __name__ == '__main__':
    main()
