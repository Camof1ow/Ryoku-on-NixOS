pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import "../.." as Pill
import shell.services
import "../../../../components"
import "../../../../services/lib/calendar.js" as CalendarModel
import Ryoku.Ui.Singletons

// Calendar-only embed: the calendar grid from MenuClock, without the weather
// section, plus the events (Events service) of the picked day, today by
// default. MenuClock stacks it above MenuWeather.
Item {
    id: root

    property real s: 1
    property bool open: false

    readonly property var loc: Qt.locale()
    readonly property int weekStart: root.loc.firstDayOfWeek % 7

    implicitHeight: calCard.implicitHeight

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
        enabled: root.open
    }

    readonly property date today: clock.date
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()
    property int rollKey: -1
    onTodayChanged: {
        const k = root.today.getFullYear() * 10000 + root.today.getMonth() * 100 + root.today.getDate();
        if (k !== root.rollKey) {
            root.rollKey = k;
            root.viewYear = root.today.getFullYear();
            root.viewMonth = root.today.getMonth();
        }
    }

    readonly property int offset: {
        const firstDow = new Date(root.viewYear, root.viewMonth, 1).getDay();
        return (firstDow - root.weekStart + 7) % 7;
    }
    readonly property int monthLen: new Date(root.viewYear, root.viewMonth + 1, 0).getDate()
    readonly property int prevMonthLen: new Date(root.viewYear, root.viewMonth, 0).getDate()
    readonly property int rows: Math.ceil((offset + monthLen) / 7)

    // The day whose events show below the grid: a clicked day, else today.
    property string selectedKey: ""
    readonly property string todayKey: CalendarModel.dateKey(root.today.getFullYear(), root.today.getMonth(), root.today.getDate())
    readonly property string activeKey: root.selectedKey !== "" ? root.selectedKey : root.todayKey
    onOpenChanged: if (open) root.selectedKey = ""
    function prettyDate(key) {
        const p = key.split("-");
        return p.length === 3 ? root.loc.toString(new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2])), "ddd d MMM") : "";
    }

    function shiftMonth(delta) {
        let m = root.viewMonth + delta;
        let y = root.viewYear;
        while (m < 0)  { m += 12; y -= 1; }
        while (m > 11) { m -= 12; y += 1; }
        root.viewMonth = m;
        root.viewYear = y;
    }

    function isToday(day) {
        return day === root.today.getDate()
            && root.viewMonth === root.today.getMonth()
            && root.viewYear === root.today.getFullYear();
    }

    Rectangle {
        id: calCard
        width: root.width
        radius: Theme.radiusWidget
        color: Theme.surface
        border.width: Theme.borderWidth
        border.color: Theme.outline
        implicitHeight: cal.implicitHeight + 2 * (10 * root.s)
        SumiEdge {}

        Column {
            id: cal
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10 * root.s
            spacing: 6 * root.s

            // Month nav header
            Item {
                width: parent.width
                height: 28 * root.s

                GlyphIcon {
                    id: prevNav
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18 * root.s; height: 18 * root.s
                    name: "chevron-left"
                    color: Theme.inkOn(Theme.effectiveSurface, prevArea.containsMouse ? Theme.onSurface : Theme.onSurfaceVariant, 3.0)
                    stroke: 1.8
                    MouseArea {
                        id: prevArea
                        anchors.fill: parent; anchors.margins: -6 * root.s
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.shiftMonth(-1)
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: root.loc.standaloneMonthName(root.viewMonth, Locale.LongFormat) + " " + root.viewYear
                    color: Theme.inkOn(Theme.effectiveSurface, Theme.onSurface)
                    font.family: Theme.fontPrimary
                    font.pixelSize: Theme.fontMd * root.s
                    font.weight: Font.Bold
                }
                GlyphIcon {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18 * root.s; height: 18 * root.s
                    name: "chevron-right"
                    color: Theme.inkOn(Theme.effectiveSurface, nextArea.containsMouse ? Theme.onSurface : Theme.onSurfaceVariant, 3.0)
                    stroke: 1.8
                    MouseArea {
                        id: nextArea
                        anchors.fill: parent; anchors.margins: -6 * root.s
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.shiftMonth(1)
                    }
                }
            }

            // Weekday header row
            Row {
                id: weekdays
                width: parent.width
                Repeater {
                    model: 7
                    delegate: Item {
                        required property int index
                        width: weekdays.width / 7
                        height: 18 * root.s
                        Text {
                            anchors.centerIn: parent
                            text: root.loc.standaloneDayName((root.weekStart + parent.index) % 7, Locale.NarrowFormat)
                            color: Theme.inkOn(Theme.effectiveSurface, Theme.onSurfaceVariant, 3.0)
                            font.family: Theme.fontPrimary
                            font.pixelSize: Theme.fontSm * root.s
                            font.weight: Font.Medium
                        }
                    }
                }
            }

            // Day grid
            Grid {
                id: dayGrid
                width: parent.width
                columns: 7
                rowSpacing: 2 * root.s
                columnSpacing: 0

                Repeater {
                    model: root.rows * 7
                    delegate: Item {
                        id: cell
                        required property int index
                        readonly property int dayNum: index - root.offset + 1
                        readonly property bool inMonth: dayNum >= 1 && dayNum <= root.monthLen
                        readonly property bool current: inMonth && root.isToday(dayNum)
                        readonly property int ghostNum: dayNum < 1
                            ? root.prevMonthLen + dayNum
                            : dayNum - root.monthLen
                        readonly property string key: inMonth ? CalendarModel.dateKey(root.viewYear, root.viewMonth, dayNum) : ""
                        readonly property bool picked: inMonth && key === root.selectedKey && !current
                        width: dayGrid.width / 7
                        height: 26 * root.s

                        Rectangle {
                            anchors.centerIn: parent
                            width: 24 * root.s; height: 24 * root.s
                            radius: Theme.radiusWidget
                            visible: cell.picked
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.primary
                        }
                        // a dot under days that hold events
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            width: 3 * root.s; height: 3 * root.s
                            radius: width / 2
                            visible: cell.inMonth && !cell.current && Events.hasEvents(cell.key)
                            color: Theme.primary
                        }
                        MouseArea {
                            anchors.fill: parent
                            enabled: cell.inMonth
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedKey = cell.key
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 24 * root.s; height: 24 * root.s
                            radius: Theme.radiusWidget
                            visible: cell.current
                            color: Theme.primary
                        }
                        Text {
                            anchors.centerIn: parent
                            text: cell.inMonth ? cell.dayNum : cell.ghostNum
                            color: cell.current ? Theme.inkOn(Theme.primary, Theme.onPrimary, 3.0)
                                : cell.inMonth ? Theme.inkOn(Theme.effectiveSurface, Theme.onSurface)
                                               : Theme.inkOn(Theme.effectiveSurface, Theme.onSurfaceVariant, 3.0)
                            opacity: cell.inMonth ? 1.0 : 0.4
                            font.family: Theme.fontPrimary
                            font.pixelSize: Theme.fontSm * root.s
                            font.weight: cell.current ? Font.Bold : Font.Normal
                        }
                    }
                }
            }

            // Events of the active day: list, remove, and a one-line add
            // ("09:30 standup" puts the leading time on the entry).
            Column {
                id: eventsCol
                width: parent.width
                spacing: 6 * root.s

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.outlineVariant
                }

                Text {
                    text: root.prettyDate(root.activeKey)
                    color: Theme.inkOn(Theme.effectiveSurface, Theme.onSurfaceVariant, 3.0)
                    font.family: Theme.fontPrimary
                    font.pixelSize: 10 * root.s
                    font.weight: Font.DemiBold
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing: 0.8 * root.s
                }

                Repeater {
                    model: Events.forDate(root.activeKey)

                    Row {
                        id: evRow
                        required property var modelData
                        readonly property bool hasRange: !!(evRow.modelData.endTime && evRow.modelData.endTime.length > 0)
                        width: eventsCol.width
                        height: 20 * root.s
                        spacing: 8 * root.s

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: evRow.hasRange ? 72 * root.s : 36 * root.s
                            text: evRow.modelData.time && evRow.modelData.time.length > 0
                                ? (evRow.hasRange ? evRow.modelData.time + "-" + evRow.modelData.endTime : evRow.modelData.time)
                                : I18n.tr("all")
                            color: Theme.inkOn(Theme.effectiveSurface, Theme.onSurfaceVariant, 3.0)
                            font.family: Theme.fontPrimary
                            font.pixelSize: 10 * root.s
                            font.features: { "tnum": 1 }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - (evRow.hasRange ? 72 : 36) * root.s - delBtn.width - 16 * root.s
                            text: evRow.modelData.text
                            elide: Text.ElideRight
                            color: Theme.inkOn(Theme.effectiveSurface, Theme.onSurface)
                            font.family: Theme.fontPrimary
                            font.pixelSize: 11 * root.s
                        }

                        Rectangle {
                            id: delBtn
                            anchors.verticalCenter: parent.verticalCenter
                            width: 18 * root.s
                            height: 18 * root.s
                            radius: Theme.radiusWidget
                            color: delArea.containsMouse ? Theme.frameBg : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: "\u00d7"
                                color: Theme.inkOn(Theme.effectiveSurface, delArea.containsMouse ? Theme.primary : Theme.onSurfaceVariant, 3.0)
                                font.family: Theme.fontPrimary
                                font.pixelSize: 14 * root.s
                            }

                            MouseArea {
                                id: delArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Events.remove(evRow.modelData.id)
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 26 * root.s
                    radius: Theme.radiusWidget
                    color: addField.activeFocus ? Theme.frameBg : Qt.rgba(Theme.onSurface.r, Theme.onSurface.g, Theme.onSurface.b, 0.03)
                    border.width: 1
                    border.color: addField.activeFocus ? Theme.frameBorder : Theme.outlineVariant

                    TextField {
                        id: addField
                        anchors.fill: parent
                        anchors.leftMargin: 9 * root.s
                        anchors.rightMargin: 9 * root.s
                        verticalAlignment: TextInput.AlignVCenter
                        background: null
                        padding: 0
                        color: Theme.inkOn(Theme.effectiveSurface, Theme.onSurface)
                        font.family: Theme.fontPrimary
                        font.pixelSize: 11 * root.s
                        placeholderText: I18n.tr("Add for this day (e.g. 09:30 standup)")
                        placeholderTextColor: Theme.inkOn(Theme.effectiveSurface, Theme.onSurfaceVariant, 3.0)
                        selectByMouse: true
                        selectionColor: Theme.primary
                        onAccepted: {
                            if (Events.addEntry(root.activeKey, text))
                                text = "";
                        }
                        Keys.onEscapePressed: { addField.text = ""; addField.focus = false; }
                    }
                }
            }
        }
    }
}
