//@ pragma UseQApplication

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import shell.services

// The 43PR launcher (43PR/dotfiles .config/quickshell/AppLauncher.qml) on the
// Ryoku launcher contract: a monochrome card with prefix-ranked apps (recently
// launched first, `>` runs a shell command) and a clipboard mode on Tab that
// reads Ryoku's clipboard history. The card can be dragged; a double-click puts
// it back in the centre. The Hyprland opacity mode is left out: it drove a
// Hyprland-only script.
Scope {
    id: root

    // 43PR default theme (themes/default.toml through quickshell-theme.json).
    readonly property color cBg: Qt.rgba(0, 0, 0, 0.8)
    readonly property color cText: "#ffffff"
    readonly property color cTextDim: "#c2c2c2"
    readonly property color cAccent: "#ffffff"
    readonly property color cBorder: "#525252"
    readonly property string font: "JetBrainsMono NF"
    readonly property int animMed: 200
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    // AppLauncher.qml defaults.
    readonly property int cardW: 420
    readonly property int lines: 3
    readonly property int typingLines: 4
    readonly property int itemH: 44
    readonly property int iconSize: 24
    readonly property int rad: 10
    readonly property int inputH: 38

    readonly property var modes: ["apps", "clipboard"]
    readonly property var modeGlyphs: ({ apps: "\uf002", clipboard: "\uf0ea" })

    // ── state ───────────────────────────────────────────────────────────────
    property bool open: false
    readonly property bool shown: open
    property string mode: "apps"
    property string query: ""
    property string monitor: ""
    property int sel: 0
    readonly property int visibleRows: {
        const base = query.trim() === "" ? root.lines : root.typingLines;
        return Math.max(1, Math.min(base, results.length));
    }

    function show(mon) {
        root.monitor = mon || "";
        root.query = "";
        root.mode = "apps";
        root.sel = 0;
        root.open = true;
    }
    function hide() { root.open = false; }
    function setMode(m) {
        if (root.modes.indexOf(m) < 0)
            return;
        root.mode = m;
        root.query = "";
    }
    function cycleMode(d) {
        setMode(root.modes[(root.modes.indexOf(root.mode) + d + root.modes.length) % root.modes.length]);
    }
    function move(d) {
        const n = root.results.length;
        if (n === 0)
            return;
        const j = root.sel + d;
        root.sel = (j % n + n) % n;
    }

    // Launch history and the dragged card offset, kept across sessions.
    FileView {
        id: stateFile
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/ryoku/launcher-43pr.json"
        printErrors: false
        atomicWrites: true
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter(); }
        JsonAdapter {
            id: saved
            property var history: ({})
            property int offX: 0
            property int offY: 0
        }
    }

    // ── matching: -1 = no match, lower = better (prefix, as 43PR ships) ─────
    function rank(title, q) {
        if (q === "")
            return 0;
        return title.startsWith(q) ? 0 : -1;
    }

    readonly property var appIndex: {
        const out = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay)
                continue;
            out.push({ title: e.name, lower: (e.name || "").toLowerCase(), icon: e.icon, payload: e });
        }
        return out;
    }
    function appResults(raw) {
        if (raw.startsWith(">")) {
            const c = raw.slice(1).trim();
            return c === "" ? [] : [{ kind: "run", title: "Run: " + c, glyph: "\uf120", payload: c }];
        }
        const q = raw.toLowerCase();
        const h = saved.history || {};
        const out = [];
        for (const a of root.appIndex) {
            const r = rank(a.lower, q);
            if (r >= 0)
                out.push({ kind: "app", r: r, title: a.title, lower: a.lower, icon: a.icon, payload: a.payload });
        }
        return out.sort((x, y) => x.r - y.r
            || (h[y.payload.id] ?? 0) - (h[x.payload.id] ?? 0)
            || (x.lower < y.lower ? -1 : x.lower > y.lower ? 1 : 0));
    }
    function clipResults(raw) {
        const q = raw.toLowerCase();
        const out = [];
        for (const c of Clipboard.entries) {
            const text = c.kind === "text" ? String(c.preview || "") : "";
            if (q !== "" && text.toLowerCase().indexOf(q) < 0)
                continue;
            out.push({
                kind: "clip",
                glyph: c.kind === "image" ? "\uf03e" : "\uf0ea",
                payload: c.id,
                title: c.kind === "image" ? "Image  \u00b7  " + c.w + "x" + c.h
                    : c.kind === "binary" ? (c.mime || "binary") + "  \u00b7  " + c.size + " B"
                    : text.replace(/\s+/g, " ").trim()
            });
        }
        return out;
    }
    readonly property var results: {
        const raw = root.query.trim();
        return root.mode === "clipboard" ? clipResults(raw) : appResults(raw);
    }
    onResultsChanged: root.sel = 0

    function activate(it) {
        if (!it)
            return;
        root.hide();
        switch (it.kind) {
        case "app": {
            const h = Object.assign({}, saved.history || {});
            h[it.payload.id] = Date.now();
            saved.history = h;
            stateFile.writeAdapter();
            AppLaunch.run(it.payload, null);
            break;
        }
        case "run":
            Quickshell.execDetached(["sh", "-c", it.payload]);
            break;
        case "clip":
            Clipboard.copy(it.payload);
            break;
        }
    }

    // ── UI ──────────────────────────────────────────────────────────────────
    LazyLoader {
        active: root.open
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(sc => sc.name === root.monitor) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "launcher"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            property bool dragging: false
            property real dragPx: 0
            property real dragPy: 0
            property real dragSx: 0
            property real dragSy: 0
            function dragBegin(item, mx, my) {
                const p = item.mapToItem(win.contentItem, mx, my);
                dragPx = p.x; dragPy = p.y; dragSx = saved.offX; dragSy = saved.offY;
                dragging = true;
            }
            function dragMove(item, mx, my) {
                if (!dragging)
                    return;
                const p = item.mapToItem(win.contentItem, mx, my);
                saved.offX = Math.round(dragSx + p.x - dragPx);
                saved.offY = Math.round(dragSy + p.y - dragPy);
            }
            function dragEnd() {
                if (!dragging)
                    return;
                dragging = false;
                if (saved.offX === dragSx && saved.offY === dragSy)
                    return;
                // store the clamped position, not the raw pointer offset
                saved.offX = Math.round(card.x - card.baseX);
                saved.offY = Math.round(card.y - card.baseY);
                stateFile.writeAdapter();
            }
            function dragReset() {
                dragging = false;
                saved.offX = 0;
                saved.offY = 0;
                stateFile.writeAdapter();
            }

            // click outside the card closes, like the other Ryoku launchers
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                onPressed: Qt.callLater(root.hide)
            }

            Rectangle {
                id: card
                readonly property int pad: 10
                readonly property int gap: 6
                readonly property int maxRows: Math.max(root.lines, root.typingLines)
                // tallest the card gets, so it opens centred and grows downwards
                readonly property real fullH: pad * 2 + root.inputH + 12 + maxRows * root.itemH + (maxRows - 1) * gap
                readonly property real baseX: (win.width - width) / 2
                readonly property real baseY: (win.height - fullH) / 2
                x: Math.max(0, Math.min(win.width - width, baseX + saved.offX))
                y: Math.max(0, Math.min(win.height - height, baseY + saved.offY))
                property real t: 0
                Behavior on t { NumberAnimation { duration: root.animMed; easing.type: Easing.OutQuad } }
                Component.onCompleted: { t = 1; input.forceActiveFocus(); }
                opacity: t
                width: root.cardW
                height: col.implicitHeight + pad * 2
                radius: root.rad
                color: root.cBg
                border.width: 1
                border.color: root.cBorder

                // drag from the card's padding and gaps; double-click recentres
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    cursorShape: win.dragging ? Qt.ClosedHandCursor : Qt.ArrowCursor
                    onPressed: mouse => win.dragBegin(this, mouse.x, mouse.y)
                    onPositionChanged: mouse => win.dragMove(this, mouse.x, mouse.y)
                    onReleased: win.dragEnd()
                    onCanceled: win.dragEnd()
                    onDoubleClicked: win.dragReset()
                }

                ColumnLayout {
                    id: col
                    x: card.pad
                    y: card.pad
                    width: card.width - card.pad * 2
                    spacing: 12

                    // ---- input bar ----
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.inputH
                        MouseArea {
                            id: inputDrag
                            anchors.fill: parent
                            z: 10
                            cursorShape: win.dragging ? Qt.ClosedHandCursor : Qt.IBeamCursor
                            property real downX: 0
                            property real downY: 0
                            property bool moved: false
                            onPressed: mouse => {
                                moved = false;
                                downX = mouse.x;
                                downY = mouse.y;
                                win.dragBegin(inputDrag, mouse.x, mouse.y);
                            }
                            onPositionChanged: mouse => {
                                if (!win.dragging)
                                    return;
                                if (Math.abs(mouse.x - downX) + Math.abs(mouse.y - downY) > 4)
                                    moved = true;
                                if (moved)
                                    win.dragMove(inputDrag, mouse.x, mouse.y);
                            }
                            onReleased: mouse => {
                                win.dragEnd();
                                if (!moved) {
                                    input.forceActiveFocus();
                                    input.cursorPosition = input.positionAt(inputDrag.mapToItem(input, mouse.x, mouse.y).x);
                                }
                            }
                            onCanceled: win.dragEnd()
                        }
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 15
                            anchors.rightMargin: 15
                            spacing: 12
                            Text {
                                text: root.modeGlyphs[root.mode]
                                color: root.cAccent
                                font.family: root.font
                                font.pixelSize: 14
                                Layout.alignment: Qt.AlignVCenter
                            }
                            TextInput {
                                id: input
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                color: root.cAccent
                                selectionColor: root.cAccent
                                selectedTextColor: "#000000"
                                font.family: root.font
                                font.pixelSize: 13
                                clip: true
                                focus: true
                                onTextChanged: root.query = text
                                Connections {
                                    target: root
                                    function onQueryChanged() { if (input.text !== root.query) input.text = root.query; }
                                }
                                Keys.onPressed: e => {
                                    const ctrl = (e.modifiers & Qt.ControlModifier) !== 0;
                                    const shift = (e.modifiers & Qt.ShiftModifier) !== 0;
                                    e.accepted = true;
                                    if (e.key === Qt.Key_Escape) root.hide();
                                    else if (e.key === Qt.Key_Down || (ctrl && (e.key === Qt.Key_J || e.key === Qt.Key_N))) root.move(1);
                                    else if (e.key === Qt.Key_Up || (ctrl && (e.key === Qt.Key_K || e.key === Qt.Key_P))) root.move(-1);
                                    else if (e.key === Qt.Key_PageDown) root.move(root.visibleRows);
                                    else if (e.key === Qt.Key_PageUp) root.move(-root.visibleRows);
                                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.activate(root.results[root.sel]);
                                    else if (e.key === Qt.Key_Tab) root.cycleMode(1);
                                    else if (e.key === Qt.Key_Backtab) root.cycleMode(-1);
                                    else if (e.key === Qt.Key_Delete && root.mode === "clipboard") {
                                        if (shift && ctrl) Clipboard.clear();
                                        else if (root.results[root.sel]) Clipboard.del(root.results[root.sel].payload);
                                    }
                                    else e.accepted = false;
                                }
                            }
                        }
                    }

                    // ---- results ----
                    ListView {
                        id: list
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.visibleRows * root.itemH + (root.visibleRows - 1) * card.gap
                        Behavior on Layout.preferredHeight {
                            NumberAnimation { duration: root.animMed; easing.type: Easing.OutQuad }
                        }
                        model: root.results
                        spacing: card.gap
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 0
                        reuseItems: true
                        Connections {
                            target: root
                            function onSelChanged() { list.positionViewAtIndex(root.sel, ListView.Contain); }
                        }
                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool selected: index === root.sel
                            readonly property bool iconKind: modelData.kind === "app"
                            width: list.width
                            height: root.itemH
                            radius: root.rad
                            color: selected ? root.alpha(root.cAccent, 0.10) : "transparent"
                            border.width: selected ? 1 : 0
                            border.color: root.alpha(root.cAccent, 0.5)
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 14
                                Item {
                                    Layout.preferredWidth: root.iconSize
                                    Layout.preferredHeight: root.iconSize
                                    Layout.alignment: Qt.AlignVCenter
                                    // 43PR draws app icons as monochrome silhouettes
                                    Image {
                                        id: iconImg
                                        anchors.fill: parent
                                        visible: false
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                        fillMode: Image.PreserveAspectFit
                                        sourceSize: Qt.size(root.iconSize, root.iconSize)
                                        source: row.iconKind ? Icons.path(row.modelData.icon || "application-x-executable", true) : ""
                                    }
                                    MultiEffect {
                                        anchors.fill: parent
                                        source: iconImg
                                        visible: row.iconKind
                                        colorization: 1.0
                                        colorizationColor: root.cText
                                        opacity: row.selected ? 1 : 0.5
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        visible: !row.iconKind
                                        text: row.modelData.glyph ?? ""
                                        color: row.selected ? root.cAccent : root.cTextDim
                                        font.family: root.font
                                        font.pixelSize: root.iconSize * 0.6
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    text: row.modelData.title
                                    elide: Text.ElideRight
                                    color: row.selected ? root.cAccent : root.cText
                                    font.family: root.font
                                    font.pixelSize: 13
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onEntered: root.sel = row.index
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton) {
                                        if (row.modelData.kind === "clip")
                                            Clipboard.del(row.modelData.payload);
                                    } else {
                                        root.activate(row.modelData);
                                    }
                                }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: root.results.length === 0
                            color: root.cTextDim
                            font.family: root.font
                            font.pixelSize: 12
                            text: root.mode === "clipboard" ? "Clipboard history is empty" : "No results"
                        }
                    }
                }
            }
        }
    }
}
