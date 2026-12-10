import QtQuick
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.modules.common

Item {
    id: root

    readonly property bool tracking: Config.ready && Config.options.screenTimeEnabled
    readonly property string trackedApp: tracking && !GlobalStates.screenLocked && !idle.isIdle
        ? (ToplevelManager.activeToplevel?.appId ?? "") : ""
    property var history: ({})
    property bool loaded: false
    property bool dirty: false
    property string previousApp: ""
    property double previousTime: 0

    function record(now) {
        const app = previousApp;
        const start = previousTime;
        previousTime = now;
        previousApp = loaded ? trackedApp : "";
        // Ignore timer gaps after suspend or a wall clock adjustment.
        if (!app || now <= start || now - start > 20000)
            return;

        const midnight = new Date(start);
        midnight.setHours(24, 0, 0, 0);
        addTime(new Date(start), app, Math.min(now, midnight.getTime()) - start);
        if (now > midnight.getTime())
            addTime(midnight, app, now - midnight.getTime());
        dirty = true;
    }

    function addTime(date, app, duration) {
        const day = Qt.formatDate(date, "yyyy-MM-dd");
        const apps = history[day] ?? Object.create(null);
        Object.defineProperty(apps, app, {
            value: (Number(apps[app]) || 0) + duration,
            writable: true,
            enumerable: true,
            configurable: true
        });
        history[day] = apps;
    }

    function save(now) {
        if (!dirty)
            return;
        const oldest = new Date(now);
        oldest.setDate(oldest.getDate() - 6);
        const cutoff = Qt.formatDate(oldest, "yyyy-MM-dd");
        for (const day of Object.keys(history)) {
            if (day < cutoff)
                delete history[day];
        }
        dirty = false;
        historyFile.setText(JSON.stringify(history));
    }

    onTrackedAppChanged: record(Date.now())
    onLoadedChanged: record(Date.now())

    IdleMonitor {
        id: idle
        enabled: root.tracking
        timeout: 60
        respectInhibitors: false
    }

    Timer {
        interval: 15000
        running: root.loaded && (root.tracking || root.dirty)
        repeat: true
        onTriggered: {
            const now = Date.now();
            root.record(now);
            root.save(now);
        }
    }

    FileView {
        id: historyFile
        path: root.tracking || root.loaded ? Directories.screenTimePath : ""
        preload: true
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (!data || Array.isArray(data) || typeof data !== "object")
                    throw new Error("Expected a screen time history object");
                root.history = data;
                root.loaded = true;
            } catch (error) {
                console.warn("[ScreenTime] Could not read history:", error);
            }
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root.loaded = true;
            else
                console.warn("[ScreenTime] Could not load history:", error);
        }
        onSaveFailed: error => {
            console.warn("[ScreenTime] Could not save history:", error);
            root.dirty = true;
        }
    }
}
