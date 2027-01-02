import QtQuick

// What one control says and does. The panel and its gallery draw it, in any size.
QtObject {
    required property string name
    required property string title
    required property string glyph
    // Moves a glyph whose ink is not in the middle of its place
    property real glyphShift: 0
    // What it shows under its name
    property string detail
    property bool on: false
    property bool enabled: true
    // Does something once and is never on. It looks like a key, where a switch is round.
    property bool action: false
    // Opens a page of its own instead of switching something
    property bool navigation: false
    // Its icon switches something of its own, while the rest opens the page. In the smallest size there is only the icon,
    // and a right click opens the page.
    property bool switchable: false
    property string switchTitle
    // Not in the gallery where this PC has nothing for it
    property bool offered: true
    // "tile", "level", "media", "meter", "gauge" or "note"
    property string kind: "tile"
    // A level from 0 to 100
    property real amount: 0
    // What is left, from 0 to 1, or -1 while it is unknown. Each window is { title, share, resetText }.
    property real share: -1
    property var windows: []
    // A gauge: 0 is as it should be, 1 worth a look, 2 nearly at the end
    property int alarm: 0
    // A picture of the weather in place of the glyph, two lines in place of one figure, and other words under a square
    property string picture
    property var lines: []
    property string caption
    // "chatgpt" or "claude": drawn in the service's own colours, with its mark
    property string brand
    // The one number that says most, and what it counts
    property string figure
    property string figureCaption
    property string note
    // { letter, tokens } for each of the last seven days
    property var days: []
    // The first lines of a note, { text, item, ticked, line } each, and its color
    property var sheet: []
    property color ink: "#ffffff"
    signal ticked(int line)
    // What a card can offer to do about what it cannot show
    property string offer
    signal offerTaken
    // A second button on wide tiles
    property string extraGlyph
    property string extraTitle
    signal activated
    signal extra
    signal switched
    signal levelMoved(real value)
}
