#!/usr/bin/env python3
"""Run a command as root of a user namespace with all of the user's sub-ids.
Same as `unshare --map-auto --map-root-user`, which Ubuntu 22.04 lacks."""
import ctypes, os, pwd, subprocess, sys

def subid(path):
    user = pwd.getpwuid(os.getuid()).pw_name
    for line in open(path):
        name, start, count = line.strip().split(":")
        if name in (user, str(os.getuid())):
            return start, count
    sys.exit(f"nsrun: no range for {user} in {path}")

uid, gid = os.getuid(), os.getgid()
ready_r, ready_w = os.pipe()
go_r, go_w = os.pipe()
pid = os.fork()
if pid == 0:
    os.close(ready_r); os.close(go_w)
    if ctypes.CDLL(None, use_errno=True).unshare(0x10000000):   # CLONE_NEWUSER
        os._exit(1)
    os.write(ready_w, b"1")
    if os.read(go_r, 1) != b"1":
        os._exit(1)
    os.setgroups([]); os.setresgid(0, 0, 0); os.setresuid(0, 0, 0)
    os.environ.update(HOME="/root", USER="root")
    try:
        os.execvp(sys.argv[1], sys.argv[1:])
    except OSError as e:
        print("nsrun:", e, file=sys.stderr); os._exit(127)
os.close(ready_w); os.close(go_r)
if os.read(ready_r, 1) == b"1":
    ok = True
    for tool, own, path in (("newuidmap", uid, "/etc/subuid"), ("newgidmap", gid, "/etc/subgid")):
        start, count = subid(path)
        ok &= subprocess.run([tool, str(pid), "0", str(own), "1", "1", start, count]).returncode == 0
    if ok:
        os.write(go_w, b"1")
os.close(go_w)
sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]) & 0xff)
