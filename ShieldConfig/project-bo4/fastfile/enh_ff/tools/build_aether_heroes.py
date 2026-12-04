"""
The Aether specialists on the Chaos maps. The Chaos ones (chakram, hammer, scepter, sword pistol) are zm_common's, so
they already work on every map; the Aether ones (Ragnarok DG-5, Path of Sorrows, Overkill, Hellfire) are only in the
Aether maps' zones. This makes a level zone for each stock Chaos map, hooked on it (enh_aether_heroes_<map>), holding
what The Giant's port took from zm_office for them (BO4 Custom Maps/The Giant (BO4)/tools/giant_heroes.py, in Core):

- the weapons, their models, anims, effects, images, shared sounds, flame tables, sounds and names
- their scripts as the zone's forced scripts (acts' "!"): the game loads every zone's forced list with the level's
  scripts, so their autoexecs register the specialists on that map only (zombie_vortex comes in as their include)

Each map's zone leaves out the assets that map already has (stock images, materials, effects of the same name): they
link to the map's by name, so no asset is in two zones at once. Their streamed data (images, meshes, the sound bank) is
one shared xpak, enh_aether_heroes_zm_towers.xpak (a zone's name: the client redirects only those), written by a fifth
zone with every asset (enh_aether_heroes_all, not installed).

The files are linked (hard links, else copies) from Core into aether_heroes/ (not in git: run this before linking).

python build_aether_heroes.py [--link] [--deploy]
  --link    link the four zones with acts into ../_out
  --deploy  copy them into the game and add their hooks to the deployed zone_mods config
"""
import json
import os
import re
import shutil
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
CORE = r'C:\Users\yesma\Documents\GitHub\BO4 Custom Maps\Core'
sys.path.insert(0, os.path.join(CORE, 'tools'))
import copy_weapon as CW  # noqa: E402

GAME = r'C:\Program Files (x86)\Call of Duty Black Ops 4'
ACTS = r'C:\Users\yesma\Documents\GitHub\atian-cod-tools\build\bin\Release\acts.exe'
OUT = os.path.join(ENH, 'aether_heroes')
LINKED = os.path.join(ENH, '_out')
CONFIG = os.path.join(os.path.dirname(ENH), 'EnhancementModT8_FF', 'config.json')
DEPLOYED_CONFIG = os.path.join(GAME, 'project-bo4', 'zone_mods', 'EnhancementModT8_FF', 'config.json')
MAPS = ('zm_towers', 'zm_zodt8', 'zm_mansion', 'zm_red')
NAME = 'enh_aether_heroes_%s'
BANK = 'enh_aether_heroes.all'
# one xpak for the four (>xpak.name: each zone's xpak_read names it): the streamed parts keep the game's keys, so the
# full zone's (every asset, linked last, not installed) holds every map's; 4 copies of 175 MB made the mod zip 1 GB.
# Named as a zone of ours: the client sends only those to project-bo4/zone (custom_zones redirect_path, find_zone_of),
# "enh_aether_heroes.xpak" was looked for in the game's zone folder and every streamed sound and image was missing
XPAK = NAME % MAPS[0]
FULL = 'all'
# the shared xpak's first name, found nowhere
OLD_XPAK = 'enh_aether_heroes'
# the Giant's props zone and its blocks of the specialists
GIANT_ZONE = os.path.join(CORE, 'zm_giant_props.zone')
BLOCKS = ('giant heroes sounds', 'giant heroes props', 'giant heroes')
# Core folder -> ours
FOLDERS = {'giant_heroes_props': 'props', 'giant_heroes_sounds': 'sounds', 'giant_heroes': 'heroes', 'scripts/stock': 'scripts'}
# the include of the spikes' script: loaded with it, not forced
INCLUDES = {CW.fnv('scripts/core_common/ai/zombie_vortex.gsc') & CW.MASK, CW.fnv('scripts/core_common/ai/zombie_vortex.csc') & CW.MASK}
# lines that are no asset of their own name (lists, banks)
NOT_ASSETS = ('bgcache', 'sound', 'localizelist')


def mirror(src, dst):
    """src's tree into dst: hard links (no bytes written), copies where a link can't be made"""
    count = 0
    for root, _, files in os.walk(src):
        rel = os.path.relpath(root, src)
        for f in files:
            if f.endswith('.pickle'):
                continue
            a = os.path.join(root, f)
            b = os.path.normpath(os.path.join(dst, rel, f))
            os.makedirs(os.path.dirname(b), exist_ok=True)
            if os.path.exists(b):
                if os.path.samefile(a, b):
                    continue
                os.remove(b)
            try:
                os.link(a, b)
            except OSError:
                shutil.copy2(a, b)
            count += 1
    return count


def giant_lines():
    """the Giant's zone lines of the specialists: [(type, path, options)]"""
    text = open(GIANT_ZONE).read()
    out = []
    for block in BLOCKS:
        begin = text.index('// %s: begin' % block)
        end = text.index('// %s: end' % block)
        for line in text[begin:end].splitlines():
            if not line or line.startswith('//'):
                continue
            t, _, rest = line.partition(',')
            path, _, opts = rest.partition(',')
            out.append((t, path, opts))
    return out


def ours(path, kind=''):
    """a Core path in our folder (a scriptbundle's: acts reads them from scriptbundle/<type>/, linked there as they are)"""
    if kind == 'scriptbundle':
        return path
    for a, b in FOLDERS.items():
        if path.startswith(a + '/'):
            return 'aether_heroes/%s/%s' % (b, path[len(a) + 1:])
    raise SystemExit('aether heroes: no folder of ours for %s' % path)


def asset_hash(path):
    """the asset a line's file is: its name's hash (hash_x / file_x / script_x files, else the file's name)"""
    base = os.path.splitext(os.path.basename(path))[0]
    for prefix in ('hash_', 'file_', 'script_'):
        if base.startswith(prefix):
            return int(base[len(prefix):], 16) & CW.MASK
    return CW.fnv(base) & CW.MASK


def map_assets(zone):
    """the names of a map's assets: {hash} (acts' asset list of the zone, kept in aether_heroes/_maps)"""
    cache = os.path.join(OUT, '_maps', zone + '.txt')
    if os.path.isfile(cache):
        return {int(h, 16) for h in open(cache).read().split()}
    CW.DUMP = os.path.join(OUT, '_maps', '_dump')
    found = set(CW.dump([0], zone))
    shutil.rmtree(CW.DUMP, ignore_errors=True)
    with open(cache, 'w') as f:
        f.write('\n'.join('%x' % h for h in sorted(found)) + '\n')
    return found


def bank():
    """the specialists' sound bank: the Giant's aliases (zm_office's) as a bank of ours, with enh's alias templates"""
    data = json.load(open(os.path.join(CORE, 'sounds', 'zm_giant_heroes_sounds.json')))
    out = {'name': BANK, 'templates': '../../sounds/templates/sound_aliases.json', 'format': 'flac', 'aliases': data['aliases']}
    for alias in out['aliases']:
        for v in alias.get('variants', []):
            if isinstance(v.get('file'), str):
                v['file'] = v['file'].replace('../giant_heroes_sounds/', '')
    with open(os.path.join(OUT, 'sounds', 'enh_aether_heroes_sounds.json'), 'w', newline='\n') as f:
        json.dump(out, f, indent=4)
        f.write('\n')
    return len(out['aliases'])


def zone_text(zone, lines, skip):
    """a map's zone file (FULL: every asset, linked last for the shared xpak only)"""
    name = NAME % zone
    if zone == FULL:
        head = ['// every Aether specialist asset, linked last only for the shared %s.xpak (a superset of the map zones\'):' % XPAK,
                '// tools/build_aether_heroes.py writes this, not installed, not hooked.']
    else:
        head = ['// the Aether specialists on %s (Ragnarok DG-5, Path of Sorrows, Overkill, Hellfire): tools/build_aether_heroes.py' % zone,
                '// writes this from The Giant\'s port of zm_office\'s (BO4 Custom Maps/Core). Hooked on %s as a level zone.' % zone,
                '// Leaves out %d assets %s already has. Run tools/build_aether_heroes.py first (aether_heroes/ is not in git).' % (len(skip), zone)]
    out = head + ['// streamed data in the shared %s.xpak (%s.zone writes it)' % (XPAK, NAME % FULL),
           '// command: acts.exe fastfilelinker enh_ff\\%s.zone -o <out>' % name,
           '',
           '>game=bo4',
           '>name=' + name,
           '>compression=zlib',
           '>compression.high=true',
           '>xpak.name=' + XPAK,
           '',
           'sound,aether_heroes/sounds/enh_aether_heroes_sounds.json']
    for t, path, opts in lines:
        line = '%s,%s%s' % (t, ours(path, t), ',' + opts if opts else '')
        if t == 'scriptparsetree' and asset_hash(path) not in INCLUDES:
            line = '%s,!%s' % (t, ours(path, t))
        out.append(line)
    return '\n'.join(out) + '\n'


def link(zone):
    name = NAME % zone
    r = subprocess.run([ACTS, 'fastfilelinker', name + '.zone', '-o', LINKED], cwd=ENH, capture_output=True, text=True,
                       encoding='utf-8', errors='replace')
    log = r.stdout + r.stderr
    with open(os.path.join(OUT, '_link_%s.log' % zone), 'w', encoding='utf-8') as f:
        f.write(log)
    errors = [l for l in log.splitlines() if '[ERROR]' in l]
    if r.returncode or errors:
        print('\n'.join(errors[-20:]))
        raise SystemExit('aether heroes: %s did not link (exit %d), see aether_heroes/_link_%s.log' % (name, r.returncode, zone))
    ff = os.path.join(LINKED, 'zone', name + '.ff')
    print('aether heroes: linked %s (%.1f MB)' % (name, os.path.getsize(ff) / 1e6))
    return xpak_keys()


def xpak_keys():
    """the keys in the shared xpak's index (header: index offset 0x38, size 0x40; entries 0x18, key first)"""
    with open(os.path.join(LINKED, 'zone', XPAK + '.xpak'), 'rb') as f:
        hd = f.read(0x48)
        off, size = struct.unpack_from('<QQ', hd, 0x38)
        f.seek(off)
        idx = f.read(size)
    return {struct.unpack_from('<Q', idx, i)[0] for i in range(0, len(idx), 0x18)}


def old_xpaks(root):
    """the xpaks no zone reads now under root/zone: the map zones' own (but the shared one's name) and OLD_XPAK"""
    names = [NAME % zone for zone in MAPS if NAME % zone != XPAK] + [OLD_XPAK]
    return [p for p in (os.path.join(root, 'zone', n + '.xpak') for n in names) if os.path.isfile(p)]


def deployed_files(zone):
    name = NAME % zone
    out = [os.path.join('zone', name + '.ff'), os.path.join('package_index', name + '.wni'),
           os.path.join('zone', 'snd', 'all', BANK + '.sabs')]
    return [p for p in out if os.path.isfile(os.path.join(LINKED, p))]


def set_hooks(path):
    config = json.load(open(path))
    for zone in MAPS:
        config['fastfiles'][NAME % zone] = {'hook': zone, 'type': 'level'}
    with open(path, 'w', newline='\n') as f:
        json.dump(config, f, indent=4)
        f.write('\n')


def main():
    os.makedirs(OUT, exist_ok=True)
    lines = giant_lines()
    count = 0
    for a, b in FOLDERS.items():
        src = os.path.join(CORE, *a.split('/'))
        if a == 'scripts/stock':
            # (only the specialists' of the stock scripts Core keeps)
            os.makedirs(os.path.join(OUT, b), exist_ok=True)
            for t, path, _ in lines:
                if path.startswith(a + '/'):
                    count += mirror_file(os.path.join(src, os.path.basename(path)), os.path.join(OUT, b, os.path.basename(path)))
        else:
            count += mirror(src, os.path.join(OUT, b))
    for t, path, _ in lines:
        if t == 'scriptbundle':
            os.makedirs(os.path.join(ENH, 'scriptbundle', os.path.dirname(path)), exist_ok=True)
            count += mirror_file(os.path.join(CORE, 'scriptbundle', path + '.json'), os.path.join(ENH, 'scriptbundle', path + '.json'))
    aliases = bank()
    print('aether heroes: %d files linked from Core, %d zone lines, %d sound aliases' % (count, len(lines), aliases))

    for zone in MAPS:
        have = map_assets(zone)
        skip = [(t, p, o) for t, p, o in lines if t not in NOT_ASSETS and asset_hash(p) in have]
        keep = [l for l in lines if l not in skip]
        with open(os.path.join(ENH, NAME % zone + '.zone'), 'w', newline='\n') as f:
            f.write(zone_text(zone, keep, skip))
        kinds = {}
        for t, _, _ in skip:
            kinds[t] = kinds.get(t, 0) + 1
        print('aether heroes: %s.zone: %d lines, left out (%s has them): %s' % (NAME % zone, len(keep) + 1, zone,
                                                                               ', '.join('%d %s' % (n, t) for t, n in sorted(kinds.items())) or 'none'))
    with open(os.path.join(ENH, NAME % FULL + '.zone'), 'w', newline='\n') as f:
        f.write(zone_text(FULL, lines, []))
    set_hooks(CONFIG)

    if '--link' in sys.argv or '--deploy' in sys.argv:
        wanted = set()
        for zone in MAPS:
            wanted |= link(zone)
        # (the full zone last: its xpak stays, every map zone's parts in it)
        missing = wanted - link(FULL)
        if missing:
            raise SystemExit('aether heroes: %d streamed parts of the map zones are not in the shared xpak' % len(missing))
        print('aether heroes: %s.xpak holds the %d streamed parts of the four zones' % (XPAK, len(wanted)))
        # (the map zones' own xpaks before the shared one and its first name, gone)
        for old in old_xpaks(LINKED):
            os.remove(old)
    if '--deploy' in sys.argv:
        dst = os.path.join(GAME, 'project-bo4')
        for rel in [os.path.join('zone', XPAK + '.xpak')] + [r for zone in MAPS for r in deployed_files(zone)]:
            os.makedirs(os.path.dirname(os.path.join(dst, rel)), exist_ok=True)
            shutil.copy2(os.path.join(LINKED, rel), os.path.join(dst, rel))
            print('aether heroes: deployed ' + rel)
        # (the ones this script installed before: no zone reads them now)
        for old in old_xpaks(dst):
            os.remove(old)
            print('aether heroes: removed the old ' + os.path.relpath(old, dst))
        set_hooks(DEPLOYED_CONFIG)
        print('aether heroes: hooks added to ' + DEPLOYED_CONFIG)


def mirror_file(a, b):
    if os.path.exists(b):
        if os.path.samefile(a, b):
            return 0
        os.remove(b)
    try:
        os.link(a, b)
    except OSError:
        shutil.copy2(a, b)
    return 1


if __name__ == '__main__':
    main()
