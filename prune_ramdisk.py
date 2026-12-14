#!/usr/bin/env python3
"""Prune a TWRP recovery root so its compressed ramdisk fits the PXA1908
bootloader's 5 MiB ramdisk window. Removes files that are not needed with
system-vold FDE decryption, then every shared library that no remaining
ELF file links against, and strips the .gnu_debugdata (already xz-compressed
mini debug info, which does not shrink in the ramdisk) from every ELF file.
Usage: prune_ramdisk.py <root> [--src=<recovery root to copy first>]
                         [--dry-run] [--objcopy=<path>]"""
import os, shutil, subprocess, sys

root = sys.argv[1]; dry = '--dry-run' in sys.argv
opt = lambda name: next((a.split('=', 1)[1] for a in sys.argv if a.startswith(name + '=')), None)
objcopy, src = opt('--objcopy'), opt('--src')
if src:
    # Fresh copy of the built recovery root; only ever replaces a directory
    # named recovery_pruned (the build's scratch copy)
    if os.path.basename(os.path.normpath(root)) != 'recovery_pruned':
        sys.exit('refusing: the copy target must be named recovery_pruned')
    if os.path.isdir(root): shutil.rmtree(root)
    shutil.copytree(src, root, symlinks=True)
# Not needed: sanitizer runtime (nothing links it), off-mode charger, TWRP's own
# keystore/AVB tools (FBE only; FDE uses the system's vold + keymaster HAL)
DROP = ['sbin/libclang_rt.ubsan_standalone-arm-android.so', 'sbin/charger', 'charger',
        'sbin/keystore', 'sbin/keystore_cli', 'sbin/keystore_auth', 'sbin/avbctl']
KEEP_LANG = {'en.xml'}

def is_elf(p):
    try:
        with open(p, 'rb') as f: return f.read(4) == b'\x7fELF'
    except OSError: return False

def needed(p):
    out = subprocess.run(['readelf', '-d', p], stdout=subprocess.PIPE, universal_newlines=True).stdout
    return [l.split('[')[1].split(']')[0] for l in out.splitlines() if '(NEEDED)' in l]

removed = []
def rm(rel):
    p = os.path.join(root, rel)
    if os.path.lexists(p):
        removed.append((rel, 0 if os.path.islink(p) else os.path.getsize(p)))
        if not dry: os.remove(p)

for rel in DROP: rm(rel)
langs = os.path.join(root, 'twres/languages')
if os.path.isdir(langs):
    for f in os.listdir(langs):
        if f not in KEEP_LANG: rm('twres/languages/' + f)

gone = {r for r, _ in removed}
files = [os.path.relpath(os.path.join(d, f), root) for d, _, fs in os.walk(root) for f in fs]
files = [f for f in files if f not in gone and not os.path.islink(os.path.join(root, f))]
elfs = [f for f in files if is_elf(os.path.join(root, f))]
libs = {os.path.basename(f): f for f in elfs if f.endswith('.so')}
# Libraries loaded with dlopen rather than linked: keep explicitly.
# libc loads libnetd_client.so in every process; without a copy in /sbin it comes from
# /system/lib once /system is mounted, and then nothing can unmount /system (umount
# itself maps it). ROM installs then write the image under a live mount and lose
# what addon.d restores.
DLOPEN = {'libc.so', 'libm.so', 'libdl.so', 'liblog.so', 'libnetd_client.so'}
used, todo = set(DLOPEN), [f for f in elfs if not f.endswith('.so')]
seen = set()
while todo:
    f = todo.pop()
    if f in seen: continue
    seen.add(f)
    for n in needed(os.path.join(root, f)):
        used.add(n)
        if n in libs: todo.append(libs[n])
for name, rel in sorted(libs.items()):
    if name not in used: rm(rel)

stripped = 0
if objcopy and not dry:
    for rel in elfs:
        p = os.path.join(root, rel)
        if not os.path.exists(p): continue
        before = os.path.getsize(p)
        subprocess.check_call([objcopy, '--remove-section=.gnu_debugdata', p])
        stripped += before - os.path.getsize(p)

total = sum(s for _, s in removed)
for rel, s in removed: print('%s %7d  %s' % ('would remove' if dry else 'removed', s, rel))
print('total %d KB in %d files, %d KB of .gnu_debugdata stripped' % (total // 1024, len(removed), stripped // 1024))
