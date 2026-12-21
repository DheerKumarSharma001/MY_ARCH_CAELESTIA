pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services
import qs.utils

Item {
    id: root

    required property var bar
    required property Brightness.Monitor monitor
    property bool horizontal: false
    property color colour: Colours.palette.m3primary

    readonly property string windowTitle: {
        const title = Hypr.activeToplevel?.title;
        if (!title)
            return Tr.trCtx("Desktop", "shown when no window is focused");
        if (Config.bar.activeWindow.compact) {
            // " - " (standard hyphen), " — " (em dash), " – " (en dash)
            const parts = title.split(/\s+[\-\u2013\u2014]\s+/).map(p => p.trim()).filter(Boolean);
            if (parts.length > 0)
                return parts[parts.length - 1];
        }
        return title;
    }

    readonly property int maxHeight: {
        const otherModules = bar.children.filter(c => c.entryId && c.item !== root && c.entryId !== "spacer");
        const otherHeight = otherModules.reduce((acc, curr) => acc + (curr.item?.nonAnimHeight ?? curr.height), 0);
        return Math.max(24, bar.height - otherHeight - bar.rowSpacing * (bar.children.length - 1) - bar.vPadding * 2);
    }

    readonly property int maxWidth: {
        const otherModules = bar.children.filter(c => c.entryId && c.item !== root && c.entryId !== "spacer");
        const otherWidth = otherModules.reduce((acc, curr) => acc + (curr.item?.nonAnimWidth ?? curr.width), 0);
        const avail = bar.width - otherWidth - bar.columnSpacing * (bar.children.length - 1) - bar.vPadding * 2;
        return Math.max(40, Math.min(avail, BarPrefs.titleMaxWidth));
    }

    readonly property int hTitleMaxWidth: Math.max(40, maxWidth - hIcon.implicitWidth - Tokens.spacing.small)
    readonly property string currentIconName: Icons.getAppCategoryIcon(Hypr.activeToplevel?.lastIpcObject.class, "desktop_windows")

    // Vertical state
    property Title currentV: vText1
    // Horizontal crossfade state
    property bool hUseFirst: true

    onWindowTitleChanged: {
        if (horizontal) {
            if (hUseFirst)
                hText2.text = windowTitle;
            else
                hText1.text = windowTitle;
            hUseFirst = !hUseFirst;
        }
    }

    onHorizontalChanged: {
        if (horizontal) {
            hText1.text = windowTitle;
            hText2.text = windowTitle;
            hUseFirst = true;
        } else {
            Qt.callLater(() => {
                vText1.text = vMetrics.elidedText;
                vText2.text = vMetrics.elidedText;
            });
        }
    }

    Component.onCompleted: {
        hText1.text = windowTitle;
        hText2.text = windowTitle;
        vText1.text = vMetrics.elidedText;
        vText2.text = vMetrics.elidedText;
    }

    clip: true
    implicitWidth: horizontal
        ? (hIcon.implicitWidth + (hTitleBox.implicitWidth > 0 ? Tokens.spacing.small + hTitleBox.implicitWidth : 0))
        : Math.max(vIcon.implicitWidth, currentV.implicitHeight)
    implicitHeight: horizontal
        ? Math.max(hIcon.implicitHeight, hTitleBox.implicitHeight)
        : vIcon.implicitHeight + currentV.implicitWidth + currentV.anchors.topMargin

    Loader {
        asynchronous: true
        anchors.fill: parent
        active: !Config.bar.activeWindow.showOnHover

        sourceComponent: MouseArea {
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            onPositionChanged: {
                const popouts = root.bar.popouts;
                if (popouts.hasCurrent && popouts.currentName !== "activewindow")
                    popouts.hasCurrent = false;
            }
            onClicked: {
                const popouts = root.bar.popouts;
                if (popouts.hasCurrent) {
                    popouts.hasCurrent = false;
                } else {
                    popouts.currentName = "activewindow";
                    popouts.currentCenter = root.horizontal
                        ? root.mapToItem(root.bar, root.implicitWidth / 2, 0).x
                        : root.mapToItem(root.bar, 0, root.implicitHeight / 2).y;
                    popouts.hasCurrent = true;
                }
            }
        }
    }

    // === HORIZONTAL MODE (Top / Bottom) ===
    Item {
        id: hContainer

        visible: root.horizontal
        anchors.fill: parent

        MaterialIcon {
            id: hIcon

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            animate: true
            text: root.currentIconName
            color: root.colour
            fontStyle: Tokens.font.icon.builders.medium.scale(Math.max(0.75, Math.min(1.15, BarPrefs.barSize / 36.0))).build()
        }

        StyledText {
            id: hMeasure

            visible: false
            text: root.windowTitle
            font: hText1.font
            elide: Text.ElideNone
        }

        Item {
            id: hTitleBox

            anchors.left: hIcon.right
            anchors.leftMargin: Tokens.spacing.small
            anchors.verticalCenter: parent.verticalCenter

            implicitWidth: hMeasure.implicitWidth > 0 ? Math.min(root.hTitleMaxWidth, Math.ceil(hMeasure.implicitWidth) + 2) : 0
            implicitHeight: Math.max(hText1.implicitHeight, hText2.implicitHeight)
            width: implicitWidth
            height: implicitHeight
            clip: true

            StyledText {
                id: hText1

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                font: root.Tokens.font.body.builders.small.scale(Math.max(0.85, Math.min(1.1, BarPrefs.barSize / 32.0))).build()
                color: root.colour
                elide: Text.ElideRight
                maximumLineCount: 1
                opacity: root.hUseFirst ? 1 : 0

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }

            StyledText {
                id: hText2

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                font: hText1.font
                color: root.colour
                elide: Text.ElideRight
                maximumLineCount: 1
                opacity: root.hUseFirst ? 0 : 1

                Behavior on opacity {
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
            }
        }
    }

    // === VERTICAL MODE (Left / Right) ===
    Item {
        id: vContainer

        visible: !root.horizontal
        anchors.fill: parent

        MaterialIcon {
            id: vIcon

            anchors.horizontalCenter: parent.horizontalCenter

            animate: true
            text: root.currentIconName
            color: root.colour
            fontStyle: Tokens.font.icon.builders.medium.scale(Math.max(0.75, Math.min(1.15, BarPrefs.barSize / 36.0))).build()
        }

        Title {
            id: vText1
        }

        Title {
            id: vText2
        }

        TextMetrics {
            id: vMetrics

            text: root.windowTitle
            font: root.Tokens.font.body.builders.small.letterSpacing(1.4).build()
            elide: Qt.ElideRight
            elideWidth: Math.max(40, root.maxHeight - vIcon.height)

            onTextChanged: {
                const next = root.currentV === vText1 ? vText2 : vText1;
                next.text = elidedText;
                root.currentV = next;
            }
            onElideWidthChanged: root.currentV.text = elidedText
        }
    }

    Behavior on implicitHeight {
        enabled: !root.horizontal

        Anim {}
    }

    Behavior on implicitWidth {
        enabled: root.horizontal

        Anim {}
    }

    component Title: StyledText {
        id: text

        anchors.horizontalCenter: vIcon.horizontalCenter
        anchors.top: vIcon.bottom
        anchors.topMargin: Tokens.spacing.small

        font: vMetrics.font
        color: root.colour
        opacity: root.currentV === this ? 1 : 0
        horizontalAlignment: Text.AlignLeft

        transform: [
            Translate {
                x: root.Config.bar.activeWindow.inverted ? -text.implicitWidth + text.implicitHeight : 0
            },
            Rotation {
                angle: root.Config.bar.activeWindow.inverted ? 270 : 90
                origin.x: text.implicitHeight / 2
                origin.y: text.implicitHeight / 2
            }
        ]

        width: implicitHeight
        height: implicitWidth

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }
}
