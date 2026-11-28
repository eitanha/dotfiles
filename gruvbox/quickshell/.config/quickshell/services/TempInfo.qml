// coretemp package temperature in °C. hwmon numbers change between
// boots, so the sensor directory is looked up by name once at startup.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property int temperature: -1
    readonly property int level: temperature >= 85 ? 2 : temperature >= 70 ? 1 : 0
    property list<real> history: []

    Process {
        running: true
        command: ["sh", "-c", "grep -lx coretemp /sys/class/hwmon/*/name"]
        stdout: StdioCollector {
            onStreamFinished: {
                const nameFile = text.split("\n")[0];
                if (nameFile)
                    sensor.path = nameFile.replace(/name$/, "temp1_input");
            }
        }
    }

    PolledFile {
        id: sensor
        onLoaded: {
            root.temperature = Math.round(parseInt(text()) / 1000);
            root.history = [...root.history, root.temperature].slice(-60);
        }
    }
}
