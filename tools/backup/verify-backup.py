#!/usr/bin/env python3
"""Check a WP60 backup: sizes against its own GPT, content against the stock zip.
verify-backup.py <backup dir> <stock zip>"""
import sys, os, struct, zipfile, re, hashlib
d, z = sys.argv[1:3]
g = open(d + '/gpt.bin', 'rb').read(); S = 4096
h = g.index(b'EFI PART'); n, es = struct.unpack_from('<II', g, h + 80); base = h + S
bad = 0; parts = []
for i in range(n):
    e = g[base + i*es: base + (i+1)*es]
    if len(e) < 128 or e[:16] == bytes(16): continue
    a, b = struct.unpack_from('<QQ', e, 32); name = e[56:128].decode('utf-16le').rstrip('\0')
    if name != 'userdata': parts.append((name, (b - a + 1) * S))
miss = 0
for name, size in parts:
    f = f'{d}/{name}.bin'
    if not os.path.exists(f): print('MISSING', name); miss += 1
    elif os.path.getsize(f) != size: print('SIZE', name, os.path.getsize(f), size); bad += 1
print(f'{len(parts)} partitions in GPT (userdata excluded), {miss} missing, {bad} wrong size')
Z = zipfile.ZipFile(z)
sc = Z.read('MT6855_Android_scatter.txt').decode().replace('\r', '')
u = sc[sc.index('storage_type: UFS'):]
if 'storage_type: EMMC' in u: u = u[:u.index('storage_type: EMMC')]
names = set(Z.namelist()); same = diff = 0
for b in u.split('- partition_index')[1:]:
    p = re.search(r'partition_name: (\S+)', b)[1]; f = re.search(r'file_name: (\S+)', b)[1]
    if p in ('super', 'userdata') or f not in names or not os.path.exists(f'{d}/{p}.bin'): continue
    img = Z.read(f)
    if img[:4] == b'\x3a\xff\x26\xed': print('sparse, skipped', p); continue
    ok = open(f'{d}/{p}.bin', 'rb').read(len(img)) == img
    same += ok; diff += not ok
    if not ok: print('DIFFERS from stock', p, f)
print(f'{same} identical to stock, {diff} differ')
try:
    pl = Z.read('preloader_ufs.img')
    for lu in ('lu0', 'lu1'):
        print(lu, 'preloader', 'identical to stock' if open(f'{d}/{lu}.bin', 'rb').read(len(pl)) == pl else 'DIFFERS from stock')
except (KeyError, FileNotFoundError) as e: print('preloader not checked:', e)
for p in 'nvram nvdata nvcfg proinfo persist protect1 protect2 seccfg sec1 otp'.split():
    f = f'{d}/{p}.bin'
    if os.path.exists(f):
        c = open(f, 'rb').read(); print(f'{p:9} {len(c)-c.count(0)-c.count(255):>10} data bytes  {hashlib.sha256(c).hexdigest()[:12]}')
