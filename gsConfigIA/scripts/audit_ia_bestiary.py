# -*- coding: utf-8 -*-
"""IA 图鉴数据的静态自检（不装游戏也能跑）

检查项：
  1. data/ia_bestiary.csv 的字段完整性：名字/资源名唯一、pic ∈ [0,258]、
     grp_ref/desc_ref 形态合法、variants 非空。
  2. game.tra 里 @2511xxxx 引用齐全，且文本与 CSV 的 grp 列一致
     （CSV 的 grp 列是给人看的文案，@ref 指向的那条必须逐字相同）。
  3. lib/ia_bestiary.tph 与 CSV 同步：重新生成一遍逐字节比对。
  4. 已知的两个「与原版表重名」不得出现。

用法：
    C:\\ProgramData\\anaconda3\\python.exe -X utf8 gsConfigIA\\gsConfigIA\\scripts\\audit_ia_bestiary.py [游戏目录]
    给了游戏目录时额外查：每个 resref 是否真的存在、与原版表是否重名。
"""
from __future__ import print_function

import io
import os
import re
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.dirname(HERE)
CSV_PATH = os.path.join(MOD, "data", "ia_bestiary.csv")
TPH_PATH = os.path.join(MOD, "lib", "ia_bestiary.tph")
TRA_PATH = os.path.join(MOD, "lang", "schinese", "game.tra")

PIC_MAX = 258
DROP_NAMES = {"骨魔", "大地精队长"}

errors = []
warns = []


def err(msg):
    errors.append(msg)


def warn(msg):
    warns.append(msg)


def load_tra():
    txt = io.open(TRA_PATH, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r"^@(\d+)\s*=\s*~(.*?)~", txt, re.S | re.M):
        out[int(m.group(1))] = m.group(2)
    return out


def load_csv():
    import csv
    rows = list(csv.DictReader(io.open(CSV_PATH, encoding="utf-8")))
    cols = ["name", "rep_resref", "grp_ref", "grp", "desc_ref", "pic", "variants", "note", "source", "name_ref"]
    if rows and list(rows[0].keys()) != cols:
        err("CSV 列不对：%r" % list(rows[0].keys()))
    return rows


def check_csv(rows, tra):
    names, resrefs = {}, {}
    for i, r in enumerate(rows, 1):
        n = r["name"].strip()
        rr = r["rep_resref"].strip()
        source = r.get("source", "ia_new").strip()
        is_override = source in ("ia_override", "ia_override_skip")
        nr = r.get("name_ref", "").strip()
        if not n or not rr:
            err("第 %d 行名字或 resref 为空" % i)
            continue
        if n in names:
            err("名字重复：%s（第 %d 与 %d 行）" % (n, names[n], i))
        names[n] = i
        if rr.upper() in resrefs:
            warn("代表 resref 重复：%s（%s / 第 %d 行）" % (rr, resrefs[rr.upper()], i))
        resrefs[rr.upper()] = n
        if n in DROP_NAMES:
            err("不该出现的名字（与原版表重名）：%s" % n)

        if nr:
            if is_override:
                err("%s 是 %s，不应设置 name_ref" % (n, source))
            elif not re.match(r"^@25\d{6}$", nr):
                err("%s 的 name_ref 编号不对：%s" % (n, nr))
            elif int(nr[1:]) not in tra:
                err("%s 的 name_ref 在 game.tra 里找不到：%s" % (n, nr))
            elif tra[int(nr[1:])] != n:
                err("%s 的 name_ref 文案与 name 不一致：%r != %r"
                    % (n, tra[int(nr[1:])], n))

        # ia_override / ia_override_skip 行：grp_ref/desc_ref/pic 留空（沿用原版值），跳过校验
        if is_override:
            if r["grp_ref"].strip() or r["desc_ref"].strip() or r["pic"].strip():
                warn("%s 是 %s 但 grp_ref/desc_ref/pic 非空（应留空）" % (n, source))
        else:
            pic = r["pic"].strip()
            if not pic.isdigit() or not (0 <= int(pic) <= PIC_MAX):
                err("%s 的 pic 非法：%r（要求 0..%d）" % (n, pic, PIC_MAX))

            for col in ("grp_ref", "desc_ref"):
                v = r[col].strip()
                if not v:
                    err("%s 的 %s 为空" % (n, col))
                elif v.startswith("@"):
                    if not re.match(r"^@25\d{6}$", v):
                        err("%s 的 %s 编号不在 25xxxxxx 段：%s" % (n, col, v))
                    elif int(v[1:]) not in tra:
                        err("%s 的 %s 在 game.tra 里找不到：%s" % (n, col, v))
                elif v.isdigit():
                    pass
                elif v.startswith("RGB") or v.startswith("RGG"):
                    if not re.match(r"^RG[GB]_[A-Z0-9_]+$", v):
                        err("%s 的 %s 形态可疑：%s" % (n, col, v))
                else:
                    err("%s 的 %s 不是 key/@ref/数字：%s" % (n, col, v))

            # grp 列是文案，@ref 指的那条必须与它逐字相同（人读列不能漂）
            if r["grp_ref"].strip().startswith("@"):
                want = r["grp"].strip()
                got = tra.get(int(r["grp_ref"].strip()[1:]))
                if got is not None and got != want:
                    err("%s 的 grp 文案与 %s 不一致：%r != %r"
                        % (n, r["grp_ref"], want, got))

        if not r["variants"].strip():
            err("%s 没有 variants" % n)
        elif rr.upper() not in [v.upper() for v in r["variants"].split()]:
            warn("%s 的 rep_resref 不在 variants 里（生成时会补进去）" % n)


def check_tph_sync():
    """重新跑一遍生成器到临时文件，比对产物是否与提交的一致。"""
    import tempfile
    gen = os.path.join(HERE, "gen_ia_bestiary_tph.py")
    ns = {"__name__": "not_main", "__file__": gen}
    exec(compile(io.open(gen, encoding="utf-8").read(), gen, "exec"), ns)
    fd, tmp = tempfile.mkstemp(suffix=".tph")
    os.close(fd)
    ns["OUT_PATH"] = tmp
    try:
        ns["main"]()
        # 只比内容：.gitattributes 会把工作区的 .tph 检出成 CRLF，生成器写的是 LF
        norm = lambda s: s.replace("\r\n", "\n")
        if norm(io.open(tmp, encoding="utf-8").read()) != norm(io.open(TPH_PATH, encoding="utf-8").read()):
            err("lib/ia_bestiary.tph 与 CSV 不同步，请重跑 scripts/gen_ia_bestiary_tph.py")
    finally:
        os.unlink(tmp)


def check_game(game):
    """有游戏目录时：resref 是否存在、与原版/追加条目是否撞显示名。"""
    ov = os.path.join(game, "override")
    langroot = os.path.join(game, "lang")
    tlk_path = None
    langs = os.listdir(langroot) if os.path.isdir(langroot) else []
    order = [l for l in ("zh_CN", "en_US") if l in langs] + [l for l in langs if l not in ("zh_CN", "en_US")]
    for lang in order:
        p = os.path.join(langroot, lang, "dialog.tlk")
        if os.path.exists(p):
            tlk_path = p
            break
    if not os.path.exists(os.path.join(ov, "M_RGBST1.lua")):
        warn("这个游戏目录里没有 override/M_RGBST1.lua（没装 InfinityUI？），跳过重名检查")
        return
    data = open(tlk_path, "rb").read()
    cnt = struct.unpack_from("<I", data, 0x0A)[0]
    sbase = struct.unpack_from("<I", data, 0x0E)[0]

    def fetch(s):
        if s >= cnt:
            return "<oob>"
        so = struct.unpack_from("<I", data, 18 + s * 26 + 0x12)[0]
        sl = struct.unpack_from("<I", data, 18 + s * 26 + 0x16)[0]
        return data[sbase + so:sbase + so + sl].split(b"\x00")[0].decode("utf-8", "replace")

    lua = io.open(os.path.join(ov, "M_RGBST1.lua"), encoding="utf-8", errors="replace").read()
    # 只取原版段（-- GSIA-BEGIN 之前），且只取 rgBeasts2（BG2EE 用表，不含 rgBeasts1）
    orig_lua = lua.split("-- GSIA-BEGIN", 1)[0]
    m2 = re.search(r"rgBeasts2\s*=\s*\{(.*?)\n\}", orig_lua, re.S)
    seg2 = m2.group(1) if m2 else orig_lua
    vanilla = set()
    for m in re.finditer(r"\{name=(\d+)", seg2):
        vanilla.add(fetch(int(m.group(1))))

    have = {}
    for f in os.listdir(ov):
        if f.lower().endswith(".cre"):
            have[f[:-4].upper()] = f

    def cre_name(resref):
        fn = have.get(resref.upper())
        if not fn:
            return None
        head = open(os.path.join(ov, fn), "rb").read(12)
        if len(head) < 12:
            return None
        return fetch(struct.unpack_from("<I", head, 8)[0])

    rows = load_csv()
    tra = load_tra()

    def expected_name(r):
        nr = r.get("name_ref", "").strip()
        if nr and nr.startswith("@") and nr[1:].isdigit():
            txt = tra.get(int(nr[1:]))
            if txt is not None:
                return txt
        return cre_name(r["rep_resref"])

    q6_missing = [r["name"] for r in rows
                  if r.get("source", "").strip() == "qin06mc"
                  and r["rep_resref"].upper() not in have]
    missing = [r["rep_resref"] for r in rows
               if r.get("source", "").strip() != "qin06mc"
               and r["rep_resref"].upper() not in have]
    if q6_missing:
        # qin06mc 是可选前置，没装时生成物里的 FILE_EXISTS_IN_GAME 守卫会跳过，不算错
        warn("qin06mc 未安装/未覆盖：%d 条会被安装期守卫跳过（%s）"
             % (len(q6_missing), ", ".join(q6_missing)))
    if missing:
        # 只报代表 resref；变体缺失是允许的（生成时会 FILE_EXISTS_IN_GAME 跳过）
        err("代表 resref 不在 override：%s" % ", ".join(missing))

    # 追加新行（ia_new / qin06mc）的显示名：不能与原版重名，彼此也不能撞名
    new_names = {}
    for r in rows:
        source = r.get("source", "ia_new").strip()
        if source not in ("ia_new", "qin06mc"):
            continue
        nm = expected_name(r)
        if nm is None:
            continue  # qin06mc 缺失或上面已报 missing
        if nm in vanilla:
            err("ia_new 与原版 rgBeasts2 重名：%s（%s）" % (r["name"], nm))
        if nm in new_names:
            err("追加条目撞显示名：%s（%s 与 %s）" % (nm, new_names[nm], r["rep_resref"]))
        else:
            new_names[nm] = r["rep_resref"]

    # ia_override 必须能找到原版同名行、且不能和 ia_new 撞显示名
    for r in rows:
        source = r.get("source", "ia_new").strip()
        if source not in ("ia_override", "ia_override_skip"):
            continue
        nm = expected_name(r)
        if nm is None:
            continue
        collision = nm in new_names
        if source == "ia_override":
            if nm not in vanilla:
                err("ia_override 在原版 rgBeasts2 找不到同名条目：%s（%s）" % (r["rep_resref"], nm))
            if collision:
                err("ia_override 与 ia_new 撞显示名，应改 ia_override_skip：%s（%s）" % (r["rep_resref"], nm))
        else:
            if not collision:
                warn("ia_override_skip 但当前不与任何 ia_new 撞显示名：%s（%s）" % (r["rep_resref"], nm))


def main():
    tra = load_tra()
    rows = load_csv()
    check_csv(rows, tra)
    check_tph_sync()
    if len(sys.argv) > 1:
        check_game(sys.argv[1])

    for w in warns:
        print("WARN  " + w)
    for e in errors:
        print("ERROR " + e)
    print("rows=%d errors=%d warns=%d" % (len(rows), len(errors), len(warns)))
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()