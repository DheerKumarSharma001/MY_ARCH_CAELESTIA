pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    readonly property int spacing: Tokens.spacing.small
    property bool flag

    function shouldShowToast(toast: Toast): bool {
        if (!Notifs.hasFullscreen())
            return true;
        if (GlobalConfig.utilities.toasts.fullscreen === "all")
            return true;
        if (GlobalConfig.utilities.toasts.fullscreen === "important")
            return toast.type === Toast.Warning || toast.type === Toast.Error;
        return false;
    }

    implicitWidth: Tokens.sizes.utilities.toastWidth - Tokens.padding.medium * 2
    implicitHeight: {
        let h = -spacing;
        for (let i = 0; i < repeater.count; i++) {
            const item = repeater.itemAt(i) as ToastWrapper;
            if (item && !item.isClosing && !item.previewHidden)
                h += item.implicitHeight + spacing;
        }
        return Math.max(0, h);
    }

    Repeater {
        id: repeater

        model: ScriptModel {
            values: {
                const toasts = [];
                let count = 0;
                for (const toast of Toaster.toasts) {
                    if (!root.shouldShowToast(toast))
                        continue;
                    toasts.push(toast);
                    if (!toast.closed) {
                        count++;
                        if (count > root.Config.utilities.maxToasts)
                            break;
                    }
                }
                return toasts;
            }
            onValuesChanged: root.flagChanged()
        }

        ToastWrapper {}
    }

    component ToastWrapper: MouseArea {
        id: toast

        required property int index
        required property Toast modelData

        property bool holdHover: false
        property bool dismissed: false
        readonly property bool isClosing: dismissed || (modelData.closed && !holdHover)

        readonly property bool previewHidden: {
            let extraHidden = 0;
            for (let i = 0; i < index; i++) {
                const prevItem = repeater.itemAt(i) as ToastWrapper;
                if (prevItem ? prevItem.isClosing : Toaster.toasts[i].closed)
                    extraHidden++;
            }
            return index >= Config.utilities.maxToasts + extraHidden;
        }

        onPreviewHiddenChanged: {
            if (initAnim.running && previewHidden)
                initAnim.stop();
        }

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onContainsMouseChanged: {
            if (containsMouse) {
                hoverGraceTimer.stop();
                holdHover = true;
            } else {
                hoverGraceTimer.restart();
            }
        }

        Timer {
            id: hoverGraceTimer

            interval: 260
            onTriggered: toast.holdHover = false
        }

        opacity: isClosing || previewHidden ? 0 : 1
        scale: isClosing || previewHidden ? 0.7 : 1

        anchors.bottomMargin: {
            root.flag; // Force update
            let y = 0;
            for (let i = 0; i < index; i++) {
                const item = repeater.itemAt(i) as ToastWrapper;
                if (item && !item.isClosing && !item.previewHidden)
                    y += item.implicitHeight + root.spacing;
            }
            return y;
        }

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        implicitHeight: toastInner.implicitHeight

        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: event => {
            if (event.button === Qt.LeftButton && (toast.modelData.icon === "screenshot_monitor" || toast.modelData.title === Tr.tr("Screenshot")))
                Quickshell.execDetached(["caelestia-shot-editor", `${Paths.state}/last-screenshot.png`]);
            toast.dismissed = true;
            toast.holdHover = false;
            toast.modelData.close();
        }

        Component.onCompleted: modelData.lock(this)

        Anim {
            id: initAnim

            Component.onCompleted: running = !toast.previewHidden

            target: toast
            properties: "opacity,scale"
            from: 0
            to: 1
        }

        ParallelAnimation {
            running: toast.isClosing
            onStarted: toast.anchors.bottomMargin = toast.anchors.bottomMargin
            onFinished: {
                if (toast.isClosing)
                    toast.modelData.unlock(toast);
            }

            Anim {
                type: Anim.DefaultEffects
                target: toast
                property: "opacity"
                to: 0
            }
            Anim {
                target: toast
                property: "scale"
                to: 0.7
            }
        }

        ToastItem {
            id: toastInner

            modelData: toast.modelData
            hovered: toast.holdHover
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Behavior on scale {
            Anim {}
        }

        Behavior on anchors.bottomMargin {
            Anim {}
        }
    }
}
