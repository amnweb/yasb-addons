pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

// The guide's Workspaces settings: the pills and what komorebi starts with
ColumnLayout {
    id: workspaces

    // The guide (FrameWelcome): its colours, checks and functions
    required property var guide

    component Setting: SettingCard {
        guide: workspaces.guide
    }

    spacing: 8

    Setting {
        title: qsTr("Window icons")
        description: qsTr("The active workspace's pill shows the icons of its windows.")
        key: "workspaceIcons"
    }
    Setting {
        title: qsTr("Hide empty workspaces")
        description: qsTr("Only workspaces with windows, and the active one, get a pill.")
        key: "hideEmptyWorkspaces"
    }
    Setting {
        title: qsTr("Virtual desktops")
        description: qsTr("While komorebi, GlazeWM or LeopardWM isn't running, the pills show Windows' virtual desktops; off shows nothing.")
        key: "virtualDesktops"
    }
    Setting {
        visible: workspaces.guide.checks.komorebi === true
        title: qsTr("Start with komorebi")
        description: qsTr("What the bar's komorebi buttons start, stop and reload with it: whkd for its keys, masir for focus following the mouse, komorebi's own bar.")
        key: "komorebiWith"
        multiple: true
        options: [{ id: "whkd", name: "whkd" }, { id: "masir", name: "masir" }, { id: "bar", name: "komorebi-bar" }]
    }
}
