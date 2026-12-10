pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.modules.common
import qs.modules.common.models.hyprland
import qs.modules.common.widgets
import qs.services

ContentPage {
    id: page
    forceWidth: true

    property var pending: ({})
    property string saveError: ""
    readonly property bool hasChanges: Object.keys(pending).length > 0

    function stage(option, value) {
        const next = Object.assign({}, pending);
        if (option.value === value)
            delete next[option.key];
        else
            next[option.key] = value;
        pending = next;
        saveError = "";
    }

    function apply() {
        const command = ["python3", HyprlandConfig.configuratorScriptPath, "--file", HyprlandConfig.shellOverridesPath];
        for (const [key, value] of Object.entries(pending)) {
            if (value === "[[EMPTY]]")
                command.push("--reset", key);
            else
                command.push("--set", key, String(value));
        }
        writer.command = command;
        writer.running = true;
    }

    Process {
        id: writer
        onExited: exitCode => {
            if (exitCode === 0)
                page.pending = {};
            else
                page.saveError = Translation.tr("Could not save the Hyprland input settings.");
        }
    }

    component InputSwitch: ConfigSwitch {
        id: control
        required property string key
        objectName: key
        readonly property bool current: page.pending[key] ?? option.value ?? false
        enabled: option.value !== undefined && !writer.running
        checked: current
        onCurrentChanged: checked = current
        onCheckedChanged: if (enabled && checked !== current) page.stage(option, checked)

        HyprlandConfigOption {
            id: option
            key: control.key
        }
    }

    component InputPercent: ConfigSpinBox {
        id: control
        required property string key
        objectName: key
        readonly property int current: Math.round((page.pending[key] ?? option.value ?? 0) * 100)
        enabled: option.value !== undefined && !writer.running
        stepSize: 5
        onCurrentChanged: value = current
        Component.onCompleted: value = current
        onValueChanged: if (enabled && value !== current) page.stage(option, value / 100)

        HyprlandConfigOption {
            id: option
            key: control.key
        }
    }

    HyprlandConfigOption {
        id: acceleration
        key: "input:accel_profile"
    }

    ContentSection {
        icon: "ads_click"
        title: Translation.tr("Pointer")

        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Appearance.colors.colSubtext
            text: Translation.tr("Pointer sensitivity and acceleration apply to both the mouse and trackpad.")
        }

        GroupedList {
            InputPercent {
                icon: "speed"
                text: Translation.tr("Pointer sensitivity (%)")
                key: "input:sensitivity"
                from: -100
                to: 100
            }
            ConfigComboBox {
                buttonIcon: "trending_up"
                text: Translation.tr("Acceleration")
                fieldWidth: 144
                enabled: acceleration.value !== undefined && !writer.running
                currentValue: page.pending[acceleration.key] ?? acceleration.value ?? "[[EMPTY]]"
                model: [
                    {displayName: Translation.tr("Device default"), value: "[[EMPTY]]"},
                    {displayName: Translation.tr("Adaptive"), value: "adaptive"},
                    {displayName: Translation.tr("Flat"), value: "flat"},
                    {displayName: Translation.tr("Custom"), value: "custom"}
                ]
                onSelected: newValue => page.stage(acceleration, newValue)
            }
        }
    }

    ContentSection {
        icon: "mouse"
        title: Translation.tr("Mouse")

        GroupedList {
            InputSwitch {
                buttonIcon: "swap_vert"
                text: Translation.tr("Natural scrolling")
                key: "input:natural_scroll"
            }
            InputPercent {
                icon: "speed"
                text: Translation.tr("Scroll speed (%)")
                key: "input:scroll_factor"
                from: 0
                to: 10000
            }
        }
    }

    ContentSection {
        icon: "touchpad_mouse"
        title: Translation.tr("Trackpad")

        GroupedList {
            InputSwitch {
                buttonIcon: "swap_vert"
                text: Translation.tr("Natural scrolling")
                key: "input:touchpad:natural_scroll"
            }
            InputPercent {
                icon: "speed"
                text: Translation.tr("Scroll speed (%)")
                key: "input:touchpad:scroll_factor"
                from: 0
                to: 10000
            }
            InputSwitch {
                buttonIcon: "touch_app"
                text: Translation.tr("Tap to click")
                key: "input:touchpad:tap_to_click"
            }
            InputSwitch {
                buttonIcon: "keyboard"
                text: Translation.tr("Disable while typing")
                key: "input:touchpad:disable_while_typing"
            }
            InputSwitch {
                buttonIcon: "gesture"
                text: Translation.tr("Two-finger press for right click")
                key: "input:touchpad:clickfinger_behavior"
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        RippleButtonWithIcon {
            objectName: "applyPointerSettings"
            enabled: page.hasChanges && !writer.running
            materialIcon: "check"
            mainText: Translation.tr("Apply system input settings")
            onClicked: page.apply()
        }
        StyledText {
            Layout.fillWidth: true
            visible: page.saveError.length > 0
            wrapMode: Text.Wrap
            text: page.saveError
        }
    }

    ContentSection {
        icon: "instant_mix"
        title: Translation.tr("Settings scrolling")

        GroupedList {
            ConfigSpinBox {
                objectName: "settingsTouchpadSpeed"
                icon: "swipe_vertical"
                text: Translation.tr("Settings touchpad speed (%)")
                from: 25
                to: 400
                stepSize: 5
                value: Config.options.interactions.scrolling.settingsTouchpadSpeed
                onValueChanged: Config.options.interactions.scrolling.settingsTouchpadSpeed = value
            }
        }
    }
}
