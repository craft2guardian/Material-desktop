pragma Singleton

// Material 3 colour roles.
// Defaults are the M3 baseline dark scheme. When matugen writes
// ~/.config/material-desktop/colors.json (see matugen/), the shell
// picks the new colours up live.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property color surface: c.surface
    readonly property color surfaceContainerLow: c.surfaceContainerLow
    readonly property color surfaceContainer: c.surfaceContainer
    readonly property color surfaceContainerHigh: c.surfaceContainerHigh
    readonly property color surfaceContainerHighest: c.surfaceContainerHighest
    readonly property color onSurface: c.onSurface
    readonly property color onSurfaceVariant: c.onSurfaceVariant
    readonly property color outline: c.outline
    readonly property color outlineVariant: c.outlineVariant
    readonly property color primary: c.primary
    readonly property color onPrimary: c.onPrimary
    readonly property color primaryContainer: c.primaryContainer
    readonly property color onPrimaryContainer: c.onPrimaryContainer
    readonly property color secondaryContainer: c.secondaryContainer
    readonly property color onSecondaryContainer: c.onSecondaryContainer
    readonly property color tertiaryContainer: c.tertiaryContainer
    readonly property color onTertiaryContainer: c.onTertiaryContainer
    readonly property color error: c.error

    // Typography (M3 type scale, roughly).
    readonly property string font: "Roboto Flex"
    readonly property string iconFont: "Material Symbols Rounded"
    readonly property int bodyLarge: 16
    readonly property int bodyMedium: 14
    readonly property int labelMedium: 12
    readonly property int titleMedium: 16

    // Shape.
    readonly property int radiusSmall: 12
    readonly property int radiusMedium: 16
    readonly property int radiusLarge: 28

    // Motion.
    readonly property int durationShort: 150
    readonly property int durationMedium: 250

    FileView {
        path: `${Quickshell.env("HOME")}/.config/material-desktop/colors.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: c
            property string surface: "#141218"
            property string surfaceContainerLow: "#1D1B20"
            property string surfaceContainer: "#211F26"
            property string surfaceContainerHigh: "#2B2930"
            property string surfaceContainerHighest: "#36343B"
            property string onSurface: "#E6E0E9"
            property string onSurfaceVariant: "#CAC4D0"
            property string outline: "#938F99"
            property string outlineVariant: "#49454F"
            property string primary: "#D0BCFF"
            property string onPrimary: "#381E72"
            property string primaryContainer: "#4F378B"
            property string onPrimaryContainer: "#EADDFF"
            property string secondaryContainer: "#4A4458"
            property string onSecondaryContainer: "#E8DEF8"
            property string tertiaryContainer: "#633B48"
            property string onTertiaryContainer: "#FFD8E4"
            property string error: "#F2B8B5"
        }
    }
}
