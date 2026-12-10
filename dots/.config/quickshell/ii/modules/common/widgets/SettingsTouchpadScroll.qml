import QtQuick
import qs.modules.common

MouseArea {
    id: root
    required property Flickable viewport
    readonly property real speed: Math.max(25, Math.min(Config.options.interactions.scrolling.settingsTouchpadSpeed, 400)) / 100

    parent: viewport
    anchors.fill: parent
    z: 1
    acceptedButtons: Qt.NoButton
    enabled: viewport.interactive && viewport.contentHeight > viewport.height

    onWheel: event => {
        const delta = event.pixelDelta;
        // Keep wheel-only events on Qt's native path.
        if (delta.x === 0 && delta.y === 0) {
            event.accepted = false;
            return;
        }

        if (delta.y !== 0) {
            viewport.cancelFlick();
            const minY = viewport.originY;
            const maxY = minY + viewport.contentHeight - viewport.height;
            viewport.contentY = Math.max(minY, Math.min(viewport.contentY - delta.y * root.speed, maxY));
        }
        event.accepted = true;
    }
}
