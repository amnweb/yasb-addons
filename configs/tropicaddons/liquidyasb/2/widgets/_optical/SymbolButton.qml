import QtQuick

// A round glass button that holds one glyph; `tip` is its spoken name
GlassAction {
    id: button
    property string glyph
    property string tip
    property int size: 18
    implicitWidth: 34
    implicitHeight: 34
    padding: 0; leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
    quiet: true
    opticalKind: "symbol"
    Accessible.name: tip
    contentItem: Symbol {
        text: button.glyph
        size: button.size
        color: button.enabled ? button.textColor : button.offTextColor
    }
}
