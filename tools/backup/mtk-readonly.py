#!/usr/bin/env python3
"""mtkclient, read-only, with the vendor's loader left unmodified.

Stock mtkclient patches the loader in phone RAM on an unfused device. On the WP60
that patch fails and leaves the USB protocol out of step, so reads hang.
Writes and erases are blocked here."""
import glob, os, sys
M = os.environ.get("MTKCLIENT", "")
if not os.path.isfile(M + "/mtk.py"):
    sys.exit("set MTKCLIENT to the mtkclient folder")
sys.path[:0] = [M] + glob.glob(M + "/.venv/lib/python3*/site-packages")
if len(sys.argv) < 2 or sys.argv[1] not in ("printgpt", "r", "rl", "rf"):
    sys.exit("read-only: use printgpt, r, rl or rf")
from mtkclient.Library.DA.xmlflash import xml_lib
from mtkclient.Library.DA import mtk_daloader

def blocked(*a, **k):
    raise RuntimeError("write/erase blocked by mtk-readonly.py")

D = xml_lib.DAXML
L = next(v for v in vars(mtk_daloader).values() if isinstance(v, type) and hasattr(v, "writeflash"))
n = 0
for c in (D, L):
    for name in ("writeflash", "formatflash", "seccfg", "write_register"):
        if hasattr(c, name):
            setattr(c, name, blocked); n += 1
orig = D.upload_da

def upload_da(self):
    self.mtk.config.stock = True
    self.mtk.daloader.patch = False
    return orig(self)

D.upload_da = upload_da
print(f"read-only launcher: vendor loader unmodified, {n} write functions blocked", flush=True)
import runpy
sys.argv[0] = M + "/mtk.py"
runpy.run_path(sys.argv[0], run_name="__main__")
