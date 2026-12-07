// 43PR: the bar of 43PR's Quickshell dotfiles (https://github.com/43PR/dotfiles),
// MIT. Ryoku loads a barstyle Scene once per monitor through Frame's Loader;
// this one raises 43PR's four edge bars on that monitor. Bar.qml keeps 43PR's
// layout, strip/frame drawing, modules and drag-to-rearrange; the workspaces,
// notifications, night light and the buttons for 43PR's own settings window,
// side panel and power menu go through Ryoku instead (see NOTICE).

import QtQuick
import "."

Item {
    id: scene

    // The screen, set by Frame's per-monitor Loader.
    property var modelData: null

    Bar { edge: "top"; targetScreen: scene.modelData }
    Bar { edge: "right"; targetScreen: scene.modelData }
    Bar { edge: "bottom"; targetScreen: scene.modelData }
    Bar { edge: "left"; targetScreen: scene.modelData }
}
