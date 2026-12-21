pragma ComponentBehavior: Bound

import QtQuick
import QtMultimedia
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.filedialog
import qs.services
import qs.utils

Item {
    id: root

    property string source: Wallpapers.current
    readonly property string liveMedia: Wallpapers.showPreview ? (Wallpapers.livePreviewMedia || Wallpapers.current) : (Wallpapers.activeMediaPath || Wallpapers.current)
    readonly property bool isVideo: Wallpapers.isVideoFileOnly(liveMedia)
    readonly property bool isGif: liveMedia.toLowerCase().endsWith(".gif")

    property Image current
    property bool completed

    onSourceChanged: {
        if (!source)
            current = null;
        else if (source !== current?.path)
            current = imgComp.createObject(imgContainer, {
                path: source
            });
    }

    Component.onCompleted: {
        if (source)
            Qt.callLater(() => {
                current = imgComp.createObject(imgContainer, {
                    path: source
                });
                completed = true;
            });
    }

    Loader {
        asynchronous: true
        anchors.fill: parent

        active: root.completed && !root.source && !root.isVideo && !root.isGif

        sourceComponent: StyledRect {
            color: Colours.palette.m3surfaceContainer

            Row {
                anchors.centerIn: parent
                spacing: Tokens.spacing.largeIncreased

                MaterialIcon {
                    text: "sentiment_stressed"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(5).build()
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Tokens.spacing.small

                    StyledText {
                        text: Tr.tr("Wallpaper missing?")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.builders.large.size(28 * 2).weight(Font.Bold).build()
                    }

                    StyledRect {
                        implicitWidth: selectWallText.implicitWidth + Tokens.padding.extraLargeIncreased
                        implicitHeight: selectWallText.implicitHeight + Tokens.padding.small

                        radius: Tokens.rounding.full
                        color: Colours.palette.m3primary

                        FileDialog {
                            id: dialog

                            title: Tr.tr("Select a wallpaper")
                            filterLabel: Tr.tr("Image files")
                            filters: Images.validImageExtensions
                            onAccepted: path => Wallpapers.setWallpaper(path)
                        }

                        StateLayer {
                            radius: parent.radius
                            color: Colours.palette.m3onPrimary
                            onClicked: dialog.open()
                        }

                        StyledText {
                            id: selectWallText

                            anchors.centerIn: parent

                            text: Tr.tr("Set it now!")
                            color: Colours.palette.m3onPrimary
                            font: Tokens.font.body.large
                        }
                    }
                }
            }
        }
    }

    Item {
        id: imgContainer

        anchors.fill: parent
    }

    Component {
        id: imgComp

        Image {
            id: img

            required property string path

            anchors.fill: parent
            asynchronous: true
            cache: false
            fillMode: Image.PreserveAspectCrop
            source: path ? `file://${path}` : ""
            sourceSize: {
                const dpr = (QsWindow.window as QsWindow)?.devicePixelRatio ?? 1;
                return (width > 0 && height > 0) ? Qt.size(Math.round(width * dpr), Math.round(height * dpr)) : undefined;
            }
            opacity: 0

            onStatusChanged: {
                if (status === Image.Ready)
                    anim.start();
            }

            Anim on opacity {
                id: anim

                type: Anim.SlowEffects
                running: false
                from: 0
                to: 1
            }

            Timer {
                running: root.current !== img && root.current?.status === Image.Ready
                interval: anim.duration
                onTriggered: img.destroy()
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.isGif && root.liveMedia.length > 0

        sourceComponent: AnimatedImage {
            anchors.fill: parent
            source: `file://${root.liveMedia}`
            asynchronous: true
            cache: false
            fillMode: Image.PreserveAspectCrop
            playing: !Wallpapers.videoPaused || Wallpapers.showPreview
        }
    }

    Loader {
        anchors.fill: parent
        active: root.isVideo && root.liveMedia.length > 0

        sourceComponent: Item {
            anchors.fill: parent

            MediaPlayer {
                id: player

                source: `file://${root.liveMedia}`
                loops: MediaPlayer.Infinite
                audioOutput: AudioOutput {
                    muted: !Wallpapers.videoSound || Wallpapers.showPreview
                }
                videoOutput: videoOut

                onSourceChanged: {
                    if (root.isVideo && (!Wallpapers.videoPaused || Wallpapers.showPreview))
                        play();
                }
            }

            VideoOutput {
                id: videoOut

                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectCrop
            }

            Connections {
                target: Wallpapers

                function onVideoPausedChanged(): void {
                    if (Wallpapers.videoPaused && !Wallpapers.showPreview)
                        player.pause();
                    else
                        player.play();
                }

                function onShowPreviewChanged(): void {
                    if (Wallpapers.videoPaused && !Wallpapers.showPreview)
                        player.pause();
                    else
                        player.play();
                }
            }

            Component.onCompleted: {
                if (!Wallpapers.videoPaused || Wallpapers.showPreview)
                    player.play();
            }

            Component.onDestruction: player.stop()
        }
    }
}
