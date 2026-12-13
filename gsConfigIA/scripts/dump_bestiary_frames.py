# -*- coding: utf-8 -*-
"""把 InfinityUI 图鉴的插图图集 RGDBST2.BAM 解码成 PNG，方便核对 pic 帧号画的是什么。

图鉴条目里的 pic 是共享图集 override/RGDBST2.BAM 的帧号（BG2EE 下 259 帧，0–258）。
这个脚本把每帧解码出来：PVRZ = 4 字节长度 + zlib 压缩的 PVR v3，桌面版是 DXT5（BC3）。

用法：
    C:\\ProgramData\\anaconda3\\python.exe -X utf8 gsConfigIA\\scripts\\dump_bestiary_frames.py <游戏目录> [输出目录]
    -> 输出目录/f000.png … f258.png，以及 sheet_0.png …（带帧号的对照表，8 列）

只想看某几帧：给第三个参数，逗号分隔，如 "76,78,80,134"。
"""
from __future__ import print_function

import os
import struct
import sys
import zlib

from PIL import Image, ImageDraw


def dxt5_decode(data, w, h):
    bw, bh = (w + 3) // 4, (h + 3) // 4
    rows = [bytearray(w * 4) for _ in range(h)]
    off = 0
    for by in range(bh):
        for bx in range(bw):
            a0, a1 = data[off], data[off + 1]
            abits = int.from_bytes(data[off + 2:off + 8], "little")
            off += 8
            if a0 > a1:
                alphas = [a0, a1] + [((7 - i) * a0 + i * a1) // 7 for i in range(1, 7)]
            else:
                alphas = [a0, a1] + [((5 - i) * a0 + i * a1) // 5 for i in range(1, 5)] + [0, 255]
            c0, c1, bits = struct.unpack_from("<HHI", data, off)
            off += 8
            r0, g0, b0 = (c0 >> 11) & 31, (c0 >> 5) & 63, c0 & 31
            r1, g1, b1 = (c1 >> 11) & 31, (c1 >> 5) & 63, c1 & 31
            p0 = (r0 << 3 | r0 >> 2, g0 << 2 | g0 >> 4, b0 << 3 | b0 >> 2)
            p1 = (r1 << 3 | r1 >> 2, g1 << 2 | g1 >> 4, b1 << 3 | b1 >> 2)
            p2 = ((2 * p0[0] + p1[0]) // 3, (2 * p0[1] + p1[1]) // 3, (2 * p0[2] + p1[2]) // 3)
            p3 = ((p0[0] + 2 * p1[0]) // 3, (p0[1] + 2 * p1[1]) // 3, (p0[2] + 2 * p1[2]) // 3)
            cols = (p0, p1, p2, p3)
            for y in range(4):
                Y = by * 4 + y
                if Y >= h:
                    continue
                base = bx * 16
                seg = bytearray()
                for x in range(4):
                    if bx * 4 + x >= w:
                        continue
                    r, g, b = cols[(bits >> (2 * (y * 4 + x))) & 3]
                    seg += bytes((r, g, b, alphas[(abits >> (3 * (y * 4 + x))) & 7]))
                rows[Y][base:base + len(seg)] = seg
    return Image.frombytes("RGBA", (w, h), b"".join(bytes(r) for r in rows))


def page_image(override, page, cache):
    if page not in cache:
        raw = open(os.path.join(override, "MOS%04d.PVRZ" % page), "rb").read()
        body = zlib.decompress(raw[4:])
        if struct.unpack_from("<I", body, 0)[0] != 0x03525650:
            raise RuntimeError("MOS%04d.PVRZ 不是 PVR v3" % page)
        h, w = struct.unpack_from("<II", body, 0x18)
        cache[page] = dxt5_decode(body[52:], w, h)
    return cache[page]


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    game = sys.argv[1]
    outdir = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.getcwd(), "bestiary_frames")
    only = None
    for a in sys.argv[2:]:
        if "," in a:
            only = [int(x) for x in a.split(",") if x.strip()]
    override = os.path.join(game, "override")
    bam = os.path.join(override, "RGDBST2.bam")
    if not os.path.exists(bam):
        raise SystemExit("找不到 %s（没装 InfinityUI？）" % bam)
    os.makedirs(outdir, exist_ok=True)

    d = open(bam, "rb").read()
    frames, cycles, blocks = struct.unpack_from("<III", d, 8)
    feo, ceo, dbo = struct.unpack_from("<III", d, 0x14)
    cache = {}
    todo = only if only else range(frames)
    made = []
    for f in todo:
        if not 0 <= f < frames:
            print("跳过越界帧", f)
            continue
        fw, fh, cx, cy, sbi, cnt = struct.unpack_from("<HHhhHH", d, feo + f * 12)
        canvas = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        for k in range(sbi, sbi + cnt):
            page, sx, sy, bw, bh, tx, ty = struct.unpack_from("<IIIIIII", d, dbo + k * 28)
            canvas.paste(page_image(override, page, cache).crop((sx, sy, sx + bw, sy + bh)), (tx, ty))
        p = os.path.join(outdir, "f%03d.png" % f)
        canvas.save(p)
        made.append(f)
        print("帧 %d -> %s" % (f, p))

    if only:
        return 0

    per, sc, cols = 65, 0.20, 8
    for s in range(0, frames, per):
        idx = list(range(s, min(s + per, frames)))
        tw, th = int(560 * sc), int(840 * sc)
        rows = (len(idx) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * (tw + 4), rows * (th + 18)), (15, 15, 15))
        dr = ImageDraw.Draw(sheet)
        for i, f in enumerate(idx):
            im = Image.open(os.path.join(outdir, "f%03d.png" % f))
            bg = Image.new("RGBA", im.size, (55, 55, 65, 255))
            bg.alpha_composite(im)
            x, y = (i % cols) * (tw + 4), (i // cols) * (th + 18)
            sheet.paste(bg.convert("RGB").resize((tw, th), Image.LANCZOS), (x + 2, y + 15))
            dr.text((x + 3, y + 2), str(f), fill=(255, 255, 0))
        sp = os.path.join(outdir, "sheet_%d.png" % (s // per))
        sheet.save(sp)
        print("对照表 -> %s" % sp)
    return 0


if __name__ == "__main__":
    sys.exit(main())
