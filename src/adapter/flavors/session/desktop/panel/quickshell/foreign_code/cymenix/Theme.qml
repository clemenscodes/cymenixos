pragma Singleton
import QtQuick

QtObject {
    readonly property color defaultBg: "@background@"
    readonly property color activeBg: "@accent@"
    readonly property color urgentBg: "@error@"
    readonly property color textColor: "@foreground@"
    readonly property color activeTextColor: "@shadow@"
    readonly property color powerBg: "@error@"
    readonly property color warningColor: "@warning@"
    readonly property color criticalColor: "@error@"
    readonly property color mutedColor: "@subtext@"

    readonly property int barHeight: 60
    readonly property int barMargin: 12
    readonly property int pillHeight: 44
    readonly property int pillRadius: 12
    readonly property int innerRadius: 8
    readonly property int pillSpacing: 4
    readonly property int padding: 14

    readonly property string fontFamily: "@font_family@"
    readonly property int fontSize: @font_size@

    readonly property int fadeMs: 300
}
