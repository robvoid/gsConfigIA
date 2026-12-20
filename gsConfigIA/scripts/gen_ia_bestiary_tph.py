# -*- coding: utf-8 -*-
"""data/ia_bestiary.csv -> lib/ia_bestiary.tph

生成物的唯一用途：安装期从 CRE 读名字与数值，往 override/M_RGBST1.lua 末尾
追加 GSIA 块：`ia_new` / `qin06mc` 追加 `table.insert(rgBeasts2, {...})`，
`ia_override` 不再追加同名行，而是原地更新原版表里已有那条的数值字段。
所有 strref 与数值都在安装期读，表里只有资源名、分类/描述引用与图帧号。
CSV 的 `name_ref` 非空时（S! 变体拆条 / qin06mc 独立条目），还会把对应 CRE
的 name strref（0x08）改成 TRA 里的新显示名，让击杀日志落到独立词条上。

用法（本机，改完 CSV 后跑一次，产物提交）：
    C:\\ProgramData\\anaconda3\\python.exe -X utf8 gsConfigIA\\gsConfigIA\\scripts\\gen_ia_bestiary_tph.py
"""
from __future__ import print_function

import csv
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MOD = os.path.dirname(HERE)
CSV_PATH = os.path.join(MOD, "data", "ia_bestiary.csv")
OUT_PATH = os.path.join(MOD, "lib", "ia_bestiary.tph")

TRA_VAR = "gsia_t%s"        # @25110002 -> gsia_t25110002
NAME_VAR = "gsia_n%s"       # @25110119 -> gsia_n25110119（显示名改名用）

HEAD = u"""// ============================================================================
// IA 怪物图鉴数据（自动生成，勿手改）
// ----------------------------------------------------------------------------
// 源：data/ia_bestiary.csv          生成器：scripts/gen_ia_bestiary_tph.py
// 由 components/base/e_bestiary.tpa 调用，往 override/M_RGBST1.lua 追加 GSIA 块
// （BG2EE 下 UI.MENU 选的就是 rgBeasts2）：
//   - ia_new / qin06mc：`table.insert(rgBeasts2, {...})` 追加新行；
//   - ia_override：原地更新原版表里已存在的同名行，不再追加重复行
//     （InfinityUI 按显示名字匹配且统计取先匹配行，同名重复行会报错/不更新）。
//   - CSV 的 name_ref 非空时，行处理前先把相关变体 CRE 的 0x08 name strref
//     改成 TRA 里的新显示名（S! 拆条加 IA 后缀 / qin06mc 加 mc 后缀）。
//
// 每条做三件事：
//   1) 遍历同名变体（CSV 的 variants 列），按 XP(0x14) 取最大者作代表 CRE；
//      全为 0 时退回第一个存在的变体。IA 的脚本刷怪常带 0 XP，直接取代表会
//      出现「240 HP 的怪 XP: 0」。
//   2) 从代表 CRE 按固定偏移读图鉴要的字段（CRE V1.x 布局，见 IESDP）。
//   3) ia_new / qin06mc 拼一行 table.insert；ia_override 拼一行原地更新语句；
//      ia_override_skip 不输出（与 ia_new 撞显示名的重复行，保留 ia_new）。
//
// 来源（CSV 的 source 列）：ia_new = IA 自建、ia_override = IA 改过数据的原版怪、
// ia_override_skip = 与 ia_new 撞显示名而跳过的 ia_override、
// qin06mc = 《淬炼：火神宫》的怪（整条另有 FILE_EXISTS_IN_GAME 守卫，没装就跳过）。
//
// 名字 strref、各项数值一律安装期读，不写死；分类/描述是 CSV 里的 @tra 引用，
// 安装期 RESOLVE_STR_REF 成 tlk strref —— 所以中文版/英文版/整合版都跟着走。
//
// 注意：grp / desc 必须写成带引号的数字串（'12345'），因为 UI.MENU 的
// rgGetBestiaryCategory / rgGetBestiaryDesc 会先做 string.find(grp, "RGG")，
// 裸数字会在运行时抛 "string expected, got number"。
// ============================================================================

DEFINE_ACTION_FUNCTION gsia_bestiary_rows BEGIN
\tOUTER_SET gsia_total = 0
\tOUTER_SET gsia_skip = 0

\t// ---- 分类标签与描述：同一段文本只解析一次，避免 tlk 里塞进成百份副本 ----
"""

TAIL = u"""
\tPRINT ~[gsConfigIA] IA 图鉴：写入 %gsia_total% 条，跳过 %gsia_skip% 条~
END
"""

BODY_TMPL = u"""
\t// ---- {idx:03d}/{total} {name}｜{grp_label}｜{nv} 变体 ----
\tOUTER_SPRINT gsia_best ~{first}~
\tOUTER_SET gsia_best_xp = 0
\tOUTER_SET gsia_best_found = 0
\tACTION_FOR_EACH gsia_v IN {vars} BEGIN
\t\tACTION_IF FILE_EXISTS_IN_GAME ~%gsia_v%.cre~ BEGIN
\t\t\tCOPY_EXISTING ~%gsia_v%.cre~ ~override~ READ_LONG 0x14 gsia_vxp BUT_ONLY
\t\t\t// 第一个存在的变体先收下，之后只替换 XP 更大的（不用负数字面量，WeiDU 不认裸 -1）
\t\t\tACTION_IF (gsia_best_found = 1) BEGIN
\t\t\t\tACTION_IF (gsia_vxp > gsia_best_xp) BEGIN
\t\t\t\t\tOUTER_SPRINT gsia_best ~%gsia_v%~
\t\t\t\t\tOUTER_SET gsia_best_xp = gsia_vxp
\t\t\t\tEND
\t\t\tEND ELSE BEGIN
\t\t\t\tOUTER_SPRINT gsia_best ~%gsia_v%~
\t\t\t\tOUTER_SET gsia_best_xp = gsia_vxp
\t\t\t\tOUTER_SET gsia_best_found = 1
\t\t\tEND
\t\tEND
\tEND
\tACTION_IF (gsia_best_found = 1) BEGIN
\t\tCOPY_EXISTING ~%gsia_best%.cre~ ~override~
\t\t\tREAD_ASCII  0x04 gsia_ver (4)
\t\t\tREAD_LONG   0x08 gsia_nameref
\t\t\tREAD_STRREF 0x08 gsia_nametxt
\t\t\tREAD_SHORT  0x26 gsia_hp
\t\t\tREAD_SSHORT 0x48 gsia_ac
\t\t\tREAD_SBYTE  0x52 gsia_thc
\t\t\tREAD_BYTE   0x53 gsia_apr
\t\t\tREAD_BYTE   0x234 gsia_lvl
\t\t\tREAD_BYTE   0x238 gsia_str
\t\t\tREAD_BYTE   0x23a gsia_int
\t\t\tREAD_BYTE   0x23b gsia_wis
\t\t\tREAD_BYTE   0x23c gsia_dex
\t\t\tREAD_BYTE   0x23d gsia_con
\t\t\tREAD_BYTE   0x23e gsia_cha
\t\t\tREAD_BYTE   0x54 gsia_sdea
\t\t\tREAD_BYTE   0x55 gsia_swan
\t\t\tREAD_BYTE   0x56 gsia_spol
\t\t\tREAD_BYTE   0x57 gsia_sbre
\t\t\tREAD_BYTE   0x58 gsia_sspe
\t\t\tREAD_SBYTE  0x59 gsia_fir
\t\t\tREAD_SBYTE  0x5a gsia_col
\t\t\tREAD_SBYTE  0x5b gsia_ele
\t\t\tREAD_SBYTE  0x5c gsia_aci
\t\t\tREAD_SBYTE  0x5d gsia_mag
\t\t\tREAD_SBYTE  0x5e gsia_mfi
\t\t\tREAD_SBYTE  0x5f gsia_mco
\t\t\tREAD_SBYTE  0x60 gsia_sla
\t\t\tREAD_SBYTE  0x61 gsia_cru
\t\t\tREAD_SBYTE  0x62 gsia_pie
\t\t\tREAD_SBYTE  0x63 gsia_mis
\t\t\t// 阵营字节的偏移随 CRE 版本变（V9 = 0x2e3，V1.x = 0x27b）；认不出版本就按 0x27b 读，
\t\t\t// 映射表落不到就退回绝对中立 1106
\t\t\tSET gsia_alg = 1106
\t\t\tPATCH_IF ("%gsia_ver%" STRING_EQUAL_CASE "V9.0") BEGIN
\t\t\t\tREAD_BYTE 0x2e3 gsia_alg
\t\t\tEND ELSE BEGIN
\t\t\t\tREAD_BYTE 0x27b gsia_alg
\t\t\tEND
\t\t\tPATCH_IF (gsia_alg = 17) BEGIN SET gsia_alg = 1102 END
\t\t\tPATCH_IF (gsia_alg = 18) BEGIN SET gsia_alg = 1104 END
\t\t\tPATCH_IF (gsia_alg = 19) BEGIN SET gsia_alg = 1103 END
\t\t\tPATCH_IF (gsia_alg = 33) BEGIN SET gsia_alg = 1105 END
\t\t\tPATCH_IF (gsia_alg = 34) BEGIN SET gsia_alg = 1106 END
\t\t\tPATCH_IF (gsia_alg = 35) BEGIN SET gsia_alg = 1107 END
\t\t\tPATCH_IF (gsia_alg = 49) BEGIN SET gsia_alg = 1108 END
\t\t\tPATCH_IF (gsia_alg = 50) BEGIN SET gsia_alg = 1109 END
\t\t\tPATCH_IF (gsia_alg = 51) BEGIN SET gsia_alg = 1110 END
\t\tBUT_ONLY
\t\tACTION_IF (gsia_nameref < 1) BEGIN
\t\t\tPRINT ~[gsConfigIA] 图鉴：跳过 {name}（代表 CRE {resref} 没有名字 strref）~
\t\t\tOUTER_SET gsia_skip = gsia_skip + 1
\t\tEND ELSE BEGIN
\t\t\tOUTER_TEXT_SPRINT gsia_line ~{insert_line}~
\t\t\tAPPEND ~M_RGBST1.lua~ ~%gsia_line%~ KEEP_CRLF
\t\t\tOUTER_SET gsia_total = gsia_total + 1
\t\tEND
\tEND ELSE BEGIN
\t\tPRINT ~[gsConfigIA] 图鉴：跳过 {name}（变体一个都不在游戏里）~
\t\tOUTER_SET gsia_skip = gsia_skip + 1
\tEND
"""

# table.insert 行模板：{stats_fields} 是数值部分，{extra_fields} 是 desc/grp/pic 部分
STATS_FIELDS = u"name=%gsia_nameref%,xp=%gsia_best_xp%,lvl=%gsia_lvl%,hp=%gsia_hp%,ac=%gsia_ac%,thc=%gsia_thc%,apr=%gsia_apr%,alg=%gsia_alg%,abi={{str=%gsia_str%,dex=%gsia_dex%,con=%gsia_con%,int=%gsia_int%,wis=%gsia_wis%,cha=%gsia_cha%}},res={{fir=%gsia_fir%,col=%gsia_col%,ele=%gsia_ele%,aci=%gsia_aci%,mag=%gsia_mag%,mfi=%gsia_mfi%,mco=%gsia_mco%,mis=%gsia_mis%,sla=%gsia_sla%,pie=%gsia_pie%,cru=%gsia_cru%}},sav={{dea=%gsia_sdea%,bre=%gsia_sbre%,wan=%gsia_swan%,spe=%gsia_sspe%,pol=%gsia_spol%}},cre='{resref_u}'"
# ia_new：带 desc/grp/pic
INSERT_NEW = u"table.insert(rgBeasts2,{{" + STATS_FIELDS + u",desc='{desc}',grp='{grp}',pic={pic},img='RGDBST2'}})--{name}"
# ia_override：不带 desc/grp/pic，原地更新原版表里已有行的数值字段
# 匹配键：原版行 cre == CSV 代表 resref，或 name strref == 当前 CRE 名字，
# 或在 CSV 的 note 里用 target=XXXX 显式指定原版行 cre（供同译文不同 strref 用）。
STATS_UPDATE = u"if %gsia_best_xp% > 0 then b.xp=%gsia_best_xp% end;b.lvl=%gsia_lvl%;b.hp=%gsia_hp%;b.ac=%gsia_ac%;b.thc=%gsia_thc%;b.apr=%gsia_apr%;b.alg=%gsia_alg%;b.abi={{str=%gsia_str%,dex=%gsia_dex%,con=%gsia_con%,int=%gsia_int%,wis=%gsia_wis%,cha=%gsia_cha%}};b.res={{fir=%gsia_fir%,col=%gsia_col%,ele=%gsia_ele%,aci=%gsia_aci%,mag=%gsia_mag%,mfi=%gsia_mfi%,mco=%gsia_mco%,mis=%gsia_mis%,sla=%gsia_sla%,pie=%gsia_pie%,cru=%gsia_cru%}};b.sav={{dea=%gsia_sdea%,bre=%gsia_sbre%,wan=%gsia_swan%,spe=%gsia_sspe%,pol=%gsia_spol%}}"
UPDATE_OVERRIDE = u"do local _gsia_found=false; for _gsia_i=1,gsia_orig_n do local b=rgBeasts2[_gsia_i]; if b and b.name==%gsia_nameref% then _gsia_found=true; {stats_update} end end; if not _gsia_found then for _gsia_i=1,gsia_orig_n do local b=rgBeasts2[_gsia_i]; if b and (b.cre=='{resref_u}'{extra_match}) then {stats_update} end end end end--{name} [ia_override]"
# qin06mc：字段同 ia_new，只在注释上标来源；整段另有 FILE_EXISTS_IN_GAME 守卫
INSERT_Q6 = u"table.insert(rgBeasts2,{{" + STATS_FIELDS + u",desc='{desc}',grp='{grp}',pic={pic},img='RGDBST2'}})--{name} [qin06mc]"

# qin06mc 条目的守卫：mod 没装 / 该 CRE 不在游戏里就静默跳过（不打印「跳过」噪音）
Q6_GUARD = u"\t// qin06mc：未安装或 {resref} 缺失时整条跳过\n\tACTION_IF FILE_EXISTS_IN_GAME ~{resref}.cre~ BEGIN\n"


def read_rows():
    rows = list(csv.DictReader(io.open(CSV_PATH, encoding="utf-8")))
    if not rows:
        sys.exit("CSV 是空的")
    return rows


def ref_bare(val):
    """CSV 里的 grp_ref / desc_ref -> 写进 Lua 的裸字面量（引号由模板加）。"""
    v = val.strip()
    if not v:
        sys.exit("空引用：%r" % val)
    if v.startswith("@"):
        return "%%%s%%" % (TRA_VAR % v[1:])
    if v.isdigit() or v.startswith("RGB") or v.startswith("RGG"):
        return v
    sys.exit("无法识别的引用：%r" % val)


def main():
    rows = read_rows()

    # ---- 1) 收集需要 SAY 的 @tra 引用（按首次出现顺序，输出稳定）----
    tra_refs = []
    name_refs = []
    for r in rows:
        source = r.get("source", "ia_new").strip()
        # ia_override / ia_override_skip 行 grp_ref/desc_ref 为空，跳过
        if source in ("ia_override", "ia_override_skip"):
            if r.get("name_ref", "").strip():
                sys.exit("%s 是 %s，不应设置 name_ref" % (r["name"], source))
            continue
        for col in ("grp_ref", "desc_ref"):
            v = r[col].strip()
            if v.startswith("@") and v not in tra_refs:
                tra_refs.append(v)
        nr = r.get("name_ref", "").strip()
        if nr:
            if not nr.startswith("@"):
                sys.exit("%s 的 name_ref 必须是 @数字：%r" % (r["name"], nr))
            if nr not in name_refs:
                name_refs.append(nr)

    out = [HEAD]
    for ref in tra_refs:
        out.append(u"\tOUTER_SET %s = RESOLVE_STR_REF (%s)\n" % (TRA_VAR % ref[1:], ref))
    if name_refs:
        out.append(u"\n\t// ---- 显示名改名：S!/q6mc 变体改用独立显示名（写 CRE name strref 0x08）----\n")
        for ref in name_refs:
            out.append(u"\tOUTER_SET %s = RESOLVE_STR_REF (%s)\n" % (NAME_VAR % ref[1:], ref))

    # ---- 1b) 显示名改名必须在读 CRE 名字之前执行 ----
    renamed = {}
    for r in rows:
        nr = r.get("name_ref", "").strip()
        if not nr:
            continue
        variants = [v for v in r["variants"].split() if v]
        if not variants:
            variants = [r["rep_resref"]]
        if r["rep_resref"].upper() not in [v.upper() for v in variants]:
            variants.insert(0, r["rep_resref"])
        var = NAME_VAR % nr[1:]
        for v in variants:
            vu = v.upper()
            if vu in renamed and renamed[vu] != var:
                sys.exit("同一变体 %s 被分配了两个显示名：%s / %s" % (v, renamed[vu], var))
            renamed[vu] = var
            out.append(u"\t// 显示名 → %s：%s\n" % (r["name"], v))
            out.append(u"\tACTION_IF FILE_EXISTS_IN_GAME ~%s.cre~ BEGIN\n" % v)
            out.append(u"\t\tCOPY_EXISTING ~%s.cre~ ~override~\n" % v)
            out.append(u"\t\t\tWRITE_LONG 0x08 %%%s%%\n" % var)
            out.append(u"\t\t\tBUT_ONLY\n")
            out.append(u"\tEND\n")
        out.append(u"\n")

    # ---- 2) 每条一个自包含块 ----
    for i, r in enumerate(rows, 1):
        variants = [v for v in r["variants"].split() if v]
        if not variants:
            variants = [r["rep_resref"]]
        if r["rep_resref"].upper() not in [v.upper() for v in variants]:
            variants.insert(0, r["rep_resref"])
        source = r.get("source", "ia_new").strip()
        if source == "ia_override_skip":
            # 与 ia_new 撞显示名的重复行：保留 ia_new，不输出任何 Lua
            continue
        is_override = (source == "ia_override")
        is_q6 = (source == "qin06mc")
        # 选 insert 行模板：ia_override 原地更新原版行，不写 desc/grp/pic
        if is_override:
            insert_line = UPDATE_OVERRIDE
        elif is_q6:
            insert_line = INSERT_Q6
        else:
            insert_line = INSERT_NEW
        extra_match = ""
        if is_override:
            m = re.search(r"target=([A-Za-z0-9_!]+)", r.get("note", ""))
            if m:
                extra_match = u" or b.cre=='%s'" % m.group(1).upper()
        # ia_new / qin06mc 需要解析 grp/desc 引用；ia_override 留空
        if is_override:
            desc_val = ""
            grp_val = ""
            pic_val = ""
            grp_label = "[override]"
        else:
            desc_val = ref_bare(r["desc_ref"])
            grp_val = ref_bare(r["grp_ref"])
            pic_val = r["pic"]
            grp_label = r["grp"]
        # 变体太多时 WEIDU 的 ACTION_FOR_EACH 列表会很长，但仍在一行内
        block = BODY_TMPL.format(
            idx=i,
            total=len(rows),
            name=r["name"],
            grp_label=grp_label,
            nv=len(variants),
            first=variants[0],
            vars=u" ".join(u"~%s~" % v for v in variants),
            resref=r["rep_resref"],
            resref_u=r["rep_resref"].upper(),
            insert_line=insert_line.format(
                resref_u=r["rep_resref"].upper(),
                desc=desc_val,
                grp=grp_val,
                pic=pic_val,
                name=r["name"],
                extra_match=extra_match,
                stats_update=STATS_UPDATE,
            ),
        )
        if is_q6:
            block = (Q6_GUARD.format(resref=r["rep_resref"]) + block + u"\tEND\n")
        out.append(block)

    out.append(TAIL)

    body = u"".join(out).replace(u"{{", u"{").replace(u"}}", u"}")
    io.open(OUT_PATH, "w", encoding="utf-8", newline="\n").write(body)
    print("rows=%d tra_refs=%d -> %s" % (len(rows), len(tra_refs), OUT_PATH))


if __name__ == "__main__":
    main()