"""
BO7's Directed Mode HUD for Enh's directed mode (Lua/In-Game Side/Gamemodes/DirectedMode.Lua, Objectives/Objectives.Lua):
the quest tracker (zmquesttrackingwidget), its splash (zmquesttrackingsplashwidget), the objective marker icon, the
quest sounds (SOUND_SETS.rbzIngame objectiveStart / Update / Complete / Fail) from Saluki's exports, BO7's UI font.

    python build_bo7_directed.py    writes images/bo7_directed/enh_bo7dm_*.png, sounds/bo7_directed/*.wav, the four
                                    enh_bo7dm_obj_* aliases in sounds/enh_sounds.json and the "// bo7 directed hud:
                                    begin/end" block of enh_ff.zone
"""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ENH = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from build_alt_huds import clean  # noqa: E402

BO7 = r'C:\Users\yesma\Desktop\bo7 ports\new tools\Cordycep-2.9.3.0\exported_files\bo7'
IMAGES = os.path.join(BO7, 'images')
SOUNDS = os.path.join(BO7, 'sounds')
OUT = os.path.join(ENH, 'images', 'bo7_directed')
SND_OUT = os.path.join(ENH, 'sounds', 'bo7_directed')
BANK = os.path.join(ENH, 'sounds', 'enh_sounds.json')
ZONE = os.path.join(ENH, 'enh_ff.zone')
BEGIN = '// bo7 directed hud: begin'
END = '// bo7 directed hud: end'

# our name (enh_bo7dm_<key>): BO7's image, the largest side kept (about twice its size on a 1080p screen)
PICS = {
    'quest_backer': ('image_1ef66ecf0e15a411', 640),  # sat_ui_hud_zm_quest_tracker_desc
    'quest_header': ('image_7dfe1667e2709c95', 960),  # sat_ui_hud_zm_quest_tracker_header
    'quest_crescent': ('image_7c05109bf7916322', 172),
    'quest_icon': ('sat_ui_hud_zm_quest_icon', 160),
    'quest_frame': ('sat_ui_hud_zm_quest_frame', 160),
    'quest_frame_fail': ('sat_ui_hud_zm_quest_frame_fail', 160),
    'icon_objective': ('sat_ui_hud_zm_quest_icon_objective', 160),
    'icon_update': ('sat_ui_hud_zm_quest_icon_objective_update', 160),
    'icon_checkmark': ('sat_ui_hud_zm_quest_icon_checkmark', 160),
    'icon_fail': ('sat_ui_hud_zm_quest_icon_fail', 160),
    'progress_fill': ('sat_ui_hud_zm_quest_progress_fill', 768),
    'splash_backer': ('ui_sat_hud_splash_objective_main_backer', 640),
    'splash_border': ('ui_sat_hud_splash_objective_main_border', 640),
    'splash_glow': ('ui_sat_hud_splash_objective_main_backer_glow', 480),
    'obj': ('ui_icon_zm_objective', 128),
    'obj_outer': ('ui_icon_zm_objective_outer_diamond', 128),
}
# the blur mask (sat_ui_hud_zm_quest_tracker_mask, white where BO7 blurs the scene): BO4 has no blur, so a black shade
MASK = ('image_7c3c3f17ac8880f8', 320)

# BO7's fonts (Saluki exports none: font files read out of Cordycep's memory with BO7's eng_code_post_gfx loaded):
# primary_bold_sat / primary_black_sat = Hyperspace Race Bold / Heavy
FONT_DIR = r'C:\Users\yesma\Desktop\bo7 ports\fonts'
FONTS = {'enh_bo7_hyperspace_bold': 'Hyperspace_Race_Bold', 'enh_bo7_hyperspace_heavy': 'Hyperspace_Race_Heavy'}

# alias: BO7's sound (Saluki's sound_<hash & 0x7FFF...>), the splash it plays on (ZMQUEST tracker status)
SOUND = {
    'enh_bo7dm_obj_start': 'c596449811473855',
    'enh_bo7dm_obj_update': 'cc42764a4c23fe80',
    'enh_bo7dm_obj_complete': 'd02c4341db1f2aba',
    'enh_bo7dm_obj_fail': 'ce93c4191a2dee0d',
}


def fit(im, side):
    from PIL import Image
    if max(im.size) <= side:
        return im
    scale = side / max(im.size)
    return im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)


def images(lines):
    from PIL import Image
    os.makedirs(OUT, exist_ok=True)
    for key, (name, side) in PICS.items():
        im = Image.open(os.path.join(IMAGES, name + '.png')).convert('RGBA')
        fit(clean(im), side).save(os.path.join(OUT, 'enh_bo7dm_%s.png' % key))
        lines.append('image,bo7_directed/enh_bo7dm_%s.png,rgba' % key)
    name, side = MASK
    lum = Image.open(os.path.join(IMAGES, name + '.png')).convert('L')
    shade = Image.new('RGBA', lum.size, (0, 0, 0, 0))
    shade.putalpha(lum)
    fit(shade, side).save(os.path.join(OUT, 'enh_bo7dm_quest_shade.png'))
    lines.append('image,bo7_directed/enh_bo7dm_quest_shade.png,rgba')


def fonts(lines):
    for key, name in FONTS.items():
        src = [f for f in os.listdir(FONT_DIR) if name in f]
        if not src:
            raise SystemExit('bo7 directed: no font ' + name)
        ext = os.path.splitext(src[0])[1]
        shutil.copy2(os.path.join(FONT_DIR, src[0]), os.path.join(ENH, 'fonts', key + ext))
        lines.append('ttf,fonts/%s%s' % (key, ext))


def sounds():
    os.makedirs(SND_OUT, exist_ok=True)
    aliases = []
    for alias, h in SOUND.items():
        src = os.path.join(SOUNDS, 'sound_%x.wav' % (int(h, 16) & 0x7FFFFFFFFFFFFFFF))
        if not os.path.isfile(src):
            raise SystemExit('bo7 directed: no BO7 sound ' + h)
        dst = os.path.join(SND_OUT, alias + '.wav')
        shutil.copy2(src, dst)
        # (the 2d preset is a menu click on bus_ui, too quiet in game: the announcer's 2D voice bus, no start delay; 100 dB was
        # very loud, 90)
        aliases.append({'name': alias, 'file': 'bo7_directed/%s.wav' % alias, 'type': 'announcer', 'Storage': 'loaded',
                        'StartDelay': 0, 'VolMin': 90, 'VolMax': 90})
    bank = json.load(open(BANK))
    ours = {a['name'] for a in aliases}
    bank['aliases'] = [a for a in bank['aliases'] if a['name'] not in ours] + aliases
    with open(BANK + '.tmp', 'w', newline='\n') as f:
        json.dump(bank, f, indent=1)
        f.write('\n')
    os.replace(BANK + '.tmp', BANK)
    return len(aliases)


def zone_block(lines):
    with open(ZONE, newline='') as f:
        text = f.read()
    eol = '\r\n' if '\r\n' in text else '\n'
    block = eol.join([BEGIN] + lines + [END])
    if BEGIN in text:
        head, rest = text.split(BEGIN, 1)
        text = head + block + rest.split(END, 1)[1]
    else:
        text = text.rstrip('\r\n') + eol + eol + block + eol
    with open(ZONE + '.tmp', 'w', newline='') as f:
        f.write(text)
    os.replace(ZONE + '.tmp', ZONE)


def main():
    lines = []
    images(lines)
    fonts(lines)
    n = sounds()
    zone_block(lines)
    print('bo7 directed: %d images, %d sounds' % (len(lines), n))


if __name__ == '__main__':
    main()
