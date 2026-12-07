import QtQuick
import QtQuick.Window
import SddmComponents 2.0

// 43PR greeter: SDDM login screen in the 43PR monochrome look.
// Runs under sddm-greeter and under Ryoku's qylock host (both provide `sddm`).
Rectangle {
    id: root

    property date now: new Date()
    readonly property real s: Math.max(0.6, Screen.height / 1080)
    property string errorMessage: ""
    property int sessionIndex: (typeof sessionModel !== "undefined" && sessionModel.lastIndex >= 0)
        ? sessionModel.lastIndex : 0
    property int userIndex: (typeof userModel !== "undefined" && userModel.lastIndex >= 0)
        ? userModel.lastIndex : 0
    readonly property string userName: (typeof userModel !== "undefined" && userModel.lastUser)
        ? userModel.lastUser : "user"

    width: Screen.width
    height: Screen.height
    color: "#000000"

    Image {
        anchors.fill: parent
        source: "bg.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.62) }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Timer {
        id: errTimer
        interval: 2500
        onTriggered: root.errorMessage = ""
    }

    ListView {
        id: sessionHelper
        model: typeof sessionModel !== "undefined" ? sessionModel : null
        currentIndex: root.sessionIndex
        opacity: 0
        width: 1
        height: 1
        z: -100
        delegate: Item { width: 1; height: 1 }
    }
    ListView {
        id: userHelper
        model: typeof userModel !== "undefined" ? userModel : null
        currentIndex: root.userIndex
        opacity: 0
        width: 1
        height: 1
        z: -100
        delegate: Item {
            width: 1
            height: 1
            property string uLogin: model.name || ""
        }
    }

    Connections {
        target: typeof sddm !== "undefined" ? sddm : null
        function onLoginFailed() {
            root.errorMessage = "Authentication failed"
            pwd.text = ""
            errTimer.start()
            pwd.forceActiveFocus()
        }
    }

    Timer {
        interval: 300
        running: true
        onTriggered: pwd.forceActiveFocus()
    }

    function doLogin() {
        if (pwd.text === "")
            return
        const user = (userHelper.currentItem && userHelper.currentItem.uLogin)
            ? userHelper.currentItem.uLogin : root.userName
        if (typeof sddm !== "undefined")
            sddm.login(user, pwd.text, root.sessionIndex)
    }

    function timeText(d) {
        return Qt.formatDateTime(d, "HH:mm")
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 150 * root.s
        spacing: 18 * root.s

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeText(root.now)
            color: "#ffffff"
            font.family: "JetBrainsMono NF"
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(128 * root.s)
            renderType: Text.NativeRendering
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(root.now, "dddd, MMMM dd, yyyy")
            color: "#c2c2c2"
            font.family: "JetBrainsMono NF"
            font.pixelSize: Math.round(20 * root.s)
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 430 * root.s
        spacing: 14 * root.s

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.userName
            color: "#8b93a7"
            font.family: "JetBrainsMono NF"
            font.pixelSize: Math.round(14 * root.s)
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320 * root.s
            height: 52 * root.s
            radius: 12
            color: Qt.rgba(1, 1, 1, 0.06)
            border.width: 1
            border.color: root.errorMessage !== "" ? "#ff003c" : (pwd.activeFocus ? "#ffffff" : "#2a2a2a")

            TextInput {
                id: pwd
                anchors.fill: parent
                anchors.leftMargin: 18 * root.s
                anchors.rightMargin: 18 * root.s
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignHCenter
                color: "#ffffff"
                selectionColor: "#ffffff"
                selectedTextColor: "#000000"
                font.family: "JetBrainsMono NF"
                font.pixelSize: Math.round(18 * root.s)
                echoMode: TextInput.Password
                passwordCharacter: "\u25CF"
                passwordMaskDelay: 0
                focus: true
                onAccepted: root.doLogin()
                onTextChanged: if (root.errorMessage !== "") root.errorMessage = ""

                Text {
                    anchors.centerIn: parent
                    visible: pwd.text.length === 0
                    text: "password"
                    color: "#4a4a4a"
                    font.family: "JetBrainsMono NF"
                    font.pixelSize: Math.round(15 * root.s)
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.errorMessage
            color: "#ff003c"
            font.family: "JetBrainsMono NF"
            font.pixelSize: Math.round(13 * root.s)
        }
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 36 * root.s
        spacing: 22 * root.s

        Text {
            text: "\u23FB"
            color: "#6f6f6f"
            font.pixelSize: Math.round(18 * root.s)
            MouseArea {
                anchors.fill: parent
                onClicked: if (typeof sddm !== "undefined") sddm.powerOff()
            }
        }
        Text {
            text: "\u21BB"
            color: "#6f6f6f"
            font.pixelSize: Math.round(18 * root.s)
            MouseArea {
                anchors.fill: parent
                onClicked: if (typeof sddm !== "undefined") sddm.reboot()
            }
        }
    }

    Component.onCompleted: {
        if (typeof keyboard !== "undefined")
            keyboard.numLock = true
        pwd.forceActiveFocus()
    }
}
