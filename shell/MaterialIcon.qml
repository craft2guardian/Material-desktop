// A Material Symbols glyph, chosen by name (e.g. "search", "wifi").
// Needs the Material Symbols Rounded font installed.
import QtQuick

Text {
    property string icon: ""
    property real size: 20
    property bool filled: false

    text: icon
    font.family: Theme.iconFont
    font.pixelSize: size
    font.variableAxes: ({ "FILL": filled ? 1 : 0, "opsz": size })
    color: Theme.m3onSurface
    renderType: Text.NativeRendering
}
