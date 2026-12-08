pragma Singleton
import QtQuick
import Quickshell.Io

// Follows the voxtype push-to-talk daemon state via
// `voxtype status --follow --format json`, which streams one JSON line per
// state change (alt: "idle" | "recording" | "transcribing" | "stopped").
// Used by the bar's recording dot. If the follow process dies (e.g. the
// daemon is restarted), it is relaunched after a short delay.
Item {
    id: root
    visible: false

    readonly property string state:     _state
    readonly property bool   recording: _state === "recording"

    // True once audio is actually flowing. `voxtype status` flips to
    // "recording" ~10ms after `record start`, but the PipeWire source
    // only leaves SUSPENDED ~150-250ms later (longer when a Bluetooth
    // headset must switch profiles) – so the raw state lies and the first
    // syllables get clipped if you speak on the dot. Gate the go-signal
    // behind a settle delay; the bar shows amber until this flips.
    readonly property bool   capturing: _capturing
    // Settle delay in ms – covers the mic-resume latency measured here
    // (~200ms worst case on this machine). Raise it if the first word
    // still clips (e.g. slow Bluetooth profile switches need ~1000).
    readonly property int    armDelayMs: 600

    property string _state: "idle"
    property bool _capturing: false

    Timer {
        id: armTimer
        interval: root.armDelayMs
        onTriggered: {
            // Only go solid if we're still holding the key.
            if (root._state === "recording")
                root._capturing = true
        }
    }

    on_StateChanged: {
        if (_state === "recording") {
            armTimer.restart()
        } else {
            armTimer.stop()
            _capturing = false
        }
    }

    Process {
        id: proc
        command: ["voxtype", "status", "--follow", "--format", "json"]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                try {
                    const j = JSON.parse(line.trim())
                    if (j.alt) root._state = j.alt
                } catch (e) {}
            }
        }
        onExited: {
            // Don't leave a stuck dot while the daemon is gone; the
            // relaunched follow prints the current state on startup.
            root._state = "idle"
            restartTimer.start()
        }
    }

    Timer {
        id: restartTimer
        interval: 2000
        onTriggered: proc.running = true
    }
}
