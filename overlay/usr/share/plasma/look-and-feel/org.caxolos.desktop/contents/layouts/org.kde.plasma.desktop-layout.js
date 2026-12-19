// CaxolOS default layout (Task 15). Plasma runs this once, on first login,
// when the user has no plasma-org.kde.plasma.desktop-appletsrc yet.

// --- wallpaper ---
for (const desktop of desktopsForActivity(currentActivity())) {
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", "file:///usr/share/wallpapers/CaxolOS");
}

// --- floating top bar: launcher, pager | centered clock | compact tray ---
const top = new Panel;
top.location = "top";
top.height = Math.round(gridUnit * 1.8);
top.floating = true;
top.lengthMode = "fill";
top.hiding = "none";
try { top.opacity = "opaque"; } catch (e) {}

const launcher = top.addWidget("org.kde.plasma.kickoff");
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", "caxolos");               // Task 17: CaxolOS logo on the launcher
top.addWidget("org.kde.plasma.pager");
top.addWidget("org.kde.plasma.panelspacer");          // expanding by default
const clock = top.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", "false");
top.addWidget("org.kde.plasma.panelspacer");
top.addWidget("org.kde.plasma.systemtray");

// --- floating bottom dock, hides when a window touches it (Dodge Windows) ---
const dock = new Panel;
dock.location = "bottom";
dock.height = Math.round(gridUnit * 2.7);
dock.floating = true;
dock.lengthMode = "fit";
dock.alignment = "center";
dock.hiding = "dodgewindows";
try { dock.opacity = "opaque"; } catch (e) {}

const tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("fill", false);
tasks.writeConfig("launchers", [
    "applications:org.kde.dolphin.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:org.kde.kate.desktop",
    "applications:brave-browser.desktop",
    "applications:org.kde.spectacle.desktop",
]);
