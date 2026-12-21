pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils
import qs.modules.nexus.common

PageBase {
    id: root

    property var links: []
    property int editingIndex: -1
    property string pendingAction: ""
    property string pendingLabel: ""
    property string addNameText: ""
    property string addTargetText: ""

    readonly property string scriptPath: `${Paths.home}/.local/bin/copilot-menu`

    title: Tr.tr("Quick Links")
    isSubPage: true

    function loadLinks(): void {
        if (!loadProc.running)
            loadProc.running = true;
    }

    function runMutation(action: string, label: string, args: var): void {
        if (mutProc.running)
            return;
        root.pendingAction = action;
        root.pendingLabel = label;
        mutProc.command = [root.scriptPath, ...args];
        mutProc.running = true;
    }

    function addLink(): void {
        const name = root.addNameText.trim();
        const target = root.addTargetText.trim();
        if (!name || !target)
            return;
        root.editingIndex = -1;
        root.runMutation("add", name, ["--add", name, target]);
    }

    function updateLink(index: int, name: string, target: string): void {
        const cleanName = name.trim();
        const cleanTarget = target.trim();
        if (!cleanName || !cleanTarget)
            return;
        root.runMutation("update", cleanName, ["--update", index.toString(), cleanName, cleanTarget]);
    }

    function deleteLink(index: int, name: string): void {
        root.editingIndex = -1;
        root.runMutation("delete", name, ["--delete", index.toString()]);
    }

    function moveLink(fromIdx: int, toIdx: int, name: string): void {
        if (toIdx < 0 || toIdx >= root.links.length)
            return;
        root.editingIndex = -1;
        root.runMutation("move", name, ["--move", fromIdx.toString(), toIdx.toString()]);
    }

    function restoreDefaults(): void {
        root.editingIndex = -1;
        root.runMutation("reset", "", ["--reset"]);
    }

    function iconForKind(kind: string): string {
        if (kind === "url")
            return "language";
        if (kind === "file")
            return "description";
        return "terminal";
    }

    Component.onCompleted: loadTimer.start()

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        Timer {
            id: loadTimer

            interval: 25
            onTriggered: root.loadLinks()
        }

        Process {
            id: loadProc

            command: [root.scriptPath, "--list-json"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const parsed = JSON.parse(text);
                        if (Array.isArray(parsed))
                            root.links = parsed;
                    } catch (e) {
                        console.warn("QuickLinksPage: failed to parse links JSON:", e);
                    }
                }
            }
        }

        Process {
            id: mutProc

            stdout: StdioCollector {
                id: mutStdout

                onStreamFinished: {
                    try {
                        const parsed = JSON.parse(text);
                        if (Array.isArray(parsed))
                            root.links = parsed;
                    } catch (e) {
                        console.warn("QuickLinksPage: failed to parse updated JSON:", e);
                    }
                }
            }

            onExited: code => {
                if (code === 0) {
                    if (root.pendingAction === "add") {
                        addNameRow.clear();
                        addTargetRow.clear();
                        root.addNameText = "";
                        root.addTargetText = "";
                        Toaster.toast(Tr.tr("Quick Links"), Tr.tr("Added \"%1\"").arg(root.pendingLabel), "add", Toast.Success);
                    } else if (root.pendingAction === "update") {
                        root.editingIndex = -1;
                        Toaster.toast(Tr.tr("Quick Links"), Tr.tr("Updated \"%1\"").arg(root.pendingLabel), "edit", Toast.Success);
                    } else if (root.pendingAction === "delete") {
                        Toaster.toast(Tr.tr("Quick Links"), Tr.tr("Removed \"%1\"").arg(root.pendingLabel), "delete", Toast.Success);
                    } else if (root.pendingAction === "reset") {
                        Toaster.toast(Tr.tr("Quick Links"), Tr.tr("Restored default quick links"), "restart_alt", Toast.Success);
                    }
                } else {
                    Toaster.toast(Tr.tr("Quick Links"), Tr.tr("Failed to save quick links"), "error", Toast.Error);
                }
            }
        }

        // Add new link
        SectionHeader {
            first: true
            text: Tr.tr("Add quick link")
        }

        TextFieldRow {
            id: addNameRow

            first: true
            label: Tr.tr("Label")
            subtext: Tr.tr("Name shown in the Fuzzel menu")
            placeholderText: Tr.tr("e.g. Claude, Notes, Docs")
            onValueEdited: value => root.addNameText = value
            field.onAccepted: addTargetRow.field.forceActiveFocus()
        }

        TextFieldRow {
            id: addTargetRow

            label: Tr.tr("URL, command, or file path")
            subtext: Tr.tr("https://..., app command, or ~/path/to/file")
            placeholderText: Tr.tr("https://claude.ai")
            onValueEdited: value => root.addTargetText = value
            field.onAccepted: root.addLink()
        }

        RowButton {
            last: true
            icon: "add"
            text: Tr.tr("Add quick link")
            subtext: Tr.tr("Saved in ~/.config/caelestia/copilot-links.json")
            disabled: root.addNameText.trim().length === 0 || root.addTargetText.trim().length === 0 || mutProc.running
            onClicked: root.addLink()
        }

        // Existing links list
        SectionHeader {
            text: Tr.tr("Configured links (%1)").arg(root.links.length)
        }

        ConnectedRect {
            first: true
            last: true
            visible: root.links.length === 0
            Layout.fillWidth: true
            implicitHeight: emptyRow.implicitHeight + Tokens.padding.largeIncreased * 2

            RowLayout {
                id: emptyRow

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.medium

                MaterialIcon {
                    text: "link_off"
                    color: Colours.palette.m3outline
                    fontStyle: Tokens.font.icon.medium
                }

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("No quick links configured. Add one above or restore defaults below.")
                    color: Colours.palette.m3outline
                    font: Tokens.font.body.small
                    wrapMode: Text.Wrap
                }
            }
        }

        Repeater {
            model: root.links

            delegate: ConnectedRect {
                id: itemCard

                required property int index
                required property var modelData
                readonly property bool isEditing: root.editingIndex === index

                function syncEditFields(): void {
                    editNameField.text = itemCard.modelData.name ?? "";
                    editTargetField.text = itemCard.modelData.target ?? "";
                    editNameField.isError = false;
                    editTargetField.isError = false;
                }

                first: index === 0
                last: index === root.links.length - 1
                Layout.fillWidth: true
                implicitHeight: cardCol.implicitHeight + Tokens.padding.largeIncreased * 2

                color: isEditing ? Colours.tPalette.m3surfaceContainerHigh : Colours.tPalette.m3surfaceContainer

                onIsEditingChanged: {
                    if (isEditing) {
                        syncEditFields();
                        Qt.callLater(() => editNameField.forceActiveFocus());
                    }
                }

                Behavior on color {
                    CAnim {}
                }

                ColumnLayout {
                    id: cardCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: Tokens.padding.largeIncreased
                    spacing: Tokens.spacing.medium

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.medium

                        MaterialIcon {
                            text: root.iconForKind(itemCard.modelData.kind ?? "app")
                            color: itemCard.isEditing ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                            fontStyle: Tokens.font.icon.medium
                            fill: 1
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            StyledText {
                                Layout.fillWidth: true
                                text: itemCard.modelData.name ?? ""
                                font: Tokens.font.body.small
                                elide: Text.ElideRight
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: itemCard.modelData.target ?? ""
                                color: Colours.palette.m3outline
                                font: Tokens.font.label.small
                                elide: Text.ElideRight
                            }
                        }

                        RowLayout {
                            spacing: Tokens.spacing.extraSmall / 2

                            IconButton {
                                icon: "arrow_upward"
                                type: IconButton.Text
                                disabled: itemCard.index === 0 || mutProc.running
                                onClicked: root.moveLink(itemCard.index, itemCard.index - 1, itemCard.modelData.name ?? "")
                            }

                            IconButton {
                                icon: "arrow_downward"
                                type: IconButton.Text
                                disabled: itemCard.index >= root.links.length - 1 || mutProc.running
                                onClicked: root.moveLink(itemCard.index, itemCard.index + 1, itemCard.modelData.name ?? "")
                            }

                            IconButton {
                                icon: itemCard.isEditing ? "close" : "edit"
                                type: itemCard.isEditing ? IconButton.Tonal : IconButton.Text
                                disabled: mutProc.running
                                onClicked: root.editingIndex = itemCard.isEditing ? -1 : itemCard.index
                            }

                            IconButton {
                                icon: "delete"
                                type: IconButton.Text
                                inactiveOnColour: Colours.palette.m3error
                                disabled: mutProc.running
                                onClicked: root.deleteLink(itemCard.index, itemCard.modelData.name ?? "")
                            }
                        }
                    }

                    ColumnLayout {
                        visible: itemCard.isEditing
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.small

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Tokens.spacing.small

                            StyledTextField {
                                id: editNameField

                                Layout.preferredWidth: Tokens.sizes.nexus.smallTextFieldWidth
                                verticalPadding: Tokens.padding.small
                                placeholderText: Tr.tr("Label")
                                errorText: Tr.tr("Required")
                                onAccepted: editTargetField.forceActiveFocus()
                                Keys.onEscapePressed: root.editingIndex = -1
                            }

                            StyledTextField {
                                id: editTargetField

                                Layout.fillWidth: true
                                verticalPadding: Tokens.padding.small
                                placeholderText: Tr.tr("URL, command, or path")
                                errorText: Tr.tr("Required")
                                onAccepted: {
                                    const n = editNameField.text.trim();
                                    const t = editTargetField.text.trim();
                                    editNameField.isError = n.length === 0;
                                    editTargetField.isError = t.length === 0;
                                    if (n && t)
                                        root.updateLink(itemCard.index, n, t);
                                }
                                Keys.onEscapePressed: root.editingIndex = -1
                            }
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignRight
                            spacing: Tokens.spacing.small

                            TextButton {
                                type: TextButton.Text
                                isRound: true
                                text: Tr.trCtx("Cancel", "button")
                                onClicked: root.editingIndex = -1
                            }

                            TextButton {
                                type: TextButton.Filled
                                isRound: true
                                text: Tr.trCtx("Save", "button")
                                disabled: mutProc.running
                                onClicked: {
                                    const n = editNameField.text.trim();
                                    const t = editTargetField.text.trim();
                                    editNameField.isError = n.length === 0;
                                    editTargetField.isError = t.length === 0;
                                    if (n && t)
                                        root.updateLink(itemCard.index, n, t);
                                }
                            }
                        }
                    }
                }
            }
        }

        // Actions
        SectionHeader {
            text: Tr.tr("Actions")
        }

        RowButton {
            first: true
            icon: "open_in_new"
            text: Tr.tr("Launch Quick Links menu")
            subtext: Tr.tr("Open ~/.local/bin/copilot-menu in Fuzzel")
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached([root.scriptPath])
        }

        RowButton {
            last: true
            icon: "restart_alt"
            text: Tr.tr("Restore default quick links")
            subtext: Tr.tr("Reset ~/.config/caelestia/copilot-links.json to the 9 built-in presets")
            disabled: mutProc.running
            onClicked: root.restoreDefaults()
        }
    }
}
