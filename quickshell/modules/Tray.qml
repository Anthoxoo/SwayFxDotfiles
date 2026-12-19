import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import "../core"

// Tray icons. Left click: the application's action · middle click: its second action
// · right click: menu, with a way to quit the application (modules/TrayMenu.qml).
RowLayout {
    id: trayRoot
    spacing: 10

    function openMenu(icon, item) {
        let next = !(SysState.trayMenuOpen && SysState.trayItem === item);
        SysState.closeAllPopups();
        if (!next) return;
        SysState.trayItem = item;
        SysState.trayMenuX = icon.mapToItem(null, icon.width / 2, 0).x;
        SysState.trayMenuScreen = trayRoot.QsWindow.window.screen;
        SysState.trayMenuOpen = true;
    }

    Repeater {
        model: SystemTray.items
        delegate: Image {
            id: trayIcon
            required property var modelData
            source: modelData.icon
            sourceSize.width: 15
            sourceSize.height: 15

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onClicked: mouse => {
                    let item = trayIcon.modelData;
                    if (mouse.button === Qt.RightButton || (mouse.button === Qt.LeftButton && item.onlyMenu))
                        trayRoot.openMenu(trayIcon, item);
                    else if (mouse.button === Qt.LeftButton) item.activate();
                    else item.secondaryActivate();
                }
            }
        }
    }
}
