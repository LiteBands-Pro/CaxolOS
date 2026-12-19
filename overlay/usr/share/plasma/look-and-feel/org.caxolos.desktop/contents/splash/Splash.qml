// CaxolOS login splash: flat #0f172a, white logo + wordmark and a Windows-11-style progress ring
// (one smooth white arc that grows and shrinks while it turns).
import QtQuick

Rectangle {
    id: root
    color: "#0f172a"

    // ksplashqml sets this as startup progresses; the ring does not need it.
    property int stage: 0

    Column {
        id: content
        anchors.centerIn: parent
        spacing: 28
        opacity: 0
        OpacityAnimator on opacity { from: 0; to: 1; duration: 300; running: true }   // short fade-in, then static

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "images/caxolos.svg"
            sourceSize: Qt.size(256, 256)
            width: 256
            height: 256
            smooth: true
        }
        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            source: "images/wordmark.png"
        }
        AnimatedSprite {
            // Windows-11-style progress ring: 90 pre-rendered frames in one sheet, 20 ms each (1.8 s loop)
            anchors.horizontalCenter: parent.horizontalCenter
            source: "images/spinner-sheet.png"
            width: 48; height: 48
            frameWidth: 48; frameHeight: 48
            frameCount: 90
            frameDuration: 20
            interpolate: false
            running: true
        }
    }
}
