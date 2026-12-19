import QtQuick 2.0;
import calamares.slideshow 1.0;

// Static, no timers: keeps the CPU free for the file copy on old hardware.
Presentation {
    id: presentation
    Slide {
        Rectangle { anchors.fill: parent; color: "#0f172a" }
        Image {
            id: logo
            source: "logo.png"
            width: 160; height: 160
            fillMode: Image.PreserveAspectFit
            anchors.centerIn: parent
        }
        Text {
            anchors.horizontalCenter: logo.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: 16
            text: "Installing CaxolOS..."
            color: "#38bdf8"
            font.pixelSize: 22
        }
    }
    function onActivate() {}
    function onLeave() {}
}
