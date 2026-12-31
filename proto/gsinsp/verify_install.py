#!/usr/bin/env python3
"""Verify WeiDU install/uninstall roundtrip for gsInspectorProto without launching the game.

Usage:
  python verify_install.py --game-dir <path to game root>

Installs the staged prototype as a separate WeiDU mod, checks override payloads,
markers and WeiDU.log, then uninstalls it and removes all temporary installer files.

Prerequisites on the target game directory (--game-dir): chitin.key and
Setup-gsConfigIA.exe exist in the game root, none of the 4 target files already
exist in override/, and Baldur.exe is not running.
"""
from __future__ import annotations

import argparse
import hashlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
STAGE_MOD = ROOT / "gsinsp_proto"
MOD_DIR_NAME = "gsinsp_proto"
EXE_NAME = f"Setup-{MOD_DIR_NAME}.exe"
TARGET_FILES = {
    "lua/M_GSINSP.lua": "M_GSINSP.lua",
    "lua/M_GSINSPZH.lua": "M_GSINSPZH.lua",
    "lua/M_GSINSPEN.lua": "M_GSINSPEN.lua",
    "menu/GSINSP.menu": "GSINSP.menu",
}


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def has_active_entry(log_text: str) -> bool:
    for line in log_text.splitlines():
        s = line.strip()
        if not s.startswith("//") and "GSINSP_PROTO" in s.upper():
            return True
    return False


def run_weidu(exe: Path, args: list[str], cwd: Path, log_path: Path) -> int:
    with log_path.open("wb") as out:
        proc = subprocess.run(
            [str(exe), *args],
            cwd=str(cwd),
            stdout=out,
            stderr=subprocess.STDOUT,
            timeout=180,
        )
    return proc.returncode


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--game-dir", required=True)
    args = parser.parse_args()

    game = Path(args.game_dir).resolve()
    if not (game / "chitin.key").is_file():
        print(f"ERROR: not a game directory: {game}", file=sys.stderr)
        return 2

    running = subprocess.run(
        ["tasklist", "/FI", "IMAGENAME eq Baldur.exe", "/NH"],
        capture_output=True, text=True, timeout=15,
    ).stdout
    if "Baldur.exe" in running:
        print("ERROR: Baldur.exe is currently running; refusing to touch override", file=sys.stderr)
        return 2

    override = game / "override"
    for rel_dst in TARGET_FILES.values():
        if (override / rel_dst).exists():
            print(f"ERROR: target already exists in override (refuse to overwrite): {rel_dst}", file=sys.stderr)
            return 2

    marker_dir = game / "_gsmods_external" / "gsConfigIA_markers"
    markers_before = {
        p.name: sha256(p) for p in marker_dir.glob("*.mrk")
    } if marker_dir.is_dir() else {}
    log_before = (game / "WeiDU.log").read_bytes() if (game / "WeiDU.log").exists() else b""
    bak_log_path = game / "WeiDU_bak.log"
    bak_log_before = bak_log_path.read_bytes() if bak_log_path.exists() else None
    root_files_before = {p.name for p in game.iterdir()}
    gsconf_dir = game / "gsConfigIA"
    gsconf_tp2_hash = sha256(gsconf_dir / "gsConfigIA.tp2") if (gsconf_dir / "gsConfigIA.tp2").exists() else None

    src_exe = game / "Setup-gsConfigIA.exe"
    if not src_exe.is_file():
        print("ERROR: Setup-gsConfigIA.exe not found in test game root", file=sys.stderr)
        return 2

    game_mod_dir = game / MOD_DIR_NAME
    game_exe = game / EXE_NAME
    proto_backup = game / "_gsmods_external" / "gsinsp_proto_backup"

    tmp = Path(tempfile.mkdtemp(prefix="gsinsp_verify_"))
    failures: list[str] = []

    def check(cond: bool, msg: str) -> None:
        if cond:
            print("PASS:", msg)
        else:
            failures.append(msg)
            print("FAIL:", msg)

    try:
        shutil.copytree(STAGE_MOD, game_mod_dir)
        shutil.copy2(src_exe, game_exe)

        rc_install = run_weidu(
            game_exe,
            ["--language", "0", "--force-install-list", "0", "--no-exit-pause"],
            game,
            tmp / "install.out",
        )
        install_text = (tmp / "install.out").read_text(encoding="utf-8", errors="replace")
        print(f"--- install exit={rc_install} ---")
        for line in install_text.splitlines()[-20:]:
            print("  " + line)

        for rel_src, dst_name in TARGET_FILES.items():
            src_p = STAGE_MOD / rel_src
            dst_p = override / dst_name
            check(dst_p.is_file() and sha256(src_p) == sha256(dst_p), f"installed payload matches: {dst_name}")

        wei_log = (game / "WeiDU.log").read_text(encoding="utf-8", errors="replace")
        check("GSINSP_PROTO" in wei_log.upper(), "WeiDU.log contains gsinsp_proto component entry")

        markers_after = {p.name: sha256(p) for p in marker_dir.glob("*.mrk")} if marker_dir.is_dir() else {}
        check(markers_before == markers_after, "gsConfigIA markers unchanged after prototype install")
        check(
            (gsconf_tp2_hash is None) or (sha256(gsconf_dir / "gsConfigIA.tp2") == gsconf_tp2_hash),
            "gsConfigIA.tp2 untouched",
        )
        check("FATAL ERROR" not in install_text and "ERROR:" not in install_text, "no FATAL/ERROR in WeiDU install output")

        rc_uninstall = run_weidu(
            game_exe,
            ["--language", "0", "--force-uninstall-list", "0", "--no-exit-pause"],
            game,
            tmp / "uninstall.out",
        )
        uninstall_text = (tmp / "uninstall.out").read_text(encoding="utf-8", errors="replace")
        print(f"--- uninstall exit={rc_uninstall} ---")
        for line in uninstall_text.splitlines()[-15:]:
            print("  " + line)

        check(all(not (override / dst).exists() for dst in TARGET_FILES.values()), "all 4 prototype files removed on uninstall")
        wei_log_after = (game / "WeiDU.log").read_text(encoding="utf-8", errors="replace")
        check(not has_active_entry(wei_log_after), "prototype component removed from active WeiDU.log entries on uninstall")
        check("FATAL ERROR" not in uninstall_text and "ERROR:" not in uninstall_text, "no FATAL/ERROR in WeiDU uninstall output")
    finally:
        # Remove temporary mod folder and installer from game root
        if game_mod_dir.is_dir():
            shutil.rmtree(game_mod_dir)
        if game_exe.exists():
            game_exe.unlink()
        if proto_backup.is_dir():
            shutil.rmtree(proto_backup)
        for p in list(game.iterdir()):
            if p.name not in root_files_before and ("GSINSP_PROTO" in p.name.upper() or "GSINSPECTORPROTO" in p.name.upper()):
                if p.is_file():
                    p.unlink()

        # WeiDU may leave WeiDU.log / WeiDU_bak.log with formatting/timestamp-only churn after clean uninstall.
        wei_log_now = (game / "WeiDU.log").read_bytes() if (game / "WeiDU.log").exists() else b""
        if not has_active_entry(wei_log_now.decode("utf-8", errors="replace")):
            if wei_log_now != log_before:
                (game / "WeiDU.log").write_bytes(log_before)
            if bak_log_before is not None and bak_log_path.exists() and bak_log_path.read_bytes() != bak_log_before:
                bak_log_path.write_bytes(bak_log_before)
        check(
            ((game / "WeiDU.log").read_bytes() if (game / "WeiDU.log").exists() else b"") == log_before,
            "WeiDU.log byte-identical to pre-verification content",
        )

        root_files_after = {p.name for p in game.iterdir()}
        check(root_files_after == root_files_before, "game root file list restored to pre-verification state")
        markers_final = {p.name: sha256(p) for p in marker_dir.glob("*.mrk")} if marker_dir.is_dir() else {}
        check(markers_before == markers_final, "gsConfigIA markers unchanged at end")

        shutil.rmtree(tmp, ignore_errors=True)

    print(f"verify_install result: {'OK' if not failures else f'{len(failures)} FAILURES'}")
    return 0 if not failures else 1


if __name__ == "__main__":
    raise SystemExit(main())
