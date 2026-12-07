pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Ryoku.Ui.Singletons

// A still of the 43PR card: the black panel, the search row and three apps with
// the first one selected.
Item {
    id: root

    property var settings: ({})
    signal editRequested(string key, var value)

    implicitWidth: 720
    implicitHeight: 250

    readonly property string face: "JetBrainsMono NF"
    readonly property var applications: ["Firefox", "Kitty", "Files"]

    Rectangle {
        anchors.fill: parent
        color: Tokens.paper
    }

    Rectangle {
        width: 420
        height: col.implicitHeight + 20
        anchors.centerIn: parent
        radius: 10
        color: Qt.rgba(0, 0, 0, 0.8)
        border.width: 1
        border.color: "#525252"

        ColumnLayout {
            id: col
            x: 10
            y: 10
            width: parent.width - 20
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                Layout.leftMargin: 15
                spacing: 12
                Text {
                    text: "\uf002"
                    color: "#ffffff"
                    font.family: root.face
                    font.pixelSize: 14
                    Accessible.ignored: true
                }
                Text {
                    Layout.fillWidth: true
                    text: I18n.tr("Search")
                    color: "#c2c2c2"
                    font.family: root.face
                    font.pixelSize: 13
                }
            }

            Repeater {
                model: root.applications
                delegate: Rectangle {
                    id: row
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    radius: 10
                    color: index === 0 ? Qt.rgba(1, 1, 1, 0.10) : "transparent"
                    border.width: index === 0 ? 1 : 0
                    border.color: Qt.rgba(1, 1, 1, 0.5)
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 52
                        text: row.modelData
                        color: "#ffffff"
                        font.family: root.face
                        font.pixelSize: 13
                    }
                }
            }
        }
    }
}
