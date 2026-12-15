#!/usr/bin/env python3
"""Startup apps for Material Desktop (XDG autostart).

Apps that start at login are .desktop files in ~/.config/autostart
(yours) and /etc/xdg/autostart (installed by the system). labwc doesn't
run these itself, so the shell calls `autostart.py run` once per login.
Settings > Startup apps uses the other commands.

usage:
  autostart.py list                     JSON list of startup apps
  autostart.py set FILE on|off          turn one on or off
  autostart.py add APP_ID               start an installed app at login
  autostart.py add-command NAME CMD     start a command at login
  autostart.py remove FILE              remove one you added
  autostart.py run [--force]            start them (once per login)

FILE is the entry's file name, e.g. "nextcloud.desktop".
"""
import json
import os
import re
import shlex
import shutil
import subprocess
import sys

HOME = os.path.expanduser("~")
CONFIG = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
USER_DIR = os.path.join(CONFIG, "autostart")
SYSTEM_DIRS = [os.path.join(d, "autostart") for d in
               (os.environ.get("XDG_CONFIG_DIRS") or "/etc/xdg").split(":") if d]
DATA_HOME = os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local/share")
DATA_DIRS = [DATA_HOME] + [d for d in (os.environ.get("XDG_DATA_DIRS") or
             "/usr/local/share:/usr/share").split(":") if d] + [
             os.path.join(HOME, ".local/share/flatpak/exports/share"),
             "/var/lib/flatpak/exports/share"]
RUNTIME = os.environ.get("XDG_RUNTIME_DIR") or "/tmp"
MARKER = os.path.join(RUNTIME, "material-desktop-autostart-done")

# Desktops we count as, for OnlyShowIn / NotShowIn.
DESKTOPS = {d.lower() for d in (os.environ.get("XDG_CURRENT_DESKTOP") or "labwc:wlroots").split(":") if d}
DESKTOPS.add("material-desktop")

# Things Material Desktop does itself: starting another would clash.
CONFLICTS = re.compile(
    r"(polkit|policykit|authentication-agent|mate-polkit|lxpolkit|"
    r"\bmako\b|\bdunst\b|swaync|xfce4-notifyd|notification-daemon|"
    r"plasmashell|gnome-shell|xfce4-panel|waybar)", re.I)


# --- .desktop files ---------------------------------------------------------

def read_entry(path):
    """Keys of the [Desktop Entry] group."""
    entry, group = {}, None
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#"):
                    continue
                if line.startswith("["):
                    group = line
                    continue
                if group == "[Desktop Entry]" and "=" in line:
                    k, v = line.split("=", 1)
                    entry[k.strip()] = unescape(v.strip())
    except OSError:
        pass
    return entry


def unescape(value):
    """Desktop-file string escapes: \\s \\n \\t \\r \\\\."""
    out, i = [], 0
    while i < len(value):
        c = value[i]
        if c == "\\" and i + 1 < len(value):
            out.append({"s": " ", "n": "\n", "t": "\t", "r": "\r", "\\": "\\"}.get(value[i + 1], "\\" + value[i + 1]))
            i += 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def write_key(path, key, value):
    """Set key=value in the [Desktop Entry] group, keeping everything else."""
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = f.read().splitlines()
    out, group, done = [], None, False
    for line in lines:
        s = line.strip()
        if s.startswith("["):
            if group == "[Desktop Entry]" and not done:
                out.append(f"{key}={value}")
                done = True
            group = s
        elif group == "[Desktop Entry]" and s.split("=", 1)[0].strip() == key:
            if not done:
                out.append(f"{key}={value}")
                done = True
            continue
        out.append(line)
    if not done:
        out.append(f"{key}={value}")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")


def lst(value):
    return {x.strip().lower() for x in (value or "").split(";") if x.strip()}


def applies_here(e):
    only, never = lst(e.get("OnlyShowIn")), lst(e.get("NotShowIn"))
    if only and not (only & DESKTOPS):
        return False
    if never & DESKTOPS:
        return False
    return e.get("Type", "Application") == "Application"


def enabled(e):
    return (e.get("Hidden", "false").lower() != "true"
            and e.get("X-GNOME-Autostart-enabled", "true").lower() != "false")


def conflicts(e):
    return bool(CONFLICTS.search(e.get("Exec", "") + " " + e.get("TryExec", "")))


def installed(e):
    try_exec = e.get("TryExec")
    if try_exec:
        return bool(shutil.which(try_exec) or os.access(try_exec, os.X_OK))
    cmd = command(e)
    return bool(cmd) and bool(shutil.which(cmd[0]) or os.access(cmd[0], os.X_OK))


def command(e):
    """What to run, as a list. Commands added in Settings are kept as typed
    and run through sh. Otherwise the Exec line, with its field codes
    (%f, %U, ...) removed and %% turned back into %."""
    custom = e.get("X-Material-Desktop-Command")
    if custom:
        return ["sh", "-c", custom]
    exe = e.get("Exec", "").replace("%%", "\x00")
    exe = re.sub(r"%[fFuUdDnNickvm]", "", exe).replace("\x00", "%")
    try:
        return shlex.split(exe)
    except ValueError:
        return []


def entries():
    """All startup entries, yours overriding the system's (same file name)."""
    found = {}
    for d in reversed(SYSTEM_DIRS):
        if os.path.isdir(d):
            for name in os.listdir(d):
                if name.endswith(".desktop"):
                    found[name] = {"file": name, "path": os.path.join(d, name), "system": True, "user": False}
    if os.path.isdir(USER_DIR):
        for name in os.listdir(USER_DIR):
            if name.endswith(".desktop"):
                prev = found.get(name)
                found[name] = {"file": name, "path": os.path.join(USER_DIR, name),
                               "system": bool(prev and prev["system"]), "user": True}
    for item in found.values():
        item["entry"] = read_entry(item["path"])
    return sorted(found.values(), key=lambda i: i["entry"].get("Name", i["file"]).lower())


def find_app(app_id):
    name = app_id if app_id.endswith(".desktop") else app_id + ".desktop"
    for d in DATA_DIRS:
        p = os.path.join(d, "applications", name)
        if os.path.isfile(p):
            return p
    return None


# --- commands -----------------------------------------------------------------

def cmd_list():
    out = []
    for i in entries():
        e = i["entry"]
        if not applies_here(e) or conflicts(e) or e.get("NoDisplay", "").lower() == "true" and not i["user"]:
            continue
        out.append({
            "file": i["file"],
            "name": e.get("Name", i["file"][:-8]),
            "comment": e.get("Comment", ""),
            "icon": e.get("Icon", ""),
            "exec": e.get("Exec", ""),
            "enabled": enabled(e),
            "installed": installed(e),
            "removable": i["user"] and not i["system"],   # you added it
        })
    print(json.dumps(out))


def user_copy(file):
    """Your copy of an entry, made from the system one if needed."""
    dst = os.path.join(USER_DIR, file)
    if not os.path.exists(dst):
        src = next((i["path"] for i in entries() if i["file"] == file), None)
        if not src:
            sys.exit(f"no such startup entry: {file}")
        os.makedirs(USER_DIR, exist_ok=True)
        shutil.copyfile(src, dst)
    return dst


def cmd_set(file, state):
    path = user_copy(os.path.basename(file))
    on = state == "on"
    write_key(path, "Hidden", "false" if on else "true")
    if "X-GNOME-Autostart-enabled" in read_entry(path):
        write_key(path, "X-GNOME-Autostart-enabled", "true" if on else "false")


def cmd_add(app_id):
    src = find_app(app_id)
    if not src:
        sys.exit(f"app not found: {app_id}")
    os.makedirs(USER_DIR, exist_ok=True)
    dst = os.path.join(USER_DIR, os.path.basename(src))
    shutil.copyfile(src, dst)
    write_key(dst, "Hidden", "false")
    write_key(dst, "X-Material-Desktop-Added", "true")
    print(os.path.basename(dst))


def cmd_add_command(name, cmd):
    os.makedirs(USER_DIR, exist_ok=True)
    slug = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-") or "command"
    file = f"custom-{slug}.desktop"
    n = 2
    while os.path.exists(os.path.join(USER_DIR, file)):
        file = f"custom-{slug}-{n}.desktop"
        n += 1
    cmd = cmd.replace("\n", " ").strip()
    name = name.replace("\n", " ").strip()
    # Our runner uses X-Material-Desktop-Command as typed (through sh, so
    # pipes, && and $VARS work). Exec follows the desktop-file quoting
    # rules, for other desktops that read this folder.
    quoted = '"' + "".join("\\" + c if c in '"`$\\' else c for c in cmd) + '"'
    exe = ("sh -c " + quoted).replace("%", "%%").replace("\\", "\\\\")
    raw = cmd.replace("\\", "\\\\")
    with open(os.path.join(USER_DIR, file), "w", encoding="utf-8") as f:
        f.write("[Desktop Entry]\nType=Application\n"
                f"Name={name}\nComment={raw}\nExec={exe}\nIcon=utilities-terminal\n"
                f"X-Material-Desktop-Command={raw}\n"
                "X-Material-Desktop-Added=true\n")
    print(file)


def cmd_remove(file):
    path = os.path.join(USER_DIR, os.path.basename(file))
    if os.path.exists(path):
        os.remove(path)


def cmd_run(force):
    if os.path.exists(MARKER) and not force:
        return
    open(MARKER, "w").close()
    for i in entries():
        e = i["entry"]
        if not (applies_here(e) and enabled(e) and installed(e)) or conflicts(e):
            continue
        if e.get("Terminal", "false").lower() == "true":
            continue
        cmd = command(e)
        if not cmd:
            continue
        cwd = e.get("Path") or HOME
        try:
            subprocess.Popen(cmd, cwd=cwd if os.path.isdir(cwd) else HOME,
                             stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL, start_new_session=True)
            print("started", i["file"])
        except OSError as err:
            print("couldn't start", i["file"], err, file=sys.stderr)


def main():
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    if a[0] == "list":
        cmd_list()
    elif a[0] == "set" and len(a) == 3 and a[2] in ("on", "off"):
        cmd_set(a[1], a[2])
    elif a[0] == "add" and len(a) == 2:
        cmd_add(a[1])
    elif a[0] == "add-command" and len(a) == 3:
        cmd_add_command(a[1], a[2])
    elif a[0] == "remove" and len(a) == 2:
        cmd_remove(a[1])
    elif a[0] == "run":
        cmd_run("--force" in a)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
