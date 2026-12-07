pragma Singleton
import QtQuick
import Quickshell

// 43PR's Theme.qml, cut to what the bar reads. The palette is the default
// 43PR theme (themes/default.toml through templates/quickshell-theme.json).
// Left out: the hub settings file, Hyprland border colours and cursor restore,
// which belong to 43PR's own shell, not to the bar.
QtObject {
    id: root

    property int radius: 10
    // 43PR asks for "JetBrains Mono"; Ryoku ships the Nerd Font build of it.
    property string fontFamily: "JetBrainsMono NF"
    property string iconFont: "JetBrainsMono NF"
    property FontLoader tablerLoader: FontLoader {
        source: Qt.resolvedUrl("fonts/TablerIconsBar.ttf")
    }
    property string tablerFont: tablerLoader.name
    readonly property int animFast: 100
    readonly property int animMed: 200
    readonly property int animSlow: 280

    property real bgAlpha: 0.7
    property real borderOpacity: 1.0

    property color bg: alpha("#000000", bgAlpha)
    property color text: "#ffffff"
    property color textDim: "#c2c2c2"
    property color danger: "#ff003c"
    property color accentSolid: "#ffffff"
    property color accent: alpha(accentSolid, borderOpacity)
    property color accent2: "#ffffff"
    property color border: "#525252"
    property color bgPanel: "#050505"
    property color bgCard: "#0d0d0d"
    property color borderAccent: "#2a2a2a"
    property color textFaint: "#4a4a4a"
    property color ok: "#00ff9c"
    property color trackBg: "#161616"

    function alpha(c, a) {
        const q = Qt.color(c);
        return Qt.rgba(q.r, q.g, q.b, a);
    }
}
