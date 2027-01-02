import QtQuick

// A small coloured picture of the weather, drawn once for each size
Image {
    property string name
    property int size: 22
    width: size; height: size
    sourceSize: Qt.size(size, size)
    source: name ? Qt.resolvedUrl(`../../assets/weather/${name}.svg`) : ""
    Accessible.ignored: true
}
