import QtQuick
import Quickshell
import "../core"
import "../services"
import "../ui"
import "../island"

LazyLoader {
    active: IslandState.settingsOpen

    FloatingWindow {
        id: win
        title: Lang.t.settingsTitle
        implicitWidth: 820
        implicitHeight: 640
        color: Theme.base
        onVisibleChanged: if (!visible) IslandState.settingsOpen = false

        property string page: IslandState.settingsPage || "look"
        property var pages: [
            { group: Lang.t.groupLook, key: "look", icon: "󰏘", name: Lang.t.pageLook },
            { key: "themes", icon: "󰸉", name: Lang.t.pageThemes, community: true },
            { key: "windows", icon: "󰖯", name: Lang.t.pageWindows },
            { key: "lock", icon: "󰌾", name: Lang.t.pageLock },
            { group: Lang.t.groupDesktop, key: "island", icon: "󱂬", name: Lang.t.pageIsland },
            { key: "dock", icon: "󰇄", name: Lang.t.pageDock, community: true },
            { key: "widgets", icon: "󰖲", name: Lang.t.pageWidgets },
            { key: "center", icon: "󰕮", name: Lang.t.pageCenter },
            { key: "notifications", icon: "󰂚", name: Lang.t.notifications },
            { key: "shortcuts", icon: "󰌌", name: Lang.t.pageShortcuts },
            { group: Lang.t.groupDevices, key: "display", icon: "󰍹", name: Lang.t.pageDisplay },
            { key: "power", icon: "󰁹", name: Lang.t.pagePower },
            { key: "input", icon: "󰍽", name: Lang.t.pageInput },
            { key: "phone", icon: "󰄜", name: Lang.t.pagePhone },
            { key: "gaming", icon: "󰊴", name: Lang.t.pageGaming },
            { group: Lang.t.groupSystem, key: "apps", icon: "󰀻", name: Lang.t.pageApps },
            { key: "account", icon: "󰀄", name: Lang.t.pageAccount },
            { key: "time", icon: "󰥔", name: Lang.t.pageTime },
            { key: "system", icon: "󰒔", name: Lang.t.pageSystem },
            { key: "parts", icon: "󰒓", name: Lang.t.pageParts, priv: true },
            { key: "recovery", icon: "󰁯", name: Lang.t.pageRecovery, community: true },
            { key: "about", icon: "󰋼", name: Lang.t.pageAbout }
        ]
        readonly property var found: finder.text.trim().length < 2 ? [] : Actions.search(finder.text.trim().toLowerCase()).filter(x => x.r.kind === "setting").sort((a, b) => b.s - a.s).slice(0, 12)
        onPageChanged: content.contentY = 0
        Connections {
            target: IslandState
            function onSettingsSpot(row) {
                const y = row.mapToItem(pageCol, 0, 0).y
                if (y < 0) return
                jump.to = Math.max(0, Math.min(content.contentHeight - content.height, y - content.height / 2 + 33))
                jump.restart()
            }
        }
        NumberAnimation { id: jump; target: content; property: "contentY"; duration: Theme.dur(320); easing.type: Easing.OutCubic }
        readonly property var current: pages.find(p => p.key === page) || pages[0]

        Connections {
            target: IslandState
            function onSettingsPageChanged() {
                if (IslandState.settingsPage) win.page = IslandState.settingsPage
            }
        }

        Rectangle {
            id: sidebar
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 230
            color: Theme.surface

            Flickable {
                id: sideFlick
                anchors.fill: parent
                anchors.margins: 18
                contentHeight: sideCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

            Column {
                id: sideCol
                width: sideFlick.width
                spacing: 2

                Row {
                    spacing: 10
                    bottomPadding: 14
                    Rectangle {
                        width: 36
                        height: 36
                        radius: 18
                        color: Theme.accent
                        Txt {
                            anchors.centerIn: parent
                            text: "C"
                            size: 18
                            weight: Font.Bold
                            color: Theme.base
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Txt { text: "Canvas"; size: 17; weight: Font.Bold }
                        Txt { text: Lang.t.settings; size: 12; color: Theme.subtext }
                    }
                }

                Field {
                    id: finder
                    width: parent.width
                    implicitHeight: 36
                    placeholder: Lang.t.settingsFind
                    input.Keys.onEscapePressed: text = ""
                    onAccepted: if (win.found.length > 0) win.found[0].r.go()
                }
                Item { width: 1; height: 6 }

                // search results
                Repeater {
                    model: win.found
                    Rectangle {
                        required property var modelData
                        width: parent.width
                        height: 50
                        radius: 14
                        color: resArea.containsMouse ? Theme.surfaceHigh : "transparent"
                        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData.r.glyph; size: 17; hoverable: false; color: Theme.accent }
                        Column {
                            x: 40
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 48
                            Txt { width: parent.width; text: modelData.r.name; size: 13; weight: Font.DemiBold; elide: Text.ElideRight }
                            Txt { width: parent.width; text: modelData.r.sub.replace(/^.*› /, ""); size: 11; color: Theme.subtext; elide: Text.ElideRight }
                        }
                        MouseArea { id: resArea; anchors.fill: parent; hoverEnabled: true; onClicked: modelData.r.go() }
                    }
                }
                Txt { visible: finder.text.trim().length > 1 && win.found.length === 0; text: Lang.t.settingsNone; size: 13; color: Theme.subtext; topPadding: 10; leftPadding: 14 }

                Repeater {
                    model: finder.text.trim().length > 1 ? [] : win.pages
                    Column {
                    width: parent.width
                    visible: (!modelData.priv || Edition.priv) && (!modelData.community || !Edition.priv)
                    Txt { visible: modelData.group !== undefined; text: modelData.group || ""; size: 11; weight: Font.DemiBold; color: Theme.subtext; leftPadding: 14; topPadding: 12; bottomPadding: 5 }
                    Rectangle {
                        width: parent.width
                        height: 38
                        radius: 14
                        color: win.page === modelData.key ? Theme.alpha(Theme.accent, 0.2) : navArea.containsMouse ? Theme.surfaceHigh : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.icon
                                size: 18
                                hoverable: false
                                color: win.page === modelData.key ? Theme.accent : Theme.text
                            }
                            Txt {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name
                                weight: win.page === modelData.key ? Font.DemiBold : Font.Normal
                            }
                        }
                        Rectangle {
                            visible: modelData.key === "about" && (Updates.count > 0 || Updates.restart)
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: 8
                            height: 8
                            radius: 4
                            color: Theme.accent
                        }
                        MouseArea {
                            id: navArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: win.page = modelData.key
                        }
                    }
                    }
                }
            }
            }
        }

        Flickable {
            id: content
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: 30
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            contentHeight: pageCol.implicitHeight
            clip: true

            Column {
                id: pageCol
                x: 16
                width: content.width - 32
                spacing: 0

                Txt {
                    text: win.current.name
                    size: 26
                    weight: Font.Bold
                    bottomPadding: 14
                }

                Column {
                    width: parent.width
                    visible: win.page === "look"
                    SettingRow {
                        title: Lang.t.language
                        sub: Lang.t.languageSub
                        Segmented {
                            options: ["English", "Deutsch"]
                            values: ["en", "de"]
                            value: Lang.code
                            onPicked: v => Config.opt.language = v
                        }
                    }
                    SettingRow {
                        title: Lang.t.colorMode
                        sub: Lang.t.colorModeSub
                        Segmented {
                            options: [Lang.t.modeLight, Lang.t.modeDark, Lang.t.modeAuto]
                            values: ["light", "dark", "auto"]
                            value: Config.opt.colorMode
                            onPicked: v => Config.opt.colorMode = v
                        }
                    }
                    SettingRow {
                        title: Lang.t.glass
                        sub: Lang.t.glassSub
                        Toggle { checked: Config.opt.glass; onToggled: v => Config.opt.glass = v }
                    }
                    SettingRow {
                        title: Lang.t.glassOpacity
                        sub: Lang.t.glassOpacitySub
                        opacity: Config.opt.glass ? 1 : 0.4
                        Slider {
                            width: 200
                            value: (Config.opt.glassOpacity - 0.15) / 0.8
                            onMoved: v => Config.opt.glassOpacity = Math.round((0.15 + v * 0.8) * 100) / 100
                        }
                    }
                    SettingRow {
                        title: Lang.t.themeCircle
                        sub: Lang.t.themeCircleSub
                        Toggle { checked: Config.opt.themeCircle; onToggled: v => Config.opt.themeCircle = v }
                    }
                    SettingRow {
                        title: Lang.t.themeCursor
                        sub: Lang.t.themeCursorSub
                        Toggle { checked: Config.opt.themeCursor; onToggled: v => Config.opt.themeCursor = v }
                    }
                    SettingRow {
                        title: Lang.t.sounds
                        sub: Lang.t.soundsSub
                        Toggle { checked: Config.opt.sounds; onToggled: v => { Config.opt.sounds = v; Sounds.play("click") } }
                    }
                    SettingRow {
                        title: Lang.t.soundVolume
                        opacity: Config.opt.sounds ? 1 : 0.4
                        Slider {
                            width: 200
                            value: Config.opt.soundVolume
                            onMoved: v => {
                                Config.opt.soundVolume = Math.round(v * 100) / 100
                                Sounds.play("click")
                            }
                        }
                    }
                }

                Column {
                    width: parent.width
                    visible: win.page === "island"
                    SettingRow {
                        title: Lang.t.islandStyle
                        sub: Lang.t.islandStyleSub
                        Segmented {
                            options: ["Pill", "Notch", "Bar"]
                            values: ["pill", "notch", "bar"]
                            value: Config.opt.islandStyle
                            onPicked: v => Config.opt.islandStyle = v
                        }
                    }
                    SettingRow {
                        title: Lang.t.size
                        Row {
                            spacing: 12
                            Slider {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 200
                                value: (Config.opt.islandScale - 0.8) / 0.7
                                onMoved: v => Config.opt.islandScale = Math.round((0.8 + v * 0.7) * 20) / 20
                            }
                            Txt { anchors.verticalCenter: parent.verticalCenter; width: 44; horizontalAlignment: Text.AlignRight; text: Math.round(Config.opt.islandScale * 100) + "%"; size: 13; color: Theme.subtext }
                        }
                    }
                    SettingRow {
                        title: Lang.t.hoverDate
                        sub: Lang.t.hoverDateSub
                        Toggle { checked: Config.opt.hoverDate; onToggled: v => Config.opt.hoverDate = v }
                    }
                    SettingRow {
                        title: Lang.t.musicLinger
                        sub: Lang.t.musicLingerSub
                        Segmented {
                            options: [Lang.t.off, "8 s", "30 s"]
                            values: [0, 8, 30]
                            value: Config.opt.musicLinger
                            onPicked: v => Config.opt.musicLinger = v
                        }
                    }
                    SettingRow {
                        title: Lang.t.shotPreview
                        sub: Lang.t.shotPreviewSub
                        Toggle { checked: Config.opt.shotPreview; onToggled: v => Config.opt.shotPreview = v }
                    }
                    SettingRow {
                        title: Lang.t.pickerFormat
                        Segmented {
                            options: ["HEX", "RGB", "HSL"]
                            values: ["hex", "rgb", "hsl"]
                            value: Config.opt.pickerFormat
                            onPicked: v => Config.opt.pickerFormat = v
                        }
                    }
                    SettingRow {
                        title: Lang.t.recordAudio
                        sub: Lang.t.recordAudioSub
                        Toggle { checked: Config.opt.recordAudio; onToggled: v => Config.opt.recordAudio = v }
                    }
                }

                Column {
                    width: parent.width
                    visible: win.page === "center"
                    Item {
                        width: parent.width
                        height: ccGrid.height + 24
                        TileGrid { id: ccGrid; edit: true }
                    }
                    SettingRow {
                        title: Lang.t.visualizer
                        sub: Lang.t.visualizerSub
                        Toggle { checked: Config.opt.visualizer; onToggled: v => Config.opt.visualizer = v }
                    }
                    SettingRow {
                        title: Lang.t.rings
                        sub: Lang.t.ringsSub
                        Toggle { checked: Config.opt.systemRings; onToggled: v => Config.opt.systemRings = v }
                    }
                }

                Column {
                    width: parent.width
                    visible: win.page === "parts"
                    Txt {
                        width: parent.width
                        text: Lang.t.partsInfo
                        size: 13
                        color: Theme.subtext
                        wrapMode: Text.WordWrap
                        bottomPadding: 8
                    }
                    SettingRow {
                        title: Lang.t.wallpaper
                        sub: Lang.t.wallpaperSub
                        Toggle { checked: Config.opt.wallpaper; onToggled: v => Config.opt.wallpaper = v }
                    }
                    SettingRow {
                        title: Lang.t.notifReceive
                        sub: Lang.t.notifReceiveSub
                        Toggle { checked: Config.opt.notifications; onToggled: v => Config.opt.notifications = v }
                    }
                    SettingRow {
                        title: Lang.t.ownColors
                        sub: Lang.t.ownColorsSub
                        Toggle { checked: Config.opt.ownColors; onToggled: v => Config.opt.ownColors = v }
                    }
                    SettingRow {
                        title: Lang.t.lockscreen
                        sub: Lang.t.lockscreenSub
                        Toggle { checked: Config.opt.lockscreen; onToggled: v => Config.opt.lockscreen = v }
                    }
                    SettingRow {
                        title: Lang.t.lockPreview
                        sub: Lang.t.lockPreviewSub
                        Rectangle {
                            width: 110
                            height: 34
                            radius: 17
                            color: previewArea.containsMouse ? Theme.accent : Theme.surfaceHigh
                            Txt {
                                anchors.centerIn: parent
                                text: Lang.t.show
                                weight: Font.Medium
                                color: previewArea.containsMouse ? Theme.base : Theme.text
                            }
                            MouseArea {
                                id: previewArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: IslandState.lockPreview = true
                            }
                        }
                    }
                }

                Column {
                    width: parent.width
                    visible: win.page === "system"
                    SettingRow {
                        title: Lang.t.nightLight
                        sub: Lang.t.nightLightSub
                        Segmented {
                            options: [Lang.t.off, Lang.t.on, Lang.t.nightAuto]
                            values: ["off", "on", "auto"]
                            value: Config.opt.nightMode
                            onPicked: v => Config.opt.nightMode = v
                        }
                    }
                    SettingRow {
                        title: Lang.t.nightStrength
                        opacity: Config.opt.nightMode === "off" ? 0.4 : 1
                        Segmented {
                            options: [Lang.t.nightStrong, Lang.t.nightMedium, Lang.t.nightSoft]
                            values: [3500, 4500, 5500]
                            value: Config.opt.nightTemp
                            onPicked: v => Config.opt.nightTemp = v
                        }
                    }
                    SettingRow {
                        title: Lang.t.nightFrom
                        opacity: Config.opt.nightMode === "auto" ? 1 : 0.4
                        Segmented {
                            options: ["19:00", "20:00", "21:00", "22:00"]
                            values: ["19:00", "20:00", "21:00", "22:00"]
                            value: Config.opt.nightFrom
                            onPicked: v => Config.opt.nightFrom = v
                        }
                    }
                    SettingRow {
                        title: Lang.t.nightTo
                        opacity: Config.opt.nightMode === "auto" ? 1 : 0.4
                        Segmented {
                            options: ["06:00", "07:00", "08:00"]
                            values: ["06:00", "07:00", "08:00"]
                            value: Config.opt.nightTo
                            onPicked: v => Config.opt.nightTo = v
                        }
                    }
                    SettingRow {
                        visible: !Edition.priv
                        title: Lang.t.clipboard
                        sub: Lang.t.clipboardSub
                        Toggle { checked: Config.opt.clipboard; onToggled: v => Config.opt.clipboard = v }
                    }
                    SettingRow {
                        visible: !Edition.priv
                        title: Lang.t.welcomeAgain
                        sub: Lang.t.welcomeAgainSub
                        Rectangle {
                            width: 110
                            height: 34
                            radius: 17
                            color: tourArea.containsMouse ? Theme.accent : Theme.surfaceHigh
                            Txt {
                                anchors.centerIn: parent
                                text: Lang.t.show
                                weight: Font.Medium
                                color: tourArea.containsMouse ? Theme.base : Theme.text
                            }
                            MouseArea {
                                id: tourArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: IslandState.welcomeOpen = true
                            }
                        }
                    }
                }

                DisplayPage { visible: win.page === "display" }
                PowerPage { visible: win.page === "power" }
                WindowsPage { visible: win.page === "windows" }
                NotificationsPage { visible: win.page === "notifications" }
                DockPage { visible: win.page === "dock" }
                LockPage { visible: win.page === "lock" }
                ShortcutsPage { visible: win.page === "shortcuts" }
                WidgetsPage { visible: win.page === "widgets" }
                ThemesPage { visible: win.page === "themes" }
                RecoveryPage { visible: win.page === "recovery" }
                GamingPage { visible: win.page === "gaming" }
                PhonePage { visible: win.page === "phone" }
                InputPage { visible: win.page === "input" }
                AppsPage { visible: win.page === "apps" }
                AccountPage { visible: win.page === "account" }
                TimePage { visible: win.page === "time" }
                AboutPage { visible: win.page === "about" }
            }
        }
    }
}
