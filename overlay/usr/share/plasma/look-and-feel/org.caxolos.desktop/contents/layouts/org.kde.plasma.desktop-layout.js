// CaxolOS default layout (Task 15). Plasma runs this once, on first login,
// when the user has no plasma-org.kde.plasma.desktop-appletsrc yet.

// --- wallpaper ---
for (const desktop of desktopsForActivity(currentActivity())) {
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", "file:///usr/share/wallpapers/CaxolOS");
}

// --- single taskbar: fit content, centered, hides when a window touches it ---
const panel = new Panel;
panel.location = "bottom";
panel.height = 30;
panel.floating = false;
panel.lengthMode = "fit";
panel.alignment = "center";
panel.hiding = "dodgewindows";
// translucent for KWin blur; libplasma drops its translucent SVGs when blur is inactive
try { panel.opacity = "translucent"; } catch (e) {}

const launcher = panel.addWidget("org.kde.plasma.kickoff");
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", "caxolos");               // CaxolOS logo SVG (hicolor/scalable)

const tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("fill", false);
tasks.writeConfig("launchers", [
    "applications:org.kde.dolphin.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:org.kde.kate.desktop",
    "applications:brave-browser.desktop",
    "applications:org.kde.spectacle.desktop",
]);

panel.addWidget("org.kde.plasma.systemtray");

const clock = panel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", false);
clock.writeConfig("autoFontAndSize", false);
clock.writeConfig("fontFamily", "JetBrains Mono");
clock.writeConfig("fontStyleText", "Regular");
clock.writeConfig("fontWeight", 400);
clock.writeConfig("fontSize", 10);
