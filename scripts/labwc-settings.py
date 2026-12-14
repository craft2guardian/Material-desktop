#!/usr/bin/env python3
"""Read and change labwc settings for Material Desktop's Settings app.

Edits ~/.config/labwc/rc.xml (mouse, touchpad, keyboard, focus,
magnifier) and ~/.config/labwc/environment (keyboard layout, cursor),
keeping your comments and other settings, then asks labwc to reload.
The first time it changes rc.xml it saves a backup as
rc.xml.before-material-desktop.

usage:
  labwc-settings.py get                      print current values as JSON
  labwc-settings.py set KEY=VALUE [...]      change values, then reload
  labwc-settings.py merge STARTER_RC_XML     add Material Desktop's keybinds
                                             (and theme, if none) to yours

keys:
  mouse.naturalScroll mouse.leftHanded mouse.pointerSpeed mouse.accelProfile
  touchpad.tap touchpad.tapAndDrag touchpad.naturalScroll
  touchpad.disableWhileTyping touchpad.pointerSpeed touchpad.scrollMethod
  touchpad.clickMethod
  keyboard.repeatRate keyboard.repeatDelay keyboard.numlock
  focus.followMouse
  magnifier.width magnifier.height magnifier.keys (yes/no: Super+=/-/0)
  env.NAME  (e.g. env.XKB_DEFAULT_LAYOUT, env.XCURSOR_SIZE; empty removes)
"""
import json
import os
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET

CONFIG = os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), "labwc")
RC = os.path.join(CONFIG, "rc.xml")
ENV = os.path.join(CONFIG, "environment")
BACKUP = RC + ".before-material-desktop"

# key -> (section path, category or None, element)
LIBINPUT = {
    "mouse": "non-touch",
    "touchpad": "touchpad",
}
LIBINPUT_KEYS = {
    "naturalScroll", "leftHanded", "pointerSpeed", "accelProfile", "tap",
    "tapAndDrag", "disableWhileTyping", "scrollMethod", "clickMethod",
}
SIMPLE = {
    "keyboard.repeatRate": ("keyboard", "repeatRate"),
    "keyboard.repeatDelay": ("keyboard", "repeatDelay"),
    "keyboard.numlock": ("keyboard", "numlock"),
    "focus.followMouse": ("focus", "followMouse"),
    "magnifier.width": ("magnifier", "width"),
    "magnifier.height": ("magnifier", "height"),
}
MAGNIFIER_KEYS = [("W-equal", "ZoomIn"), ("W-minus", "ZoomOut"), ("W-0", "ToggleMagnify")]
ENV_KEYS = ["XKB_DEFAULT_LAYOUT", "XKB_DEFAULT_VARIANT", "XKB_DEFAULT_OPTIONS",
            "XCURSOR_THEME", "XCURSOR_SIZE"]


# --- rc.xml -------------------------------------------------------------

# Comments before <labwc_config> (ElementTree drops them; we keep them).
PROLOG = ""


def load_rc():
    global PROLOG
    if not os.path.exists(RC):
        root = ET.Element("labwc_config")
        return ET.ElementTree(root)
    with open(RC, encoding="utf-8") as f:
        text = f.read()
    start = text.find("<labwc_config")
    head = text[:start] if start > 0 else ""
    if head.lstrip().startswith("<?xml"):
        head = head[head.find("?>") + 2:]
    PROLOG = head.strip()
    parser = ET.XMLParser(target=ET.TreeBuilder(insert_comments=True))
    return ET.parse(RC, parser)


def child(parent, tag, create=False, **attrs):
    for c in parent.findall(tag):
        if all(c.get(k) == v for k, v in attrs.items()):
            return c
    if not create:
        return None
    c = ET.SubElement(parent, tag, attrs)
    return c


def libinput_device(root, category, create=False):
    li = child(root, "libinput", create)
    if li is None:
        return None
    return child(li, "device", create, category=category)


def set_text(parent, tag, value):
    el = child(parent, tag, create=True)
    el.text = str(value)


def get_text(parent, tag):
    if parent is None:
        return None
    el = parent.find(tag)
    return el.text.strip() if el is not None and el.text else None


def magnifier_keys_present(root):
    kb = root.find("keyboard")
    if kb is None:
        return False
    actions = {a.get("name") for k in kb.findall("keybind") for a in k.findall("action")}
    return "ZoomIn" in actions


def ensure_default_keybinds(kb):
    """If a <keyboard> has no keybinds of its own, labwc uses its built-in
    ones. Adding even one keybind would replace them all, so put
    <default /> in first to keep them."""
    if kb.find("default") is None and kb.find("keybind") is None:
        kb.insert(0, ET.Element("default"))


def set_magnifier_keys(root, on):
    kb = child(root, "keyboard", create=True)
    if on:
        ensure_default_keybinds(kb)
    for k in list(kb.findall("keybind")):
        if any(a.get("name") in ("ZoomIn", "ZoomOut", "ToggleMagnify") for a in k.findall("action")):
            kb.remove(k)
    if on:
        for key, action in MAGNIFIER_KEYS:
            kbind = ET.SubElement(kb, "keybind", {"key": key})
            ET.SubElement(kbind, "action", {"name": action})


def save_rc(tree):
    os.makedirs(CONFIG, exist_ok=True)
    if os.path.exists(RC) and not os.path.exists(BACKUP):
        shutil.copy2(RC, BACKUP)
    ET.indent(tree, space="  ")
    body = ET.tostring(tree.getroot(), encoding="unicode")
    tmp = RC + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write('<?xml version="1.0"?>\n')
        if PROLOG:
            f.write(PROLOG + "\n")
        f.write(body + "\n")
    os.replace(tmp, RC)


# --- environment ----------------------------------------------------------

def load_env():
    if not os.path.exists(ENV):
        return []
    with open(ENV) as f:
        return f.read().splitlines()


def env_get(lines, name):
    for line in lines:
        s = line.strip()
        if s.startswith(name + "="):
            return s.split("=", 1)[1].strip().strip('"')
    return None


def env_set(lines, name, value):
    out = [l for l in lines if not l.strip().startswith(name + "=")]
    if value != "":
        out.append(f"{name}={value}")
    return out


def save_env(lines):
    os.makedirs(CONFIG, exist_ok=True)
    tmp = ENV + ".tmp"
    with open(tmp, "w") as f:
        f.write("\n".join(lines).rstrip("\n") + "\n")
    os.replace(tmp, ENV)


# --- commands -------------------------------------------------------------

def cmd_get():
    root = load_rc().getroot()
    out = {}
    for prefix, category in LIBINPUT.items():
        dev = libinput_device(root, category)
        default = libinput_device(root, "default")
        for key in sorted(LIBINPUT_KEYS):
            v = get_text(dev, key)
            if v is None:
                v = get_text(default, key)
            if v is not None:
                out[f"{prefix}.{key}"] = v
    for key, (section, tag) in SIMPLE.items():
        v = get_text(root.find(section), tag)
        if v is not None:
            out[key] = v
    out["magnifier.keys"] = "yes" if magnifier_keys_present(root) else "no"
    env = load_env()
    for name in ENV_KEYS:
        v = env_get(env, name)
        if v is not None:
            out["env." + name] = v
    print(json.dumps(out))


def cmd_set(pairs):
    tree = load_rc()
    root = tree.getroot()
    env = load_env()
    rc_changed = env_changed = False

    for pair in pairs:
        if "=" not in pair:
            sys.exit(f"bad argument: {pair}")
        key, value = pair.split("=", 1)
        if key.startswith("env."):
            name = key[4:]
            if name not in ENV_KEYS:
                sys.exit(f"unknown setting: {key}")
            env = env_set(env, name, value)
            env_changed = True
        elif key == "magnifier.keys":
            set_magnifier_keys(root, value == "yes")
            rc_changed = True
        elif key in SIMPLE:
            section, tag = SIMPLE[key]
            set_text(child(root, section, create=True), tag, value)
            rc_changed = True
        elif "." in key and key.split(".", 1)[0] in LIBINPUT and key.split(".", 1)[1] in LIBINPUT_KEYS:
            prefix, tag = key.split(".", 1)
            set_text(libinput_device(root, LIBINPUT[prefix], create=True), tag, value)
            rc_changed = True
        else:
            sys.exit(f"unknown setting: {key}")

    if rc_changed:
        save_rc(tree)
    if env_changed:
        save_env(env)
    # Reload labwc (harmless if labwc isn't running).
    try:
        subprocess.run(["labwc", "--reconfigure"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass


def keybind_sig(k):
    """What a keybind does, for comparing two of them."""
    return [(a.get("name"), a.get("command")) for a in k.findall("action")]


def is_ours(k):
    return any("material-desktop" in (a.get("command") or "") for a in k.findall("action"))


def cmd_merge(template_path):
    """Add Material Desktop's keybinds (and theme, if you have none) from
    the starter rc.xml to yours, without overriding your own bindings."""
    template = ET.parse(template_path).getroot()
    tree = load_rc()
    root = tree.getroot()
    changed = False
    added, kept, removed = [], [], []

    tkb = template.find("keyboard")
    if tkb is not None:
        kb = child(root, "keyboard", create=True)
        wanted = {(k.get("key"), k.get("onRelease", "no")): k for k in tkb.findall("keybind")}

        # Remove Material Desktop bindings that are no longer in the
        # template (e.g. a shortcut that has moved to another key).
        for k in list(kb.findall("keybind")):
            if is_ours(k) and (k.get("key"), k.get("onRelease", "no")) not in wanted:
                kb.remove(k)
                removed.append(k.get("key"))
                changed = True

        have = {(k.get("key"), k.get("onRelease", "no")): k for k in kb.findall("keybind")}
        for sig, tk in wanted.items():
            mine = have.get(sig)
            if mine is None:
                ensure_default_keybinds(kb)
                kb.append(tk)
                added.append(sig[0])
                changed = True
            elif keybind_sig(mine) != keybind_sig(tk):
                kept.append(sig[0])

    # Theme: only if you haven't chosen one.
    ttheme = template.find("theme")
    theme = root.find("theme")
    if ttheme is not None and (theme is None or get_text(theme, "name") is None):
        if theme is not None:
            root.remove(theme)
        root.insert(0, ttheme)
        added.append("theme Material-desktop")
        changed = True

    if changed:
        save_rc(tree)
        try:
            subprocess.run(["labwc", "--reconfigure"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except OSError:
            pass
    print(json.dumps({"added": added, "kept": kept, "removed": removed}))


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ("get", "set", "merge"):
        sys.exit(__doc__)
    if sys.argv[1] == "get":
        cmd_get()
    elif sys.argv[1] == "merge":
        if len(sys.argv) != 3:
            sys.exit("usage: labwc-settings.py merge STARTER_RC_XML")
        cmd_merge(sys.argv[2])
    else:
        cmd_set(sys.argv[2:])


if __name__ == "__main__":
    main()
