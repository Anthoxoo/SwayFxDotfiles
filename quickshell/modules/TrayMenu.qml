import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../core"

// Menu of a tray icon, opened by a right click in the bar (modules/Tray.qml): the application's
// own menu (submenus open in place), plus "close" when that menu has no quit entry.
// Keys: ↑/↓ or j/k to choose, Enter to run, Backspace back from a submenu, Escape closes.
PanelWindow {
    id: trayWin

    visible: SysState.trayMenuOpen
    screen: SysState.trayMenuScreen
    focusable: true
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "qs-tray-menu"
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    readonly property var item: SysState.trayItem
    property var path: []   // submenus entered, outermost first
    property int selected: -1

    // "Claude_status_icon_1" -> "Claude"
    readonly property string appName: item ? (item.title || item.tooltipTitle || item.id.replace(/_status_icon_\d+$/, "") || "application") : ""

    // One opener per level: a submenu only keeps its entries while its parents stay open
    QsMenuOpener { id: level0; menu: trayWin.visible && trayWin.item && trayWin.item.hasMenu ? trayWin.item.menu : null }
    QsMenuOpener { id: level1; menu: trayWin.path[0] ?? null }
    QsMenuOpener { id: level2; menu: trayWin.path[1] ?? null }
    QsMenuOpener { id: level3; menu: trayWin.path[2] ?? null }
    readonly property var opener: [level0, level1, level2, level3][path.length]

    function isQuit(entry) {
        return !entry.isSeparator && !entry.hasChildren && /^((quit|exit|quitter)\b|(close|fermer)$)/i.test(entry.text.trim());
    }

    // What the popup shows: { kind: "back" | "entry" | "sep" | "close", entry }
    readonly property var rows: {
        let entries = opener.children ? opener.children.values.filter(e => e) : [];
        let out = entries.map(e => ({ kind: e.isSeparator ? "sep" : "entry", entry: e }));
        if (path.length) return [{ kind: "back", entry: null }].concat(out);
        if (!entries.some(e => isQuit(e))) {
            if (out.length) out.push({ kind: "sep", entry: null });
            out.push({ kind: "close", entry: null });
        }
        return out;
    }

    function usable(row) {
        return !!row && row.kind !== "sep" && (row.kind !== "entry" || (!!row.entry && row.entry.enabled));
    }

    function move(delta) {
        let n = rows.length;
        for (let i = 1; i <= n; i++) {
            let next = ((selected < 0 && delta < 0 ? 0 : selected) + delta * i + n * 2) % n;
            if (usable(rows[next])) {
                selected = next;
                return;
            }
        }
    }

    function back() {
        selected = -1;
        path = path.slice(0, -1);
    }

    function run(row) {
        if (!usable(row)) return;
        if (row.kind === "back") {
            back();
        } else if (row.kind === "close") {
            Quickshell.execDetached([SysState.scriptsDir + "/tray-close.sh", item.id]);
            SysState.trayMenuOpen = false;
        } else if (row.entry.hasChildren) {
            if (path.length === 3) return;
            selected = -1;
            path = path.concat([row.entry]);
        } else {
            row.entry.triggered();
            SysState.trayMenuOpen = false;
        }
    }

    // The application quit while its menu was open
    onItemChanged: {
        reset();
        if (!item) SysState.trayMenuOpen = false;
    }

    function reset() {
        if (path.length) path = [];
        selected = -1;
    }

    onVisibleChanged: {
        reset();
        if (!visible) return;
        keyCatcher.forceActiveFocus();
        focusRetry.restart();
    }

    Timer {
        id: focusRetry
        interval: 25
        onTriggered: if (trayWin.visible) keyCatcher.forceActiveFocus()
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            let k = event.key;
            if (k === Qt.Key_Escape) SysState.trayMenuOpen = false;
            else if (k === Qt.Key_Down || k === Qt.Key_J || k === Qt.Key_Tab) trayWin.move(1);
            else if (k === Qt.Key_Up || k === Qt.Key_K || k === Qt.Key_Backtab) trayWin.move(-1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) trayWin.run(trayWin.rows[trayWin.selected]);
            else if (k === Qt.Key_Backspace && trayWin.path.length) trayWin.back();
            else return;
            event.accepted = true;
        }
    }

    // Click outside closes
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: SysState.trayMenuOpen = false
    }

    Rectangle {
        width: Math.max(150, Math.min(380, col.implicitWidth + 12))
        height: col.implicitHeight + 12
        // Under the icon, centered on it
        x: Math.max(12, Math.min(parent.width - width - 12, Math.round(SysState.trayMenuX - width / 2)))
        y: 32
        color: Theme.bgSolid
        border.color: Theme.accent
        border.width: 1

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: keyCatcher.forceActiveFocus()
        }

        ColumnLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 6
            spacing: 0

            Text {
                Layout.fillWidth: true
                Layout.margins: 6
                text: trayWin.path.length ? trayWin.path[trayWin.path.length - 1]?.text ?? "" : trayWin.appName
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.accent
                font.family: Theme.fontMain
                font.pixelSize: 13
            }

            Repeater {
                model: trayWin.rows
                delegate: Rectangle {
                    id: rowItem
                    required property var modelData
                    required property int index
                    readonly property var entry: modelData.entry
                    readonly property bool sep: modelData.kind === "sep"
                    readonly property bool usable: trayWin.usable(modelData)
                    readonly property bool current: index === trayWin.selected
                    readonly property bool quits: modelData.kind === "close" || (modelData.kind === "entry" && !!entry && trayWin.isQuit(entry))

                    Layout.fillWidth: true
                    Layout.preferredHeight: sep ? 9 : 26
                    implicitWidth: sep ? 0 : label.implicitWidth + 12 + (tail.text ? tail.implicitWidth + 16 : 0)
                    color: current && usable ? Theme.hoverBg : "transparent"

                    Rectangle {
                        visible: rowItem.sep
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 1
                        color: Theme.sep
                    }

                    Text {
                        id: label
                        visible: !rowItem.sep
                        anchors.left: parent.left
                        anchors.right: tail.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: rowItem.modelData.kind === "back" ? "‹ back"
                            : rowItem.modelData.kind === "close" ? "close"
                            : rowItem.entry?.text ?? ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: !rowItem.usable ? Theme.disabled
                             : rowItem.quits ? Theme.urgent
                             : rowItem.current ? Theme.accent : Theme.fg
                        font.family: Theme.fontMain
                        font.pixelSize: 12
                    }

                    // Submenu arrow, or the mark of a checked entry
                    Text {
                        id: tail
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: !rowItem.entry || rowItem.sep ? ""
                            : rowItem.entry.hasChildren ? "›"
                            : rowItem.entry.checkState === Qt.Checked ? "✓" : ""
                        color: Theme.accent
                        font.family: Theme.fontMain
                        font.pixelSize: 12
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: rowItem.usable
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: trayWin.selected = rowItem.index
                        onClicked: trayWin.run(rowItem.modelData)
                    }
                }
            }
        }
    }
}
