"""
Enh's sounds as a game bank (enh.all): its music, round stingers and announcer lines from the mod's MP3s, the Classic
perk machines' jingles and stings (BO3's where BO3 has the perk, Enh's own file for the others). All the music is music
states in enh_music, played like the game's own: round and game over songs an intro each (state enh_<stem>, alias
mus_enh_<stem>_intro), the boss themes a looping loop each like zm_escape's boss (mus_enh_<stem>_loop). The boss themes are
raised to a -1 dBFS peak: the mod's MP3s are 7-10 dB under the game's music.

python build_enh_sounds.py [--gum]
--gum only puts the gum machine's sounds in the bank made before (the mod's MP3s are gone from the game's folder).
"""
import json
import os
import sys
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
CORE = r'C:\Users\yesma\Documents\GitHub\BO4 Custom Maps\Core'
sys.path.insert(0, os.path.join(CORE, 'tools'))
import bo3snd  # noqa: E402

MP3 = r'C:\Program Files (x86)\Call of Duty Black Ops 4\project-bo4\mods\EnhancementModT8\Sounds'
BO3 = r'D:\SteamLibrary\steamapps\common\Call of Duty Black Ops III'
BO3_DEC = os.path.join(CORE, 'weapons', 'dg2', '_bo3')
BO3_ZONES = ['zm_factory', 'zm_factory_patch', 'zm_common', 'zm_levelcommon', 'zm_patch']
ACTS = r'C:\Users\yesma\Documents\GitHub\atian-cod-tools\build\bin\Release\acts.exe'
SOUNDS = os.path.join(ENH, 'sounds')
WORK = os.path.join(SOUNDS, '_work')
BANK = os.path.join(SOUNDS, 'enh_sounds.json')
BGCACHE = os.path.join(SOUNDS, 'enh_sounds_bgcache.csv')
ZONE = os.path.join(ENH, 'enh_ff.zone')
BEGIN = '// enh sounds: begin'
END = '// enh sounds: end'

MUSIC_LOOP = ['remedy_eye', 'retribution_eye', 'trial_pegasus', 'trial_perseus', 'eleph_phase0', 'eleph_phase1',
              'burtus_theme', 'artifact_theme', 'artifact_theme_2', 'artifact_theme_3', 'avogadro_theme']
MUSIC_ONCE = ['shadows_start1', 'shadows_start2', 'shadows_start3', 'shadows_start4', 'shadows_start5',
              'shadows_start3_long', 'shadows_start4_long', 'shadows_start5_long', 'shadows_end1', 'shadows_end2',
              'shadows_end3', 'zet_start1', 'zet_start2', 'zet_start3', 'zet_start4', 'zet_end1',
              'zet_end2', 'zet_end3', 'zet_end4', 'og_round_start', 'og_round_end']
GAME_OVER = {'shadows_gameover': 'enh_shadows_gameover', 'zet_end': 'enh_zet_gameover', 'og_gameover': 'enh_og_gameover'}
MUSIC_SET = 'enh_music'
LINES = ['welcome_to_cranked', 'cranked_instakill', 'double_points', 'firesale', 'full_ammo', 'nuke', 'carpenter',
         'bonus', 'free_perk', 'full_power', 'yap1', 'yap2', 'yap3', 'yap4', 'yap5', 'yap6', 'yap_pizza1', 'yap_pizza2',
         'yap_pizza3', 'yap_pizza4', 'yap_pizza5', 'yap_pizza6', 'yap_pizza7', 'yap_pizza8', 'bo6_instakill',
         'bo6_double_points', 'bo6_firesale', 'bo6_full_ammo', 'bo6_nuke', 'bo6_carpenter', 'bo6_bonus',
         'bo6_free_perk', 'bo6_full_power']
UI = ['whos_who_sfx', 'achiv_sound']

BO3_JINGLES = {'jugg': 'jugganog', 'speed': 'speed', 'double': 'doubletap'}
ENH_JINGLES = {}
HB21_SOUNDS = r'C:\Users\yesma\Desktop\hb21_perks_v3.1.1\sound_assets\black_ops_2\perks\whos_who'
HB21_JINGLES = {'whos_who': ('whoswho_jingle', 'whoswho_short')}
BO7_SOUNDS = 'C:/Users/yesma/Desktop/bo7 ports/new tools/Cordycep-2.9.3.0/exported_files/bo7/sounds'
BO7_JINGLES = {'vulture': ('e8bbfdc5153df077', 'c61c2d7942e8d4ab'), 'elemental': ('f35ba4ee4010bad7', 'c2e7934c754dec0b')}
MACHINE_LOOP = {'VolMin': 72, 'VolMax': 72, 'DistMin': 40, 'DistMaxDry': 300, 'DistMaxWet': 450, 'PitchMin': 0, 'PitchMax': 0,
                'StartDelay': 0, 'Looping': 'looping'}
MACHINE_SFX = {'VolMin': 82, 'VolMax': 82, 'DistMin': 125, 'DistMaxDry': 600, 'DistMaxWet': 900, 'PitchMin': 0, 'PitchMax': 0,
               'StartDelay': 0, 'Looping': 'nonlooping'}
BO7_MACHINE = {'enh_bo7_vulture_lp': ('c3159cfdda802b20', MACHINE_LOOP), 'enh_bo7_elemental_lp': ('e9c74f58591bb699', MACHINE_LOOP),
               'enh_bo7_vulture_power_on': ('f81ab908092afa37', MACHINE_SFX),
               'enh_bo7_elemental_power_on': ('955339caf75f06b4', MACHINE_SFX),
               'enh_bo7_vulture_purchase': ('ae462776c2a8a896', MACHINE_SFX), 'enh_bo7_perk_purchase': ('88d79acd3e119b25', MACHINE_SFX),
               'enh_bo7_vulture_attack_1': ('17f6f15b81adabe9', MACHINE_SFX), 'enh_bo7_vulture_attack_2': ('6096ab3ffbe987c6', MACHINE_SFX),
               'enh_bo7_vulture_attack_3': ('304d392a2363bcbb', MACHINE_SFX)}
# BO3's gum machine (build_bo3_gum.py): BO3's alias, its volume, near / far distances
BO3_GUM = {'activate': ('zmb_bgb_machine_activate', 76, (225, 500, 625)), 'open': ('zmb_bgb_lionhead_leave_open', 78, (125, 425, 475)),
           'close': ('zmb_bgb_lionhead_leave_close', 78, (125, 425, 475)), 'take': ('zmb_bgb_lionhead_take', 78, (125, 425, 475)),
           'ready': ('zmb_bgb_machine_light_ready', 78, (150, 450, 500)), 'click': ('zmb_bgb_machine_light_click', 68, (50, 300, 325)),
           'roar': ('zmb_bgb_lionhead_roar', 82, (225, 500, 625))}
# the crackles of the sparks about the flying gumballs (BO3's fx_bgb_machine_flying_elec plays them), one of them each time
BO3_GUM_ELEC = ('dst_electronics_elc_sm', 4, dict(VolMin=74, VolMax=78, PitchMin=-50, PitchMax=50, RandomizeType='pitch',
                                                  DistMin=75, DistMaxDry=375, DistMaxWet=500))
# taking an elixir (build_elixir_take.py): the grab off the game's drink sounds (left hand, right hand, as others hear it),
# its gulping after the seconds here cut off
ELIXIR = os.path.join(HERE, 'stock', 'elixir', 'sounds')
ELIXIR_TAKE = {'enh_elixir_take': ('29b9e88ea95c2c04', 0.62), 'enh_elixir_take_ri': ('515923320741de53', 0.88),
               'enh_elixir_take_npc': ('9d3038f27f9a39d', 0.62)}
ELIXIR_FADE = 0.08
JINGLE_BASE = os.path.join(HERE, 'stock', 'sounds', 'zmb_cha_ching.json')
PEAK_DB = -1.0
INTRO = {'bpm': 120, 'meter': 4, 'loopNumber': 1, 'loopStartOffset': 0, 'stopFadeBeats': 4}
BOSS_LOOP = {'looping': True, 'assetType': 1, 'bpm': 120, 'meter': 4, 'loopNumber': 1, 'stopFadeBeats': 2}
JINGLE = {'VolMin': 79, 'VolMax': 79, 'DistMin': 125, 'DistMaxDry': 500, 'DistMaxWet': 750, 'PitchMin': -50,
          'PitchMax': 50, 'RandomizeType': 'pitch', 'StartDelay': 0, 'Looping': 'nonlooping'}


def jingle(name, path, own=JINGLE, storage='loaded'):
    base = json.load(open(JINGLE_BASE))
    settings = dict(base['settings'], **own)
    for key in ('Duck', 'Secondary'):
        settings.pop(key, None)
    return {'name': name, 'type': 'zm_copy', 'Storage': storage, 'cullDistance': max(base['cullDistance'], own['DistMaxWet']),
            'spatial': True, 'variants': [dict(settings, file=rel(path))]}


def bo7_wav(h):
    """a BO7 sound (Saluki's sound_<hash>.flac) as a mono 48 kHz WAV"""
    tail = '%x.flac' % (int(h, 16) & 0x0FFFFFFFFFFFFFFF)
    src = [f for f in os.listdir(BO7_SOUNDS) if f.endswith(tail)]
    if not src:
        raise SystemExit('enh sounds: no BO7 sound ' + h)
    return mono_wav(os.path.join(BO7_SOUNDS, src[0]), os.path.join(WORK, 'bo7_%s_mono.wav' % h))


def hb21_wav(stem):
    """a sound of Harry's perks pack (BO2's) as a mono 48 kHz WAV"""
    return mono_wav(os.path.join(HB21_SOUNDS, stem + '.wav'), os.path.join(WORK, 'hb21_%s_mono.wav' % stem))


def mono_wav(src, out):
    if os.path.isfile(out) and os.path.getmtime(out) >= os.path.getmtime(src):
        return out
    import av
    c = av.open(src)
    rs = av.AudioResampler(format='s16', layout='mono', rate=48000)
    data = bytearray()
    for frame in c.decode(audio=0):
        for f in rs.resample(frame):
            data += bytes(f.planes[0])[:f.samples * 2]
    for f in rs.resample(None):
        data += bytes(f.planes[0])[:f.samples * 2]
    c.close()
    os.makedirs(WORK, exist_ok=True)
    with wave.open(out, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(48000)
        w.writeframes(bytes(data))
    return out


def wav_of(stem, mono=False):
    out = os.path.join(WORK, stem + ('_mono' if mono else '') + '.wav')
    src = os.path.join(MP3, stem + '.mp3')
    if not os.path.isfile(src):
        return None
    if os.path.isfile(out) and os.path.getmtime(out) >= os.path.getmtime(src):
        return out
    import av
    c = av.open(src)
    s = c.streams.audio[0]
    channels = 1 if mono else min(2, s.channels)
    rs = av.AudioResampler(format='s16', layout='stereo' if channels == 2 else 'mono', rate=48000)
    data = bytearray()
    for frame in c.decode(s):
        for f in rs.resample(frame):
            data += bytes(f.planes[0])[:f.samples * 2 * channels]
    for f in rs.resample(None):
        data += bytes(f.planes[0])[:f.samples * 2 * channels]
    c.close()
    os.makedirs(WORK, exist_ok=True)
    with wave.open(out, 'wb') as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(48000)
        w.writeframes(bytes(data))
    return out


def loud_wav(stem):
    src = wav_of(stem)
    if not src:
        return None
    out = os.path.join(WORK, stem + '_loud.wav')
    if os.path.isfile(out) and os.path.getmtime(out) >= os.path.getmtime(src):
        return out
    import numpy as np
    with wave.open(src) as w:
        params = w.getparams()
        data = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64)
    peak = np.abs(data).max() / 32768.0
    gain = min(10 ** (PEAK_DB / 20) / max(peak, 1e-6), 10 ** (12 / 20))
    data = np.clip(np.round(data * max(gain, 1.0)), -32768, 32767).astype(np.int16)
    with wave.open(out, 'wb') as w:
        w.setparams(params)
        w.writeframes(data.tobytes())
    return out


def bo3_flac(bank, alias, k=0):
    out = os.path.join(WORK, alias + ('_%d' % k if k else '') + '.flac')
    if os.path.isfile(out):
        return out
    v = bank.alias(alias)
    if not v:
        raise SystemExit('enh sounds: no BO3 alias ' + alias)
    data = bank.audio(v[k]['id'])
    os.makedirs(WORK, exist_ok=True)
    with open(out, 'wb') as f:
        f.write(data)
    return out


def rel(path):
    return os.path.relpath(path, SOUNDS).replace('\\', '/')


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


def cut_wav(src, out, seconds):
    """the start of a sound, its end faded"""
    import av
    import numpy as np
    c = av.open(src)
    channels = c.streams.audio[0].channels
    rs = av.AudioResampler(format='s16', layout='stereo' if channels == 2 else 'mono', rate=48000)
    data = bytearray()
    for frame in c.decode(audio=0):
        for f in rs.resample(frame):
            data += bytes(f.planes[0])[:f.samples * 2 * channels]
    for f in rs.resample(None):
        data += bytes(f.planes[0])[:f.samples * 2 * channels]
    c.close()
    a = np.frombuffer(bytes(data), dtype=np.int16).reshape(-1, channels).astype(np.float64)[:int(seconds * 48000)]
    n = int(ELIXIR_FADE * 48000)
    a[-n:] *= np.linspace(1, 0, n)[:, None]
    os.makedirs(WORK, exist_ok=True)
    with wave.open(out, 'wb') as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(48000)
        w.writeframes(np.rint(a).astype(np.int16).tobytes())
    return out


def take_sounds():
    stock = json.load(open(os.path.join(ELIXIR, 'settings.json')))
    out = []
    for name, (h, seconds) in ELIXIR_TAKE.items():
        path = cut_wav(os.path.join(ELIXIR, h + '.flac'), os.path.join(WORK, name + '.wav'), seconds)
        s = stock[h]
        settings = {k: v for k, v in s['settings'].items() if k not in ('Duck', 'Secondary')}
        out.append({'name': name, 'type': 'zm_copy', 'Storage': 'loaded', 'cullDistance': s['cullDistance'], 'spatial': s['spatial'],
                    'variants': [dict(settings, file=rel(path))]})
    return out


def gum_sounds(bank3):
    """BO3's gum machine's aliases and the take's, their bgcache rows"""
    aliases, rows = [], []
    for ours, (bo3, vol, (near, dry, wet)) in BO3_GUM.items():
        name = 'enh_bo3_gum_' + ours
        aliases.append(jingle(name, bo3_flac(bank3, bo3), dict(MACHINE_SFX, VolMin=vol, VolMax=vol, DistMin=near, DistMaxDry=dry, DistMaxWet=wet)))
        rows.append('soundalias,' + name)
    bo3, count, own = BO3_GUM_ELEC
    elec = [jingle('enh_bo3_gum_elec_%d' % k, bo3_flac(bank3, bo3, k), dict(MACHINE_SFX, **own)) for k in range(count)]
    for a in elec + take_sounds():
        aliases.append(a)
        rows.append('soundalias,' + a['name'])
    return aliases, rows


def gum_only():
    aliases, rows = gum_sounds(bo3snd.Bank(BO3, BO3_ZONES, BO3_DEC, ACTS))
    bank = json.load(open(BANK))
    ours = {a['name'] for a in aliases}
    bank['aliases'] = [a for a in bank['aliases'] if a['name'] not in ours] + aliases
    old = [r for r in open(BGCACHE).read().split('\n') if r and r not in rows]
    for path, text in ((BANK, json.dumps(bank, indent=1) + '\n'), (BGCACHE, '\n'.join(old + rows) + '\n')):
        with open(path + '.tmp', 'w', newline='\n') as f:
            f.write(text)
        os.replace(path + '.tmp', path)
    print('enh sounds: %d gum machine aliases' % len(aliases))


def main():
    if '--gum' in sys.argv:
        gum_only()
        return
    aliases, rows, missing = [], [], []

    def add(stem, **settings):
        path = wav_of(stem)
        if not path:
            missing.append(stem)
            return
        aliases.append(dict({'name': 'enh_snd_' + stem, 'file': rel(path)}, **settings))

    states = []
    for stem in MUSIC_LOOP:
        path = loud_wav(stem)
        if not path:
            missing.append(stem)
            continue
        alias = 'mus_enh_%s_loop' % stem
        aliases.append({'name': alias, 'file': rel(path), 'type': 'music', 'loop': True, 'Storage': 'streamed'})
        states.append({'name': 'enh_' + stem, 'loops': [dict(BOSS_LOOP, alias=alias)]})
    once = [(stem, 'enh_' + stem) for stem in MUSIC_ONCE] + list(GAME_OVER.items())
    for stem, state in once:
        path = wav_of(stem)
        if not path:
            missing.append(stem)
            continue
        alias = 'mus_%s_intro' % state
        aliases.append({'name': alias, 'file': rel(path), 'type': 'music', 'Storage': 'streamed'})
        rows.append('soundalias,' + alias)
        states.append({'name': state, 'intro': dict(INTRO, alias=alias)})
    for stem in LINES:
        add(stem, type='announcer', Storage='loaded', StartDelay=0)
    for stem in UI:
        add(stem, type='2d', Storage='loaded')

    bank3 = bo3snd.Bank(BO3, BO3_ZONES, BO3_DEC, ACTS)
    for perk, bo3 in BO3_JINGLES.items():
        for kind in ('jingle', 'sting'):
            name = 'enh_mus_perks_%s_%s' % (perk, kind)
            aliases.append(jingle(name, bo3_flac(bank3, 'mus_perks_%s_%s' % (bo3, kind))))
            rows.append('soundalias,' + name)
    for perk, stem in ENH_JINGLES.items():
        path = wav_of(stem, mono=True)
        for kind in ('jingle', 'sting'):
            name = 'enh_mus_perks_%s_%s' % (perk, kind)
            aliases.append(jingle(name, path))
            rows.append('soundalias,' + name)
    for perk, stems in HB21_JINGLES.items():
        for kind, stem in zip(('jingle', 'sting'), stems):
            name = 'enh_mus_perks_%s_%s' % (perk, kind)
            aliases.append(jingle(name, hb21_wav(stem), storage='streamed' if kind == 'jingle' else 'loaded'))
            rows.append('soundalias,' + name)
    for perk, hashes in BO7_JINGLES.items():
        for kind, h in zip(('jingle', 'sting'), hashes):
            name = 'enh_mus_perks_%s_%s' % (perk, kind)
            aliases.append(jingle(name, bo7_wav(h), storage='streamed'))
            rows.append('soundalias,' + name)
    for name, (h, own) in BO7_MACHINE.items():
        aliases.append(jingle(name, bo7_wav(h), own))
        rows.append('soundalias,' + name)

    got, got_rows = gum_sounds(bank3)
    aliases += got
    rows += got_rows

    bank = {'name': 'enh.all', 'templates': 'templates/sound_aliases.json', 'format': 'flac', 'aliases': aliases,
            'music': [{'name': MUSIC_SET, 'states': states}]}
    os.makedirs(os.path.join(SOUNDS, 'templates'), exist_ok=True)
    import shutil
    shutil.copy2(os.path.join(CORE, 'templates', 'sound_aliases.json'), os.path.join(SOUNDS, 'templates', 'sound_aliases.json'))
    with open(BANK, 'w', newline='\n') as f:
        json.dump(bank, f, indent=1)
        f.write('\n')
    with open(BGCACHE, 'w', newline='\n') as f:
        f.write('\n'.join(rows) + '\n')
    zone_block(['sound,sounds/enh_sounds.json', 'bgcache,sounds/enh_sounds_bgcache.csv'])
    print('enh sounds: %d aliases, %d bgcache rows' % (len(aliases), len(rows)))
    if missing:
        print('enh sounds: no mp3 for ' + ', '.join(missing))


if __name__ == '__main__':
    main()
