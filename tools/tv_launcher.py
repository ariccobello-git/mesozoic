#!/usr/bin/env python3
"""Rende l'APK visibile nella schermata Home di Android TV.

L'esportazione Godot senza Gradle non puo' aggiungere LEANBACK_LAUNCHER, quindi qui
si sostituisce la categoria DEFAULT (non necessaria all'avvio) nel manifesto binario.
Dopo questa operazione l'APK va riallineato e firmato di nuovo: lo fa build_apk.sh.
Uso: tv_launcher.py ingresso.apk uscita.apk
"""
import struct
import sys
import zipfile

OLD = "android.intent.category.DEFAULT"
NEW = "android.intent.category.LEANBACK_LAUNCHER"
UTF8_FLAG = 1 << 8


def patch(manifest: bytes) -> bytes:
    kind, header, size = struct.unpack_from("<HHI", manifest, 8)
    if kind != 0x0001:
        raise SystemExit("Manifesto inatteso: manca la tabella delle stringhe")
    count, styles, flags, start, _ = struct.unpack_from("<5I", manifest, 16)
    if styles or flags & UTF8_FLAG:
        raise SystemExit("Formato delle stringhe non gestito")
    offsets = struct.unpack_from(f"<{count}I", manifest, 8 + header)
    strings = []
    for offset in offsets:
        at = 8 + start + offset
        length = struct.unpack_from("<H", manifest, at)[0]
        if length & 0x8000:
            raise SystemExit("Stringa troppo lunga")
        strings.append(manifest[at + 2:at + 2 + length * 2].decode("utf-16-le"))
    if strings.count(OLD) != 1:
        raise SystemExit("Categoria DEFAULT non trovata")
    strings[strings.index(OLD)] = NEW
    table, data = [], b""
    for text in strings:
        table.append(len(data))
        raw = text.encode("utf-16-le")
        data += struct.pack("<H", len(raw) // 2) + raw + b"\0\0"
    data += b"\0" * (-len(data) % 4)
    start = header + 4 * count
    pool = struct.pack("<HHI5I", 1, header, start + len(data), count, 0, flags, start, 0)
    pool += struct.pack(f"<{count}I", *table) + data
    rest = manifest[8 + size:]
    return manifest[:4] + struct.pack("<I", 8 + len(pool) + len(rest)) + pool + rest


def main() -> None:
    source, target = sys.argv[1:3]
    with zipfile.ZipFile(source) as src, zipfile.ZipFile(target, "w") as dst:
        for item in src.infolist():
            if item.filename.startswith("META-INF/") and item.filename.endswith((".SF", ".RSA", ".MF")):
                continue
            data = src.read(item)
            if item.filename == "AndroidManifest.xml":
                data = patch(data)
            dst.writestr(item, data, compress_type=item.compress_type)


if __name__ == "__main__":
    main()
