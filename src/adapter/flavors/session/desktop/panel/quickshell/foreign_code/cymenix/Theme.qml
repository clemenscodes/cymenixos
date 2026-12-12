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
    readonly property color successColor: "@success@"
    readonly property color mutedColor: "@subtext@"
    readonly property color borderColor: "@border@"

    readonly property int barHeight: @bar_height@
    readonly property int barMargin: @bar_margin@
    readonly property int pillHeight: @pill_height@
    readonly property int pillRadius: @pill_radius@
    readonly property int innerRadius: @pill_inner_radius@
    readonly property int pillSpacing: @pill_spacing@
    readonly property int padding: @pill_padding@

    readonly property string fontFamily: "@font_family@"
    readonly property int fontSize: @font_size@
    readonly property string textFamily: "@text_family@"
    readonly property int textSize: @text_size@
    readonly property string symbolFamily: "@symbol_family@"

    readonly property int fadeMs: @fade@
    readonly property int slideMs: @slide@
}
