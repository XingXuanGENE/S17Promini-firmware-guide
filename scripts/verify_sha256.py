#!/usr/bin/env python3
"""校验 SHA256SUMS 清单。

用法：
  python verify_sha256.py SHA256SUMS.txt [根目录]
清单格式：每行 "<64位hex>  <相对路径>"（忽略空行和 # 注释）。
返回码 0 = 全部通过；1 = 有缺失/不匹配。
"""
import hashlib
import os
import sys


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(8 * 1024 * 1024)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    manifest = sys.argv[1]
    root = sys.argv[2] if len(sys.argv) > 2 else os.path.dirname(os.path.abspath(manifest))
    ok = bad = 0
    with open(manifest, encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split(None, 1)
            if len(parts) != 2:
                continue
            want, rel = parts[0].lower(), parts[1].strip().lstrip("*")
            path = os.path.join(root, rel)
            if not os.path.isfile(path):
                print("MISSING ", rel)
                bad += 1
                continue
            got = sha256_file(path)
            if got == want:
                ok += 1
                print("OK      ", rel)
            else:
                print("MISMATCH", rel)
                print("   want", want)
                print("   got ", got)
                bad += 1
    print("\n%d OK, %d bad" % (ok, bad))
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
