.pragma library

function keyName(key, keypad) {
    if (key >= Qt.Key_A && key <= Qt.Key_Z) return String.fromCharCode(key);
    if (key >= Qt.Key_0 && key <= Qt.Key_9) return (keypad ? "KP_" : "") + String.fromCharCode(key);
    if (key >= Qt.Key_F1 && key <= Qt.Key_F35) return "F" + (key - Qt.Key_F1 + 1);
    // Niri matches shortcuts against the first configured layout (US here).
    const ru = "ЁЙЦУКЕНГШЩЗХЪФЫВАПРОЛДЖЭЯЧСМИТЬБЮ";
    const i = ru.indexOf(String.fromCharCode(key).toUpperCase());
    if (key < 65536 && i >= 0)
        return "grave Q W E R T Y U I O P bracketleft bracketright A S D F G H J K L semicolon apostrophe Z X C V B N M comma period".split(" ")[i];
    const names = {
        Return: "Return", Enter: "KP_Enter", Escape: "Escape", Space: "Space",
        Tab: "Tab", Backtab: "Tab", Backspace: "BackSpace", Delete: "Delete",
        Left: "Left", Right: "Right", Up: "Up", Down: "Down", Home: "Home",
        End: "End", PageUp: "Page_Up", PageDown: "Page_Down", Insert: "Insert",
        Print: "Print", Pause: "Pause", Menu: "Menu", CapsLock: "Caps_Lock",
        Minus: keypad ? "KP_Subtract" : "minus", Equal: "equal", Plus: keypad ? "KP_Add" : "equal",
        BracketLeft: "bracketleft", BracketRight: "bracketright", Backslash: "backslash",
        Slash: keypad ? "KP_Divide" : "slash", Asterisk: keypad ? "KP_Multiply" : "8",
        Comma: "comma", Period: keypad ? "KP_Decimal" : "period", Semicolon: "semicolon",
        Apostrophe: "apostrophe", QuoteLeft: "grave", VolumeUp: "XF86AudioRaiseVolume",
        VolumeDown: "XF86AudioLowerVolume", VolumeMute: "XF86AudioMute",
        MediaPlay: "XF86AudioPlay", MediaNext: "XF86AudioNext", MediaPrevious: "XF86AudioPrev",
        MonBrightnessUp: "XF86MonBrightnessUp", MonBrightnessDown: "XF86MonBrightnessDown"
    };
    for (const name in names) if (Qt["Key_" + name] === key) return names[name];
    return "";
}

function combination(key, mods) {
    const name = keyName(key, mods & Qt.KeypadModifier);
    if (!name) return "";
    const parts = [];
    if (mods & Qt.MetaModifier) parts.push("Mod");
    if (mods & Qt.ControlModifier) parts.push("Ctrl");
    if (mods & Qt.AltModifier) parts.push("Alt");
    if (mods & Qt.ShiftModifier) parts.push("Shift");
    return parts.concat(name).join("+");
}
