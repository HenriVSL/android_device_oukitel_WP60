#!/usr/bin/env python3
"""Write partitions back over USB when fastboot is not reachable. See RESTORE.md.

  MTKCLIENT=<dir> mtk-restore.py <DA_BR.bin> <preloader .bin> <partition>=<file>

One partition per connection: mtkclient hangs after the loader confirms a write.
Vendor loader unmodified, like mtk-readonly.py. Erasing, lock state, the partition
table and the preloader are blocked. Per-phone partitions need OWN_BACKUP=yes."""
import glob, os, runpy, sys
UNIQUE = {"nvram", "nvdata", "nvcfg", "proinfo", "persist", "protect1", "protect2"}
IMAGES = {p + s for s in ("_a", "_b") for p in (
    "vbmeta vbmeta_system vbmeta_vendor md1img spmfw pi_img dpm scp vcp sspm mcupm gpueb gz lk "
    "boot vendor_boot init_boot dtbo tee").split()} | {"logo", "super", "misc"}

def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    M = os.environ.get("MTKCLIENT", "")
    if not os.path.isfile(M + "/mtk.py"):
        sys.exit("set MTKCLIENT to the mtkclient folder")
    da, pl = (os.path.abspath(x) for x in sys.argv[1:3])
    todo = []
    for a in sys.argv[3:]:
        part, _, f = a.partition("=")
        if part in UNIQUE and os.environ.get("OWN_BACKUP") != "yes":
            sys.exit(f"{part} is unique to each phone. Set OWN_BACKUP=yes only for this phone's own backup")
        if part not in IMAGES | UNIQUE:
            sys.exit(f"refusing to write '{part}'")
        if not os.path.isfile(f) or not os.path.getsize(f) or "," in f:
            sys.exit(f"missing, empty or badly named file: {f}")
        with open(f, "rb") as h:
            if h.read(4) == b"\x3a\xff\x26\xed":
                sys.exit(f"{f} is a sparse image. Convert it with simg2img first")
        todo.append((part, os.path.abspath(f)))
    for f in (da, pl):
        if not os.path.isfile(f):
            sys.exit(f"missing {f}")
    print("Will OVERWRITE on the phone:")
    for part, f in todo:
        print(f"  {part:16} <- {f} ({os.path.getsize(f)} bytes)")
    if input("Type RESTORE to continue: ") != "RESTORE":
        sys.exit("cancelled, nothing written")

    sys.path[:0] = [M] + glob.glob(M + "/.venv/lib/python3*/site-packages")
    from mtkclient.Library.DA.xmlflash.xml_lib import DAXML
    from mtkclient.Library.DA.mtk_daloader import DAloader
    sizes = {f: os.path.getsize(f) for _, f in todo}

    def blocked(*a, **k):
        raise RuntimeError("blocked by mtk-restore.py")
    for c in (DAXML, DAloader):
        for name in ("formatflash", "seccfg", "write_register"):
            if hasattr(c, name):
                setattr(c, name, blocked)
    write, upload_da = DAXML.writeflash, DAXML.upload_da

    def writeflash(self, addr, length, filename, *a, **k):
        if filename not in sizes or sizes[filename] > length:
            raise RuntimeError(f"unexpected or oversized write: {filename}")
        answer = DAXML.get_command_result

        def watch(self):
            cmd, result = answer(self)
            if cmd == "CMD:END":   # the loader's verdict; mtkclient would hang after this
                good = result == "OK"
                print("WRITTEN. Reconnect, read it back and compare before starting the phone." if good
                      else f"REFUSED by the phone: {result}. Is the bootloader unlocked?", flush=True)
                os._exit(0 if good else 1)
            return cmd, result
        DAXML.get_command_result = watch
        return write(self, addr, length, filename, *a, **k)

    def stock_da(self):
        self.mtk.config.stock = True
        self.mtk.daloader.patch = False
        return upload_da(self)
    DAXML.writeflash, DAXML.upload_da = writeflash, stock_da

    sys.argv = [M + "/mtk.py", "w", ",".join(p for p, _ in todo), ",".join(f for _, f in todo),
                "--loader", da, "--preloader", pl]
    try:
        runpy.run_path(sys.argv[0], run_name="__main__")
    except SystemExit:
        pass
    sys.exit("NOT CONFIRMED: the phone never answered the write. Read the partition back to see its state")

main()
