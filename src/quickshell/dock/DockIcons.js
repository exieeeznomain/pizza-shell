.pragma library

// Values are paths relative to src/assets/dock-icons. Prefer Dark variants when available.
const icons = {
    "iconic/Antigravity": ["google-antigravity"],
    "bobjoerules/Inkscape": ["org.inkscape.inkscape"],
    "bobjoerules/Android Studio": ["android-studio", "com.google.android.studio", "jetbrains-studio"],
    "bobjoerules/DaVinci Resolve": ["resolve", "davinci-resolve"],
    "tahoe-macosicons/Terminal": ["kitty", "org.gnome.terminal", "org.kde.konsole", "alacritty", "com.mitchellh.ghostty", "foot", "wezterm"],
    "iconic/Finder": ["ski", "files", "org.gnome.nautilus", "thunar", "org.kde.dolphin", "system-file-manager", "nemo", "pcmanfm"],
    "tahoe-macosicons/Activity Monitor": ["io.missioncenter.missioncenter", "missioncenter", "org.gnome.systemmonitor", "utilities-system-monitor", "org.kde.plasma-systemmonitor"],
    "tahoe-macosicons/Calculator": ["org.gnome.calculator", "kcalc", "accessories-calculator"],
    "tahoe-macosicons/Preview": ["org.gnome.loupe", "org.kde.gwenview", "org.gnome.evince"],
    "tahoe-macosicons/Weather": ["org.gnome.weather"],
    "tahoe-macosicons/Maps": ["org.gnome.maps"],
    "tahoe-macosicons/Screenshot": ["org.kde.spectacle", "flameshot"],
    "tahoe-macosicons/Mail": ["thunderbird", "org.mozilla.thunderbird"],
    "tahoe-macosicons/Music": ["org.gnome.music", "org.kde.elisa"],
    "tahoe-macosicons/App Store": ["org.gnome.software", "org.kde.discover"],
    "tahoe/Settings": ["preferences-system", "systemsettings", "org.gnome.settings"],
    "iconic/Telegram": ["org.telegram.desktop", "org.telegram", "telegram-desktop"],
    "bobjoerules/Discord": ["vesktop", "dev.vencord.vesktop", "com.discordapp.discord", "discord-canary"],
    "bobjoerules/Firefox": ["org.mozilla.firefox", "firefox-esr", "firefox-developer-edition"],
    "tahoe/Google Chrome": ["google-chrome", "com.google.chrome", "google-chrome-stable"],
    "tahoe/Visual Studio Code": ["code", "com.visualstudio.code", "vscode"],
    "bobjoerules/Spotify": ["com.spotify.client"],
    "bobjoerules/Steam": ["com.valvesoftware.steam"],
    "tahoe/OBS Studio": ["obs", "com.obsproject.studio"],
    "tahoe/VLC": ["org.videolan.vlc"],
    "tahoe/Microsoft Edge": ["microsoft-edge", "com.microsoft.edge"],
    "tahoe/Clock": ["org.gnome.clocks"],
    "tahoe/Calendar": ["org.gnome.calendar"],
    "tahoe/TextEdit": ["org.gnome.texteditor", "org.kde.kate", "gedit"],
    "tahoe/Claude": [],
    "tahoe/WhatsApp": [],
    "extra/ChatGPT": [],
    "extra/Proton VPN": ["protonvpn", "protonvpn-app"],
    "extra/CapCut": []
};
const byId = Object.create(null);
for (const path of Object.keys(icons)) {
    byId[path.split("/")[1].toLowerCase()] = path;
    for (const alias of icons[path]) byId[alias] = path;
}

function defaultArt(model) {
    const icon = String(model.icon || "");
    if (icon.startsWith("/") || icon.includes("://")) return "";
    for (const value of [icon, model.desktop_id, model.name]) {
        const key = String(value || "").toLowerCase();
        const path = byId[key] || byId[key.replace(/\.desktop$/, "")];
        if (path) return path;
    }
    return "";
}

const styles = ["dark", "light", "classic", "system"];
const classic = ["Terminal", "Finder", "Activity Monitor"];
const glass = ["Firefox", "Steam", "Inkscape"];
const colorful = ["Firefox", "Discord", "Spotify", "Steam", "Telegram", "Google Chrome"];

function appKey(app) {
    const id = String(app.desktop_id || app.icon || app.name || "").toLowerCase();
    // Telegram's application ID itself ends in ".desktop".
    return id === "org.telegram.desktop" ? id : id.replace(/\.desktop$/, "");
}

function artwork(app, style) {
    const base = defaultArt(app);
    if (!base || style === "system") return "";
    const name = base.split("/")[1];
    if (style === "dark") return base;
    if (glass.includes(name) && (style === "darkglass" || style === "lightglass"))
        return "variants/" + name + "-" + style;
    if (style === "classic") {
        if (classic.includes(name)) return "variants/" + name + "-classic";
        if (colorful.includes(name)) return "tahoe/" + name;
    }
    if (style === "extra" && ["Firefox", "Discord", "Google Chrome"].includes(name))
        return "extra/" + name;
    if (base.startsWith("bobjoerules/")) return "variants/" + name + "-light";
    if (name === "Antigravity") return "";
    if (classic.includes(name) || name === "Telegram") return "tahoe/" + name;
    return base;
}

function variantFor(app, style, overrides, pack) {
    const key = appKey(app);
    if (overrides?.[key]) return overrides[key];
    if (style === "MacTahoe" || style === "WhiteSur" || style === "McMojave") return pack?.[key] || "system";
    return style || "dark";
}

function lookup(app, style, overrides, paths, pack) {
    const variant = variantFor(app, style, overrides, pack);
    if (/^online-[a-f0-9]{64}$/.test(variant))
        return paths.stateDir + "/dock-icons/" + variant + ".png";
    const art = artwork(app, variant);
    return art ? paths.srcDir + "/assets/dock-icons/" + art + ".png" : "";
}

function choices(app) {
    const seen = new Set();
    return styles.concat(["darkglass", "lightglass", "extra"]).filter(style => {
        const art = artwork(app, style);
        if ((!art && style !== "system") || seen.has(art)) return false;
        seen.add(art);
        return true;
    });
}
