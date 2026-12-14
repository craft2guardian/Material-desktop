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

    readonly property color m3surface: c.m3surface
    readonly property color m3surfaceContainerLow: c.m3surfaceContainerLow
    readonly property color m3surfaceContainer: c.m3surfaceContainer
    readonly property color m3surfaceContainerHigh: c.m3surfaceContainerHigh
    readonly property color m3surfaceContainerHighest: c.m3surfaceContainerHighest
    readonly property color m3onSurface: c.m3onSurface
    readonly property color m3onSurfaceVariant: c.m3onSurfaceVariant
    readonly property color m3outline: c.m3outline
    readonly property color m3outlineVariant: c.m3outlineVariant
    readonly property color m3primary: c.m3primary
    readonly property color m3onPrimary: c.m3onPrimary
    readonly property color m3primaryContainer: c.m3primaryContainer
    readonly property color m3onPrimaryContainer: c.m3onPrimaryContainer
    readonly property color m3secondaryContainer: c.m3secondaryContainer
    readonly property color m3onSecondaryContainer: c.m3onSecondaryContainer
    readonly property color m3tertiaryContainer: c.m3tertiaryContainer
    readonly property color m3onTertiaryContainer: c.m3onTertiaryContainer
    readonly property color m3error: c.m3error

    // Typography (M3 type scale, roughly). Sizes follow the text size set
    // in Settings > Accessibility; use px() for any other text size.
    readonly property string font: "Roboto Flex"
    readonly property string iconFont: "Material Symbols Rounded"
    readonly property real fontScale: Config.textScale
    readonly property int bodyLarge: px(16)
    readonly property int bodyMedium: px(14)
    readonly property int labelMedium: px(12)
    readonly property int titleMedium: px(16)

    function px(size) {
        return Math.round(size * fontScale);
    }

    // Shape.
    readonly property int radiusSmall: 12
    readonly property int radiusMedium: 16
    readonly property int radiusLarge: 28

    // Motion. With "Reduce motion" on, animations finish instantly; use
    // ms() for any animation duration.
    readonly property bool reduceMotion: Config.reduceMotion
    readonly property int durationShort: ms(150)
    readonly property int durationMedium: ms(250)

    function ms(duration) {
        return reduceMotion ? 0 : duration;
    }

    FileView {
        path: `${Quickshell.env("HOME")}/.config/material-desktop/colors.json`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: c
            property string m3surface: "#141218"
            property string m3surfaceContainerLow: "#1D1B20"
            property string m3surfaceContainer: "#211F26"
            property string m3surfaceContainerHigh: "#2B2930"
            property string m3surfaceContainerHighest: "#36343B"
            property string m3onSurface: "#E6E0E9"
            property string m3onSurfaceVariant: "#CAC4D0"
            property string m3outline: "#938F99"
            property string m3outlineVariant: "#49454F"
            property string m3primary: "#D0BCFF"
            property string m3onPrimary: "#381E72"
            property string m3primaryContainer: "#4F378B"
            property string m3onPrimaryContainer: "#EADDFF"
            property string m3secondaryContainer: "#4A4458"
            property string m3onSecondaryContainer: "#E8DEF8"
            property string m3tertiaryContainer: "#633B48"
            property string m3onTertiaryContainer: "#FFD8E4"
            property string m3error: "#F2B8B5"
        }
    }
}
