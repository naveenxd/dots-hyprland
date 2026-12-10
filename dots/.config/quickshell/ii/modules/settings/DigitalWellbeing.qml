pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.widgets
import qs.services

ContentPage {
    id: page

    property var history: ({})
    property bool historyError: false
    property string selectedDate: ""
    readonly property var days: Array.from({length: 7}, (_, index) => {
        const date = new Date(clock.date);
        date.setDate(date.getDate() - 6 + index);
        const apps = Object.entries(history[Qt.formatDate(date, "yyyy-MM-dd")] ?? {})
            .filter(entry => Number.isFinite(entry[1]) && entry[1] > 0)
            .sort((a, b) => b[1] - a[1]);
        return {
            key: Qt.formatDate(date, "yyyy-MM-dd"),
            label: Qt.locale().toString(date, "ddd"),
            date: Qt.locale().toString(date, "dddd, MMMM d"),
            total: apps.reduce((sum, entry) => sum + entry[1], 0),
            apps: apps
        };
    })
    readonly property var today: days[6]
    readonly property var selectedDay: days.find(day => day.key === selectedDate) ?? today
    readonly property real highestTotal: days.reduce((highest, day) => Math.max(highest, day.total), 1)

    function formatDuration(ms) {
        if (ms > 0 && ms < 60000)
            return Translation.tr("<1 min");
        const minutes = Math.floor(ms / 60000);
        if (minutes < 60)
            return Translation.tr("%1 min").arg(minutes);
        return Translation.tr("%1 h %2 min").arg(Math.floor(minutes / 60)).arg(minutes % 60);
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    FileView {
        id: historyFile
        path: Directories.screenTimePath
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const data = JSON.parse(text());
                page.historyError = !data || Array.isArray(data) || typeof data !== "object";
                page.history = page.historyError ? {} : data;
            } catch (error) {
                page.historyError = true;
            }
        }
        onLoadFailed: error => {
            page.historyError = error !== FileViewError.FileNotFound;
            if (!page.historyError)
                page.history = {};
        }
    }

    ContentSection {
        title: Translation.tr("Screen time")
        icon: "timelapse"
        visible: !page.historyError

        GroupedList {
            itemVerticalPadding: 20

            ColumnLayout {
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8

                    StyledText {
                        Layout.fillWidth: true
                        text: page.selectedDay === page.today ? Translation.tr("Today") : page.selectedDay.date
                        color: Appearance.colors.colOnSurfaceVariant
                        wrapMode: Text.Wrap
                    }

                    StyledText {
                        text: page.formatDuration(page.selectedDay.total)
                        color: Appearance.colors.colOnLayer1
                        font.pixelSize: Appearance.font.pixelSize.title
                        font.weight: Font.Medium
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    Repeater {
                        model: page.days
                        delegate: SelectionGroupButton {
                            id: dayButton
                            required property var modelData
                            required property int index
                            objectName: "screenTimeDay" + index
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: 1
                            horizontalPadding: 2
                            verticalPadding: 7
                            buttonText: modelData.label
                            toggled: modelData.key === page.selectedDay.key
                            leftmost: index === 0
                            rightmost: index === 6
                            Accessible.name: modelData.date + ", " + page.formatDuration(modelData.total)
                            onClicked: page.selectedDate = index === 6 ? "" : modelData.key

                            contentItem: Item {
                                implicitHeight: 44 + dayLabel.implicitHeight
                                implicitWidth: dayLabel.implicitWidth

                                Item {
                                    anchors {
                                        top: parent.top
                                        bottom: dayLabel.top
                                        bottomMargin: 6
                                        left: parent.left
                                        right: parent.right
                                    }

                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: Math.min(9, parent.width)
                                        height: Math.max(2, parent.height * dayButton.modelData.total / page.highestTotal)
                                        radius: Math.min(height, width) / 2
                                        color: dayButton.colText
                                        opacity: dayButton.modelData.total > 0 ? 1 : 0.45
                                    }
                                }

                                StyledText {
                                    id: dayLabel
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        bottom: parent.bottom
                                    }
                                    horizontalAlignment: Text.AlignHCenter
                                    text: dayButton.buttonText
                                    color: dayButton.colText
                                    elide: Text.ElideRight
                                }
                            }

                            StyledToolTip {
                                text: dayButton.Accessible.name
                            }
                        }
                    }
                }
            }
        }
    }

    ContentSection {
        title: Translation.tr("App usage")
        icon: "apps"
        visible: !page.historyError

        StyledText {
            Layout.fillWidth: true
            visible: page.selectedDay.apps.length === 0
            wrapMode: Text.Wrap
            color: Appearance.colors.colSubtext
            text: Config.options.screenTimeEnabled && page.selectedDay === page.today
                ? Translation.tr("App usage will appear here as you use your desktop.")
                : Translation.tr("No app usage recorded for this day.")
        }

        GroupedList {
            visible: page.selectedDay.apps.length > 0
            itemVerticalPadding: 12

            ColumnLayout {
                spacing: 0

                Repeater {
                    model: page.selectedDay.apps
                    delegate: ColumnLayout {
                        id: appRow
                        required property var modelData
                        required property int index
                        readonly property var desktopEntry: DesktopEntries.heuristicLookup(modelData[0])
                        Layout.fillWidth: true
                        spacing: 0

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 1
                            visible: appRow.index > 0
                            color: Appearance.colors.colLayer2
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.margins: 8
                            spacing: 12

                            AppIcon {
                                implicitSize: 24
                                source: appRow.desktopEntry?.icon || AppSearch.guessIcon(appRow.modelData[0])
                            }
                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: appRow.desktopEntry?.name || appRow.modelData[0]
                            }
                            StyledText {
                                text: page.formatDuration(appRow.modelData[1])
                                color: Appearance.colors.colOnSurfaceVariant
                            }
                        }
                    }
                }
            }
        }
    }

    ContentSection {
        title: Translation.tr("Tracking")
        icon: "shield"

        GroupedList {
            ConfigSwitch {
                text: Translation.tr("Track screen time")
                buttonIcon: "query_stats"
                checked: Config.options.screenTimeEnabled
                onCheckedChanged: Config.options.screenTimeEnabled = checked
            }
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Appearance.colors.colOnSurfaceVariant
            text: Translation.tr("App identifiers and time totals stay on this PC. Tracking pauses when the screen locks or after one minute without input.")
        }
        StyledText {
            Layout.fillWidth: true
            visible: page.historyError
            wrapMode: Text.Wrap
            text: Translation.tr("Could not read screen time history.")
        }
    }
}
