pragma ComponentBehavior: Bound

// The session as the first powerline segment, user@host like a shell prompt. A click opens the Powerline control
// center: who is signed in and for how long, the colour scheme, how segments meet, whether the bar floats or runs the
// whole edge, where workspaces come from (Windows' virtual desktops, komorebi or GlazeWM), and lock, sleep, sign out,
// restart and shut down as a chain of segments. Sign out, restart and shut down ask for a second click.
import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../PlKit"

Item {
    id: root

    component Icons: QtObject {
        property string prompt
        property string user
        property string lock
        property string sleep
        property string signout
        property string restart
        property string shutdown
        property string windows
        property string komorebi
        property string glazewm
    }

    component Settings: QtObject {
        required property Theme theme

        // The segment's place in the scheme's colours, from the bar's outer ends inwards
        property int tone: 0
        property color fill: Powerline.fill(tone)
        property color ink: Powerline.ink(tone)
        // {user} is the Windows account name and {host} the PC's name
        property string label: "{user}@{host}"
        property bool lowercase: true
        // Shows the glyph in front of the label
        property bool showIcon: true
        // Keys that open the popup, such as "alt+shift+p"; "" for none
        property string hotkey: ""
        // Milliseconds a power action waits for its second click
        property int confirmTimeout: 3000
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: theme.bar.iconFont.pixelSize
        readonly property Icons icons: Icons {
            prompt: "\ue756"
            user: "\ue77b"
            lock: "\ue72e"
            sleep: "\ue708"
            signout: "\uf3b1"
            restart: "\ue777"
            shutdown: "\ue7e8"
            windows: "\ue7c4"
            komorebi: "\uf246"
            glazewm: "\ueca5"
        }
        property int popupWidth: 380
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color chipColor: theme.colors.control
        property color chipHoverColor: theme.colors.controlHover
        property color chipBorderColor: theme.colors.controlBorder
        property color selectedColor: theme.colors.accent
        property color warnColor: theme.colors.critical
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 15
        popupTitleFont.weight: Font.Bold
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        popupIconFont.pixelSize: 15
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property string account: Environment.value("USERNAME")
    readonly property string host: Environment.value("COMPUTERNAME")
    readonly property string text: {
        const value = settings.label.replace("{user}", account).replace("{host}", host)
        return settings.lowercase ? value.toLowerCase() : value
    }
    readonly property var actions: [
        { id: "lock", label: qsTr("Lock"), glyph: settings.icons.lock, confirm: false },
        { id: "sleep", label: qsTr("Sleep"), glyph: settings.icons.sleep, confirm: false },
        { id: "signout", label: qsTr("Sign out"), glyph: settings.icons.signout, confirm: true },
        { id: "restart", label: qsTr("Restart"), glyph: settings.icons.restart, confirm: true },
        { id: "shutdown", label: qsTr("Shut down"), glyph: settings.icons.shutdown, confirm: true }
    ]
    // The power action waiting for its second click, and the one under the pointer
    property string armed: ""
    property string hint: ""

    function uptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        return days > 0 ? `${days}d ${hours}h ${minutes}m` : hours > 0 ? `${hours}h ${minutes}m` : `${minutes}m`
    }

    function togglePopup() {
        if (!popup.visible) {
            session.refresh()
            armed = ""
        }
        popup.toggle()
    }

    function act(action: var) {
        if (action.confirm && armed !== action.id) {
            armed = action.id
            disarm.restart()
            return
        }
        armed = ""
        popup.close()
        session.run(action.id)
    }

    implicitWidth: segment.implicitWidth
    implicitHeight: segment.implicitHeight

    Component.onDestruction: popup.hide()

    User {
        id: user
    }

    PowerSession {
        id: session
    }

    Timer {
        id: disarm

        interval: root.settings.confirmTimeout
        onTriggered: root.armed = ""
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.togglePopup()
    }

    Segment {
        id: segment

        anchors.fill: parent
        home: Qt.resolvedUrl(".")
        fill: root.settings.fill
        ink: root.settings.ink
        acceptedButtons: Qt.LeftButton
        showToolTip: !popup.visible
        toolTip: user.name
        onClicked: root.togglePopup()

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.settings.showIcon
            text: root.settings.icons.prompt
            textFormat: Text.PlainText
            color: segment.shownInk
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            textFormat: Text.PlainText
            color: segment.shownInk
        }
    }

    PlPopup {
        id: popup

        host: root
        bar: root.bar
        theme: root.theme
        font: root.settings.popupFont
        tone: root.settings.tone
        glyph: root.settings.icons.prompt
        heading: root.text
        detail: session.uptime > 0 ? qsTr("up %1").arg(root.uptimeText(session.uptime)) : ""
        popupWidth: root.settings.popupWidth

        // Who is signed in
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Item {
                implicitWidth: 44
                implicitHeight: 44

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: root.settings.chipColor
                    visible: user.picture.toString() === ""

                    Text {
                        anchors.centerIn: parent
                        text: root.settings.icons.user
                        textFormat: Text.PlainText
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupIconFont
                    }
                }

                Image {
                    id: picture

                    anchors.fill: parent
                    source: user.picture
                    sourceSize: Qt.size(88, 88)
                    fillMode: Image.PreserveAspectCrop
                    mipmap: true
                    visible: false
                }

                MultiEffect {
                    anchors.fill: picture
                    source: picture
                    visible: user.picture.toString() !== ""
                    maskEnabled: true
                    maskSource: pictureMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }

                Item {
                    id: pictureMask

                    anchors.fill: parent
                    layer.enabled: true
                    visible: false

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "black"
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    Layout.fillWidth: true
                    text: user.name
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.popupTextColor
                    font: root.settings.popupTitleFont
                }

                Text {
                    Layout.fillWidth: true
                    text: [user.email, user.accountType].filter(part => part !== "").join(" · ")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.popupFont
                }
            }
        }

        Caption {
            theme: root.theme
            text: qsTr("scheme")
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: Powerline.schemes

                delegate: Rectangle {
                    id: chip

                    required property var modelData
                    readonly property bool current: Powerline.schemeId === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 34
                    radius: 8
                    color: chipArea.containsMouse ? root.settings.chipHoverColor : root.settings.chipColor
                    border.width: current ? 2 : 1
                    border.color: current ? root.settings.selectedColor : root.settings.chipBorderColor
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.checked: current

                    // The name takes what the chain leaves, and is cut short if it still doesn't fit
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        // The scheme's first colours as a short chain
                        Row {
                            Layout.alignment: Qt.AlignVCenter
                            // The last point reaches past the row
                            Layout.rightMargin: Powerline.depth(16, Powerline.separator)
                            spacing: Powerline.gap

                            Repeater {
                                model: 4

                                delegate: Segment {
                                    required property int index

                                    height: 16
                                    inset: 0
                                    padding: 3
                                    interactive: false
                                    animateWidth: false
                                    fill: chip.modelData.segments[index]
                                    ink: chip.modelData.inks[index]
                                    leftEdge: index === 0 ? "cap" : "in"
                                    rightEdge: "out"
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: chip.modelData.name
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: root.settings.popupTextColor
                            font: root.settings.popupFont
                        }
                    }

                    MouseArea {
                        id: chipArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Powerline.setScheme(chip.modelData.id)
                    }
                }
            }
        }

        Caption {
            theme: root.theme
            text: qsTr("separator")
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: Powerline.separators

                delegate: Rectangle {
                    id: styleChip

                    required property var modelData
                    readonly property bool current: Powerline.separator === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 54
                    radius: 8
                    color: styleArea.containsMouse ? root.settings.chipHoverColor : root.settings.chipColor
                    border.width: current ? 2 : 1
                    border.color: current ? root.settings.selectedColor : root.settings.chipBorderColor
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.checked: current

                    Column {
                        anchors.centerIn: parent
                        spacing: 6

                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: Powerline.gapFor(styleChip.modelData.id)

                            Repeater {
                                model: 3

                                delegate: Segment {
                                    required property int index

                                    height: 16
                                    inset: 0
                                    padding: 4
                                    interactive: false
                                    animateWidth: false
                                    style: styleChip.modelData.id
                                    tone: index
                                    leftEdge: index === 0 ? "cap" : "in"
                                    rightEdge: index === 2 ? "cap" : "out"
                                }
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: styleChip.modelData.name
                            textFormat: Text.PlainText
                            color: root.settings.popupTextColor
                            font: root.settings.popupFont
                        }
                    }

                    MouseArea {
                        id: styleArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Powerline.setSeparator(styleChip.modelData.id)
                    }
                }
            }
        }

        Switch {
            Layout.fillWidth: true
            text: qsTr("Gap between segments")
            enabled: Powerline.separator !== "block"
            checked: Powerline.spaced || Powerline.separator === "block"
            onToggled: Powerline.setSpaced(checked)
        }

        Caption {
            theme: root.theme
            text: qsTr("bar")
        }

        // Floating clear of the screen's edges, or across the whole edge
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: Powerline.barStyles

                delegate: Rectangle {
                    id: barChip

                    required property var modelData
                    readonly property bool current: Powerline.barStyle === modelData.id
                    readonly property bool floats: modelData.id === "floating"

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 54
                    radius: 8
                    color: barArea.containsMouse ? root.settings.chipHoverColor : root.settings.chipColor
                    border.width: current ? 2 : 1
                    border.color: current ? root.settings.selectedColor : root.settings.chipBorderColor
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.checked: current

                    Row {
                        anchors.centerIn: parent
                        spacing: 12

                        // A small screen with the bar along its top
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 52
                            height: 30
                            radius: 4
                            color: "transparent"
                            border.width: 1
                            border.color: root.settings.chipBorderColor

                            Rectangle {
                                x: barChip.floats ? 4 : 1
                                y: barChip.floats ? 4 : 1
                                width: parent.width - 2 * x
                                height: 7
                                radius: barChip.floats ? 3.5 : 0
                                color: barChip.current ? root.settings.selectedColor : Powerline.fill(0)
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: barChip.modelData.name
                            textFormat: Text.PlainText
                            color: root.settings.popupTextColor
                            font: root.settings.popupFont
                        }
                    }

                    MouseArea {
                        id: barArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Powerline.setBarStyle(barChip.modelData.id)
                    }
                }
            }
        }

        Caption {
            theme: root.theme
            text: qsTr("workspaces")
        }

        // Where the workspaces segment gets its workspaces
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: Powerline.windowManagers

                delegate: Rectangle {
                    id: managerChip

                    required property var modelData
                    readonly property bool current: Powerline.windowManager === modelData.id

                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: 54
                    radius: 8
                    color: managerArea.containsMouse ? root.settings.chipHoverColor : root.settings.chipColor
                    border.width: current ? 2 : 1
                    border.color: current ? root.settings.selectedColor : root.settings.chipBorderColor
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: modelData.name
                    Accessible.checked: current

                    Column {
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.settings.icons[managerChip.modelData.id] ?? ""
                            color: managerChip.current ? root.settings.selectedColor : root.settings.popupTextColor
                            font: root.settings.popupIconFont
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: managerChip.modelData.name
                            textFormat: Text.PlainText
                            color: root.settings.popupTextColor
                            font: root.settings.popupFont
                        }
                    }

                    MouseArea {
                        id: managerArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Powerline.setWindowManager(managerChip.modelData.id)
                    }
                }
            }
        }

        Caption {
            theme: root.theme
            text: qsTr("session")
        }

        // Lock, sleep, sign out, restart and shut down as a chain of segments
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: Powerline.gap

            Repeater {
                model: root.actions

                delegate: Segment {
                    id: action

                    required property var modelData
                    required property int index

                    height: 36
                    inset: 0
                    padding: 13
                    animateWidth: false
                    tone: index + 1
                    alert: root.armed === modelData.id
                    acceptedButtons: Qt.LeftButton
                    leftEdge: index === 0 ? "cap" : "in"
                    rightEdge: index === root.actions.length - 1 ? "cap" : "out"
                    Accessible.name: modelData.label
                    onClicked: root.act(action.modelData)
                    onHoveredChanged: {
                        if (hovered)
                            root.hint = modelData.label
                        else if (root.hint === modelData.label)
                            root.hint = ""
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: action.modelData.glyph
                        textFormat: Text.PlainText
                        color: action.shownInk
                        font: root.settings.popupIconFont
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: {
                const armed = root.actions.find(action => action.id === root.armed)
                return armed ? qsTr("Click again to %1").arg(armed.label.toLowerCase()) : root.hint || " "
            }
            textFormat: Text.PlainText
            color: root.armed !== "" ? root.settings.warnColor : root.settings.popupSecondaryTextColor
            font: root.settings.popupFont
        }
    }
}
