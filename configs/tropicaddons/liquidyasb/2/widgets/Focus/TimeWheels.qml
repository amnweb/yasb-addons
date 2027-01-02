import QtQuick
import QtQuick.Layouts

// The columns of a time beside each other, with one band of glass across the chosen row
Item {
    default property alias columns: row.data
    Layout.fillWidth: true
    implicitHeight: 114
    Rectangle {
        y: 38
        width: parent.width; height: 38
        radius: 13
        color: Qt.alpha("#ffffff", 0.10)
        border.width: 1
        border.color: Qt.alpha("#ffffff", 0.09)
    }
    RowLayout { id: row; anchors.fill: parent; spacing: 0 }
}
