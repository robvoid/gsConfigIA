# -*- coding: utf-8 -*-
"""扫描出「InfinityUI 原版图鉴里有、但 IA 改了 CRE 数据」的生物，输出 ia_override CSV 行。

原理：
  1) InfinityUI 原版图鉴 override/M_RGBST1.lua 里每条都有 cre='XXXX' 字段（表内数据，
     运行期不读，但 resref 是真的），据此得到原版图鉴覆盖的全部 CRE。
  2) IA 改数据的方式是把改过的 CRE 拷进 override（IA 自建怪一律 S! 前缀）。
     所以「override 里的非 S! CRE」∩「原版图鉴 CRE」≈ IA 改过数据的原版图鉴生物。
  3) 输出 CSV 行：name=CRE、rep_resref=CRE、grp/desc/pic 留空、note/source=ia_override。
     留空是有意的——生成器对 ia_override 不写这三列，而是在原版同名行上原地更新数值，
     分类/描述/图帧沿用 InfinityUI 原版（详见 docs/architecture.md 的「条目来源」一节）。
     只扫 rgBeasts2（BG2EE 实际用的表），不把 rgBeasts1（IWD 表）里的同名条目算进来。

用法（两个路径按本机实际给，脚本内不写死任何机器路径）：
    python gsConfigIA/scripts/find_ia_override.py \
        --infinityui <InfinityUI 安装或源码目录> \
        --game <装了 InfinityUI + IA 的游戏目录>

  --infinityui 接受 InfinityUI 根目录、infinity_ui 目录或 M_RGBST1.lua 本身，脚本自己找。
  --game 需要含 override/。
"""
from __future__ import print_function

import argparse
import io
import os
import re
import sys


def locate_rgbst1(path):
    """把 --infinityui 给的目录/文件解析成 M_RGBST1.lua 的路径。"""
    if os.path.isfile(path) and path.lower().endswith("m_rgbst1.lua"):
        return path
    for root, dirs, files in os.walk(path):
        for f in files:
            if f.lower() == "m_rgbst1.lua":
                return os.path.join(root, f)
    sys.exit("在 %s 下找不到 M_RGBST1.lua" % path)


def bestiary_cres(lua_path):
    """从图鉴 Lua 的 rgBeasts2 表抽 cre='XXXX' 里的 resref。"""
    txt = io.open(lua_path, encoding="utf-8", errors="replace").read()
    m = re.search(r"rgBeasts2\s*=\s*\{(.*?)\n\}", txt, re.S)
    seg = m.group(1) if m else txt
    return set(x.group(1).upper() for x in re.finditer(r"cre\s*=\s*['\"]([A-Za-z0-9_]+)['\"]", seg))


def ia_vanilla_cres(game_dir):
    """override 里非 S! 前缀的 CRE（= IA 改过数据的原版怪）。"""
    ov = os.path.join(game_dir, "override")
    if not os.path.isdir(ov):
        sys.exit("%s 下没有 override/，--game 指错了？" % game_dir)
    out = set()
    for f in os.listdir(ov):
        fu = f.upper()
        if fu.endswith(".CRE") and not fu.startswith("S!"):
            out.add(fu[:-4])
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--infinityui", required=True, help="InfinityUI 目录或 M_RGBST1.lua 路径")
    ap.add_argument("--game", required=True, help="装了 InfinityUI + IA 的游戏目录")
    ap.add_argument("--write", metavar="CSV", help="把结果追加进该 CSV（默认只打印到 stdout）")
    args = ap.parse_args()

    ui = bestiary_cres(locate_rgbst1(args.infinityui))
    ia = ia_vanilla_cres(args.game)
    overlap = sorted(ui & ia)

    print("# InfinityUI 原版图鉴 CRE: %d；IA override 非 S! CRE: %d；交集(ia_override): %d"
          % (len(ui), len(ia), len(overlap)), file=sys.stderr)

    lines = ["name,rep_resref,grp_ref,grp,desc_ref,pic,variants,note,source"]
    for cre in overlap:
        lines.append("%s,%s,,,,,%s,ia_override,ia_override" % (cre, cre, cre))
    text = "\n".join(lines) + "\n"

    if args.write:
        with io.open(args.write, "a", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print("已追加 %d 行到 %s" % (len(overlap), args.write), file=sys.stderr)
    else:
        print(text)


if __name__ == "__main__":
    main()
