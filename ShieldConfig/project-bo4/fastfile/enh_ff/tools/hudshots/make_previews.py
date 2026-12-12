"""
The HUD menu's previews from run_hudshots.ps1's screenshots: one shot per style (its <style>_<shot>.png, "base" by default)
as images/hud_previews/source/<style>.png at 1280x720, and a sheet of every shot to look over.

    python -P make_previews.py <shots folder> [--shot base|points|maxammo|round] [--only bo2,iw] [--sheet-only]

Then: python -P ../build_alt_huds.py (the enh_hudpreview_* images) and link enh.ff (acts fastfilelinker enh_ff.zone).
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'images', 'hud_previews', 'source')
STYLES = ['bo4', 'enh', 'bo3', 'bo2', 'iw']
SHOTS = ['base', 'points', 'maxammo', 'round']


def sheet(folder, out):
    """every shot, a row per style, a column per shot"""
    from PIL import Image, ImageDraw
    w, h, label = 480, 270, 18
    im = Image.new('RGB', (w * len(SHOTS), (h + label) * len(STYLES)), (24, 24, 24))
    draw = ImageDraw.Draw(im)
    for row, style in enumerate(STYLES):
        for col, shot in enumerate(SHOTS):
            x, y = col * w, row * (h + label)
            draw.text((x + 4, y + 3), '%s_%s' % (style, shot), fill=(255, 220, 90))
            path = os.path.join(folder, '%s_%s.png' % (style, shot))
            if os.path.exists(path):
                im.paste(Image.open(path).convert('RGB').resize((w, h), Image.LANCZOS), (x, y + label))
            else:
                draw.text((x + 8, y + label + 8), 'missing', fill=(200, 80, 80))
    im.save(out)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('folder')
    ap.add_argument('--shot', default='base', choices=SHOTS)
    ap.add_argument('--only', default='')
    ap.add_argument('--sheet-only', action='store_true')
    args = ap.parse_args()
    from PIL import Image

    print('sheet:', sheet(args.folder, os.path.join(args.folder, 'sheet.png')))
    if args.sheet_only:
        return
    styles = [s for s in args.only.split(',') if s] or STYLES
    for style in styles:
        if style not in STYLES:
            sys.exit('unknown style %s' % style)
        path = os.path.join(args.folder, '%s_%s.png' % (style, args.shot))
        if not os.path.exists(path):
            print('  no %s: %s keeps its picture' % (os.path.basename(path), style))
            continue
        im = Image.open(path).convert('RGB')
        # (16:9 from the middle if the game ran at another shape)
        tw = min(im.width, round(im.height * 16 / 9))
        th = min(im.height, round(tw * 9 / 16))
        left, top = (im.width - tw) // 2, (im.height - th) // 2
        im = im.crop((left, top, left + tw, top + th)).resize((1280, 720), Image.LANCZOS)
        out = os.path.join(SOURCE, style + '.png')
        im.save(out)
        print('  %s <- %s' % (out, os.path.basename(path)))
    print('next: python -P %s, then link enh.ff' % os.path.join(os.path.dirname(HERE), 'build_alt_huds.py'))


if __name__ == '__main__':
    main()
