pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: stats

    // -------- short values for pill text --------

    property int cpuPercent: 0
    property int memPercent: 0
    property string diskUsage: ""
    property int tempC: 0
    property int psuWatts: 0

    // -------- detail for tooltips --------

    property string cpuModel: ""
    property int cpuCores: 0
    property real loadAvg1: 0
    property real loadAvg5: 0
    property real loadAvg15: 0

    property real memTotalGib: 0
    property real memUsedGib: 0
    property real memAvailGib: 0
    property real memCachedGib: 0
    property real swapTotalGib: 0
    property real swapUsedGib: 0

    property string diskFs: ""
    property string diskSize: ""
    property string diskUsed: ""
    property string diskAvail: ""
    property string diskMount: ""

    property var perCoreTempC: ({})

    property var psuRails: ({})

    // -------- internal state --------

    property int _prevTotal: 0
    property int _prevIdle: 0
    property string _mainTempPath: ""
    property var _coreTempPaths: []
    property var _coreTempLabels: ({})
    property var _psuPaths: []
    property var _psuLabels: ({})

    readonly property string cpuTooltip: {
        let s = stats.cpuModel || "CPU"
        if (stats.cpuCores > 0) s += " · " + stats.cpuCores + " cores"
        s += "\nUsage:      " + stats.cpuPercent + "%"
        s += "\nLoad avg:   " + stats.loadAvg1.toFixed(2)
              + "  " + stats.loadAvg5.toFixed(2)
              + "  " + stats.loadAvg15.toFixed(2)
              + "   (1 / 5 / 15 min)"
        return s
    }

    readonly property string memTooltip: {
        const usedPct = stats.memPercent
        let s = "Memory      " + usedPct + "%"
        s += "\nUsed:       " + stats.memUsedGib.toFixed(2) + " GiB"
        s += "\nAvailable:  " + stats.memAvailGib.toFixed(2) + " GiB"
        s += "\nCached:     " + stats.memCachedGib.toFixed(2) + " GiB"
        s += "\nTotal:      " + stats.memTotalGib.toFixed(2) + " GiB"
        if (stats.swapTotalGib > 0) {
            const swapPct = stats.swapTotalGib > 0
                ? Math.round(100 * stats.swapUsedGib / stats.swapTotalGib)
                : 0
            s += "\n\nSwap " + swapPct + "%:  "
                  + stats.swapUsedGib.toFixed(2) + " / "
                  + stats.swapTotalGib.toFixed(2) + " GiB"
        }
        return s
    }

    readonly property string diskTooltip: {
        let s = "Disk " + (stats.diskMount || "/")
        if (stats.diskFs) s += "  (" + stats.diskFs + ")"
        s += "\nUsed:       " + (stats.diskUsed || "?")
        s += "\nFree:       " + (stats.diskAvail || "?")
        s += "\nTotal:      " + (stats.diskSize || "?")
        s += "\nIn use:     " + (stats.diskUsage || "?")
        return s
    }

    readonly property string tempTooltip: {
        let s = "CPU temperature  " + stats.tempC + "°C"
        const cores = Object.keys(stats.perCoreTempC)
        if (cores.length > 0) {
            s += "\n"
            cores.sort()
            for (let i = 0; i < cores.length; i++) {
                s += "\n" + cores[i].padEnd(10) + " " + stats.perCoreTempC[cores[i]] + "°C"
            }
        }
        return s
    }

    readonly property string psuTooltip: {
        let s = "PSU output  " + stats.psuWatts + " W"
        const rails = Object.keys(stats.psuRails)
        if (rails.length > 0) {
            s += "\n"
            for (let i = 0; i < rails.length; i++) {
                s += "\n" + rails[i].padEnd(10) + " " + stats.psuRails[rails[i]] + " W"
            }
        }
        return s
    }

    // -------- pollers --------
    // Every value of the kernel is read in place through a FileView; only the disk usage and
    // the search for the sensors of the temperature, both every 30 seconds, start a process.

    readonly property Timer _tick: Timer {
        running: true
        interval: Settings.panel.intervals.statistics.kernel.milliseconds
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            statFile.reload()
            loadFile.reload()
            memFile.reload()
            if (stats._mainTempPath !== "") mainTempFile.reload()
            const views = coreTempViews.instances
            for (let i = 0; i < views.length; i++) views[i].reload()
            const psuViews = psuPowerViews.instances
            for (let i = 0; i < psuViews.length; i++) psuViews[i].reload()
        }
    }

    readonly property Timer _slowTick: Timer {
        running: true
        interval: Settings.panel.intervals.statistics.discovery.milliseconds
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            diskProc.running = true
            cpuInfoFile.reload()
            sensorProc.running = true
        }
    }

    readonly property FileView _statFile: FileView {
        id: statFile
        path: "/proc/stat"
        onLoaded: {
            const line = statFile.text().split("\n")[0]
            const parts = line.trim().split(/\s+/)
            if (parts.length < 5) return
            const user = parseInt(parts[1]) || 0
            const nice = parseInt(parts[2]) || 0
            const sys = parseInt(parts[3]) || 0
            const idle = parseInt(parts[4]) || 0
            const iowait = parseInt(parts[5]) || 0
            const total = user + nice + sys + idle + iowait
            const idleAll = idle + iowait
            const dTotal = total - stats._prevTotal
            const dIdle = idleAll - stats._prevIdle
            if (stats._prevTotal > 0 && dTotal > 0) {
                stats.cpuPercent = Math.round(100 * (dTotal - dIdle) / dTotal)
            }
            stats._prevTotal = total
            stats._prevIdle = idleAll
        }
    }

    readonly property FileView _loadFile: FileView {
        id: loadFile
        path: "/proc/loadavg"
        onLoaded: {
            const lp = loadFile.text().trim().split(/\s+/)
            stats.loadAvg1 = parseFloat(lp[0]) || 0
            stats.loadAvg5 = parseFloat(lp[1]) || 0
            stats.loadAvg15 = parseFloat(lp[2]) || 0
        }
    }

    readonly property FileView _cpuInfoFile: FileView {
        id: cpuInfoFile
        path: "/proc/cpuinfo"
        onLoaded: {
            const text = cpuInfoFile.text()
            const m = text.match(/^model name\s*:\s*(.+)$/m)
            if (m) stats.cpuModel = m[1].trim()
            const processors = text.match(/^processor/gm)
            stats.cpuCores = processors ? processors.length : 0
        }
    }

    readonly property FileView _memFile: FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            let total = 0, avail = 0, cached = 0, free = 0
            let swapTotal = 0, swapFree = 0
            memFile.text().split("\n").forEach(function(l) {
                const m = l.match(/^(\w+):\s+(\d+)/)
                if (!m) return
                const v = parseInt(m[2])
                switch (m[1]) {
                    case "MemTotal": total = v; break
                    case "MemAvailable": avail = v; break
                    case "MemFree": free = v; break
                    case "Cached": cached = v; break
                    case "SwapTotal": swapTotal = v; break
                    case "SwapFree": swapFree = v; break
                }
            })
            if (total > 0) {
                const KiB_TO_GiB = 1.0 / (1024 * 1024)
                stats.memTotalGib = total * KiB_TO_GiB
                stats.memAvailGib = avail * KiB_TO_GiB
                stats.memCachedGib = cached * KiB_TO_GiB
                stats.memUsedGib = (total - avail) * KiB_TO_GiB
                stats.memPercent = Math.round(100 * (total - avail) / total)
                stats.swapTotalGib = swapTotal * KiB_TO_GiB
                stats.swapUsedGib = (swapTotal - swapFree) * KiB_TO_GiB
            }
        }
    }

    readonly property Process _diskProc: Process {
        id: diskProc
        command: ["sh", "-c", "df -h --output=fstype,size,used,avail,pcent,target / | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split(/\s+/)
                if (parts.length >= 6) {
                    stats.diskFs = parts[0]
                    stats.diskSize = parts[1]
                    stats.diskUsed = parts[2]
                    stats.diskAvail = parts[3]
                    stats.diskUsage = parts[4]
                    stats.diskMount = parts[5]
                }
            }
        }
    }

    // The sensors live below directories whose index the kernel picks at boot, so a shell
    // expands their patterns; the timer above reads the files it finds. The first argument
    // is the device of the sensor of the temperature of the settings, the second the name of
    // the sensor of the power supply, each empty where the settings name none.
    readonly property Process _sensorProc: Process {
        id: sensorProc
        command: ["sh", "-c",
            "for f in \"/sys/devices/$1\"/hwmon/hwmon*/temp1_input " +
            "/sys/class/hwmon/hwmon*/temp1_input; do " +
            "  if [ -r \"$f\" ]; then echo \"main=$f\"; fi; " +
            "done; " +
            "for f in \"/sys/devices/$1\"/hwmon/hwmon*/temp[0-9]_label; do " +
            "  if [ -r \"$f\" ]; then echo \"core $(cat \"$f\")=${f%_label}_input\"; fi; " +
            "done; " +
            "[ -n \"$2\" ] || exit 0; " +
            "for d in /sys/class/hwmon/hwmon*; do " +
            "  [ \"$(cat \"$d/name\" 2>/dev/null)\" = \"$2\" ] || continue; " +
            "  for f in \"$d\"/power*_label; do " +
            "    if [ -r \"$f\" ]; then echo \"psu $(cat \"$f\")=${f%_label}_input\"; fi; " +
            "  done; " +
            "  break; " +
            "done",
            "sensors",
            Settings.panel.temperature.sensor || "",
            Settings.panel.power_supply.sensor || ""]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n")
                let main = ""
                const paths = []
                const labels = {}
                const psuPaths = []
                const psuLabels = {}
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()
                    if (line.startsWith("main=")) {
                        if (main === "") main = line.substring(5)
                    } else if (line.startsWith("core ")) {
                        const m = line.match(/^core\s+(.+?)=(\S+)$/)
                        if (m) {
                            labels[m[2]] = m[1]
                            paths.push(m[2])
                        }
                    } else if (line.startsWith("psu ")) {
                        const m = line.match(/^psu\s+(.+?)=(\S+)$/)
                        if (m) {
                            psuLabels[m[2]] = m[1]
                            psuPaths.push(m[2])
                        }
                    }
                }
                stats._coreTempLabels = labels
                stats._coreTempPaths = paths
                stats._mainTempPath = main
                stats._psuLabels = psuLabels
                stats._psuPaths = psuPaths
            }
        }
    }

    readonly property FileView _mainTempFile: FileView {
        id: mainTempFile
        path: stats._mainTempPath
        onLoaded: {
            const v = parseInt(mainTempFile.text().trim())
            if (!isNaN(v)) stats.tempC = Math.round(v / 1000)
        }
    }

    function _collectCoreTemps() {
        const cores = {}
        const views = coreTempViews.instances
        for (let i = 0; i < views.length; i++) {
            const view = views[i]
            const label = stats._coreTempLabels[view.path]
            if (label !== undefined && view.celsius !== null) cores[label] = view.celsius
        }
        stats.perCoreTempC = cores
    }

    readonly property Variants _coreTempViews: Variants {
        id: coreTempViews
        model: stats._coreTempPaths
        onInstancesChanged: stats._collectCoreTemps()

        FileView {
            id: coreTempFile
            required property string modelData
            property var celsius: null
            path: modelData
            onLoaded: {
                const v = parseInt(coreTempFile.text().trim())
                celsius = isNaN(v) ? null : Math.round(v / 1000)
                stats._collectCoreTemps()
            }
            onLoadFailed: {
                celsius = null
                stats._collectCoreTemps()
            }
        }
    }

    // A Corsair PSU (HXi, RMi, AXi) reports its output power through the corsair-psu hwmon
    // driver in microwatts. Without one the search finds no file and the pill stays hidden.
    function _collectPsuPower() {
        let total = 0
        const rails = {}
        const views = psuPowerViews.instances
        for (let i = 0; i < views.length; i++) {
            const view = views[i]
            const label = stats._psuLabels[view.path]
            if (label === undefined || view.watts === null) continue
            if (label === "power total") total = view.watts
            else rails[label.replace(/^power\s+/, "")] = view.watts
        }
        stats.psuWatts = total
        stats.psuRails = rails
    }

    readonly property Variants _psuPowerViews: Variants {
        id: psuPowerViews
        model: stats._psuPaths
        onInstancesChanged: stats._collectPsuPower()

        FileView {
            id: psuPowerFile
            required property string modelData
            property var watts: null
            path: modelData
            onLoaded: {
                const v = parseInt(psuPowerFile.text().trim())
                watts = isNaN(v) ? null : Math.round(v / 1000000)
                stats._collectPsuPower()
            }
            onLoadFailed: {
                watts = null
                stats._collectPsuPower()
            }
        }
    }
}
