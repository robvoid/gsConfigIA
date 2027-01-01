#!/usr/bin/env python3
"""Build gsInspectorProto language Lua catalogs and 8-slot menu from UI .tra sources.

Sources (all relative to this script):
  lang/ui_keys.tsv              id <TAB> key <TAB> args
  lang/schinese/ui.tra          @id = ~text~
  lang/english/ui.tra           @id = ~text~
  lang/opcodes.tsv              opcode_id <TAB> en_name <TAB> zh_name ('-' = fall back to en)

Generated files (in the mod folder ../../, never touch dialog.tlk):
  lua/M_GSINZH.lua
  lua/M_GSINEN.lua
  menu/GSINSP.menu
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
MOD_ROOT = ROOT.parent.parent
LANG_DIR = ROOT / "lang"
OUT_LUA_DIR = MOD_ROOT / "lua"
OUT_MENU = MOD_ROOT / "menu" / "GSINSP.menu"

LANG_MAP = {
    "schinese": "zh_CN",
    "english": "en_US",
}

SLOTS = 8
WIN_W = 360
WIN_H = 440

# Buff list block (B2): fixed 3-row window under the title, body text shrinks to fit.
BUFF_HEADER_Y = 36
BUFF_LIST_Y = 52
BUFF_ROW_H = 28
BUFF_ROWS = 3
BUFF_LIST_H = BUFF_ROW_H * BUFF_ROWS
BODY_Y = BUFF_LIST_Y + BUFF_LIST_H + 6
BODY_H = WIN_H - BODY_Y - 10

ENTRY_RE = re.compile(r"@(\d+)\s*=\s*~(.*?)~", re.S)
SPEC_RE = re.compile(r"%(?:%|[-+ 0]*\d*(?:\.\d+)?[sd])")


class BuildError(RuntimeError):
    pass


def read_utf8(path: Path) -> str:
    data = path.read_bytes()
    if data.startswith(b"\xef\xbb\xbf"):
        data = data[3:]
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise BuildError(f"{path}: invalid UTF-8: {exc}") from exc


def load_keys() -> list[dict]:
    rows = []
    seen_ids: set[int] = set()
    seen_keys: set[str] = set()
    path = LANG_DIR / "ui_keys.tsv"
    for lineno, raw in enumerate(read_utf8(path).splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = raw.split("\t")
        if len(parts) != 3:
            raise BuildError(f"{path}:{lineno}: expected 3 tab-separated fields, got {len(parts)}")
        id_text, key, args_text = (p.strip() for p in parts)
        try:
            entry_id = int(id_text)
        except ValueError as exc:
            raise BuildError(f"{path}:{lineno}: id must be integer, got {id_text!r}") from exc
        if entry_id in seen_ids:
            raise BuildError(f"{path}:{lineno}: duplicate id {entry_id}")
        if key in seen_keys:
            raise BuildError(f"{path}:{lineno}: duplicate key {key!r}")
        if not re.fullmatch(r"[A-Za-z0-9._-]+", key):
            raise BuildError(f"{path}:{lineno}: invalid key {key!r}")
        if key.startswith("op."):
            raise BuildError(f"{path}:{lineno}: opcode keys belong in lang/opcodes.tsv, not ui_keys.tsv")
        args = [] if args_text == "-" else [a.strip() for a in args_text.split(",") if a.strip()]
        seen_ids.add(entry_id)
        seen_keys.add(key)
        rows.append({"id": entry_id, "key": key, "args": args})
    return rows


def load_opcodes() -> list[dict]:
    rows = []
    seen_ids: set[int] = set()
    path = LANG_DIR / "opcodes.tsv"
    for lineno, raw in enumerate(read_utf8(path).splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        parts = raw.split("\t")
        if len(parts) != 3:
            raise BuildError(f"{path}:{lineno}: expected 3 tab-separated fields, got {len(parts)}")
        id_text, en, zh = (p.strip() for p in parts)
        try:
            op_id = int(id_text)
        except ValueError as exc:
            raise BuildError(f"{path}:{lineno}: id must be integer, got {id_text!r}") from exc
        if op_id in seen_ids:
            raise BuildError(f"{path}:{lineno}: duplicate opcode id {op_id}")
        if not en:
            raise BuildError(f"{path}:{lineno}: empty English opcode name")
        if not zh:
            raise BuildError(f"{path}:{lineno}: empty zh column (use '-' to fall back to English)")
        seen_ids.add(op_id)
        rows.append({"id": op_id, "en": en, "zh": zh})
    if not rows:
        raise BuildError(f"{path}: no opcode rows parsed")
    rows.sort(key=lambda r: r["id"])
    return rows


def load_tra(path: Path) -> dict[int, str]:
    text = read_utf8(path)
    text = re.sub(r"//[^\n]*", "", text)
    entries: dict[int, str] = {}
    for m in ENTRY_RE.finditer(text):
        eid = int(m.group(1))
        if eid in entries:
            raise BuildError(f"{path}: duplicate @{eid}")
        entries[eid] = m.group(2)
    if not entries:
        raise BuildError(f"{path}: no @id = ~...~ entries parsed")
    return entries


def validate(rows: list[dict], tra: dict[int, str], label: str) -> None:
    known = {r["id"] for r in rows}
    extra = sorted(set(tra) - known)
    if extra:
        raise BuildError(f"{label}: tra has IDs not in ui_keys.tsv: {extra}")
    for row in rows:
        eid, key, args = row["id"], row["key"], row["args"]
        if eid not in tra:
            raise BuildError(f"{label}: missing @{eid} for key {key}")
        specs = [m.group(0) for m in SPEC_RE.finditer(tra[eid]) if m.group(0) != "%%"]
        if len(specs) != len(args):
            raise BuildError(f"{label}: @{eid} ({key}) has {len(specs)} format specifiers, expected {len(args)}")


def lua_escape(text: str) -> str:
    return (
        text.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\r\n", "\n")
        .replace("\r", "\n")
        .replace("\n", "\\n")
    )


def render_lua(weidu_lang: str, game_lang: str, rows: list[dict], tra: dict[int, str],
               opcodes: list[dict]) -> str:
    out = [
        "-- AUTO-GENERATED by build_gsinsp.py -- DO NOT EDIT BY HAND.",
        f"-- Source: lang/{weidu_lang}/ui.tra + lang/ui_keys.tsv + lang/opcodes.tsv",
        f"-- Language: {game_lang}",
        "",
        "GSINSP_L10N_TABLES = GSINSP_L10N_TABLES or {}",
        f'GSINSP_L10N_TABLES["{game_lang}"] = {{',
    ]
    for row in rows:
        out.append(f'\t["{row["key"]}"] = "{lua_escape(tra[row["id"]])}",')
    for op in opcodes:
        text = op["zh"] if (game_lang == "zh_CN" and op["zh"] != "-") else op["en"]
        out.append(f'\t["op.{op["id"]}"] = "{lua_escape(text)}",')
    out.append("}")
    out.append("")

    op_ids = [op["id"] for op in opcodes]
    out.append("GSINSP_OPCODE_IDS = { " + ", ".join(str(v) for v in op_ids) + " }")
    out.append(f"GSINSP_LAYOUT = {{ w = {WIN_W}, h = {WIN_H}, slots = {SLOTS} }}")
    out.append("")
    return "\n".join(out)


MENU_TEMPLATE = """
menu
{
	name "GSINSP@SLOT@"
	ignoreesc
	size @W@ @H@

	label
	{
		area 0 0 1 1
		enabled "gsInspTick(@SLOT@)"
	}

	label
	{
		area 0 0 @W@ @H@
		fill 214 196 158 128
	}

	label
	{
		area 0 0 @W@ 34
		fill 160 132 88 128
	}

	label
	{
		area 0 34 @W@ 2
		fill 90 70 40 128
	}

	label
	{
		area 10 3 220 28
		text lua "gsInspTitle(@SLOT@)"
		text style "label_parchment"
		text point 11
		text align left center
	}

	label
	{
		area 232 3 64 28
		text lua "gsInspId(@SLOT@)"
		text style "label_parchment"
		text point 10
		text align right center
	}

	label
	{
		area 10 @BUFF_HEADER_Y@ 320 14
		text lua "gsInspBuffHeader(@SLOT@)"
		text style "label_parchment"
		text point 10
		text align left center
	}

	list
	{
		column
		{
			width 12
			label
			{
				area 0 0 28 28
				bam lua "gsInspBuffBam(@SLOT@, rowNumber)"
				sequence lua "gsInspBuffSeq(@SLOT@, rowNumber)"
				scaleToClip
			}
		}
		column
		{
			width 88
			label
			{
				area 0 0 280 26
				text lua "gsInspBuffText(@SLOT@, rowNumber)"
				text point 10
				text align left center
				text useFontZoom 0
			}
		}
		name "GSINSP_BUFF_@SLOT@"
		enabled "gsInspBuffEnabled(@SLOT@)"
		table "GSINSP_BUFF_ROWS_@SLOT@"
		var "GSINSP_BUFF_SEL_@SLOT@"
		area 10 @BUFF_LIST_Y@ 320 @BUFF_LIST_H@
		scrollbar 'GUISCRP'
		scrollbar clunkyScroll @BUFF_ROW_H@
		rowheight @BUFF_ROW_H@
		hidehighlight
	}

	text
	{
		area 10 @BODY_Y@ 320 @BODY_H@
		text lua "gsInspBody(@SLOT@)"
		text style "normal_parchment"
		text point 11
		text align left top
		scrollbar 'GUISCRP'
	}

	handle
	{
		area 0 0 302 34
		actionDrag "gsInspDrag(@SLOT@)"
	}

	button
	{
		area 302 4 48 26
		text lua "gsInspCloseLabel()"
		text style "label_parchment"
		text point 10
		text align center center
		action "gsInspClose(@SLOT@)"
	}
}
"""


def render_menu() -> str:
    parts = [
        "-- AUTO-GENERATED by build_gsinsp.py -- DO NOT EDIT BY HAND.",
        f"-- {SLOTS} independent window menus, fixed size {WIN_W}x{WIN_H}, positioned via Infinity_SetOffset.",
        "",
    ]
    for i in range(1, SLOTS + 1):
        block = (
            MENU_TEMPLATE.replace("@SLOT@", str(i))
            .replace("@W@", str(WIN_W))
            .replace("@H@", str(WIN_H))
            .replace("@BUFF_HEADER_Y@", str(BUFF_HEADER_Y))
            .replace("@BUFF_LIST_Y@", str(BUFF_LIST_Y))
            .replace("@BUFF_ROW_H@", str(BUFF_ROW_H))
            .replace("@BUFF_LIST_H@", str(BUFF_LIST_H))
            .replace("@BODY_Y@", str(BODY_Y))
            .replace("@BODY_H@", str(BODY_H))
        )
        parts.append(block)
    return "\n".join(parts)


def main() -> int:
    check_only = "--check" in sys.argv
    try:
        rows = load_keys()
        opcodes = load_opcodes()
        targets: dict[Path, str] = {OUT_MENU: render_menu()}
        for weidu_lang, game_lang in LANG_MAP.items():
            tra = load_tra(LANG_DIR / weidu_lang / "ui.tra")
            validate(rows, tra, weidu_lang)
            filename = "M_GSINZH.lua" if game_lang == "zh_CN" else "M_GSINEN.lua"
            targets[OUT_LUA_DIR / filename] = render_lua(weidu_lang, game_lang, rows, tra, opcodes)

        mismatched = []
        for path, content in targets.items():
            data = content.encode("utf-8")
            if check_only:
                # Repo .gitattributes checks text out as CRLF on Windows; compare newline-normalized text.
                if path.exists():
                    existing = path.read_bytes().decode("utf-8").replace("\r\n", "\n").replace("\r", "\n")
                else:
                    existing = None
                if existing != content:
                    mismatched.append(str(path))
            else:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(data)
                print(f"wrote {path.relative_to(MOD_ROOT)} ({len(data)} bytes)")
        if check_only:
            if mismatched:
                for m in mismatched:
                    print(f"STALE: {m}", file=sys.stderr)
                return 1
            print("OK: generated files are in sync")
        return 0
    except BuildError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
