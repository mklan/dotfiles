import QtQuick
import "../.."
import "../../services"

// Recording dot – shown while the voxtype daemon is recording
// (SUPER+V push-to-talk in hypr/conf/binds.lua). Sits right of the weather
// widget in the bar center.
//
// Two phases, because `voxtype status` reports "recording" before the mic
// is actually capturing (~200ms PipeWire resume here, more on Bluetooth
// profile switches): amber while arming – wait for solid red, then speak.
Rectangle {
    id: root
    width: 8
    height: 8
    radius: 4
    color: VoxtypeService.capturing ? Theme.recording : Theme.warningOrange
    visible: VoxtypeService.recording
}
