pragma Singleton
import QtQuick

QtObject {
    readonly property bool graphicsLoad: @graphics_load@
    readonly property bool keyboardSwitch: @keyboard_switch@
    readonly property bool lighting: @lighting@
    readonly property bool keyLights: @key_lights@
}
