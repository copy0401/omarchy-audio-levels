import QtQuick
import Quickshell.Services.Pipewire
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Compact transparent bar widget with two live audio level halves:
//   left  = microphone input  (green, peak-hold marker)
//   right = system output     (Omarchy accent, red on clip)
//
// Interaction:
//   left click  -> toggle mic mute / output mute (per half)
//   wheel       -> adjust that half's volume (5% steps)
//   middle click on the left half -> reset the peak-hold marker
BarWidget {
  id: root
  moduleName: "copy0401.audio-levels"

  // ---------------- nodes ----------------
  readonly property var source: Pipewire.defaultAudioSource
  readonly property var sink: Pipewire.defaultAudioSink

  readonly property bool inAvailable: !!source
  readonly property bool outAvailable: !!sink
  readonly property bool inViaWpctl: UntypedInput.active
  readonly property bool inMuted: inViaWpctl
      ? (!UntypedInput.known || UntypedInput.muted)
      : (source && source.audio ? source.audio.muted : true)
  readonly property bool outMuted: sink && sink.audio ? sink.audio.muted : true

  readonly property real inVolume: inViaWpctl
      ? UntypedInput.volume
      : (source && source.audio ? source.audio.volume : 0)
  readonly property real outVolume: sink && sink.audio ? sink.audio.volume : 0

  // Real-time levels (0..1) from Pipewire peak monitors.
  readonly property real inLevel: inAvailable && !inMuted ? root.clamp01(micMonitor.peak) : 0
  readonly property real outLevel: outAvailable && !outMuted ? root.clamp01(outMonitor.peak) : 0

  readonly property var trackedNodes: {
    var list = []
    if (source) list.push(source)
    if (sink) list.push(sink)
    return list
  }

  readonly property real iconSize: Style.bar.iconSize
  readonly property real barWidth: Style.space(72)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  implicitWidth: content.implicitWidth
  implicitHeight: barSize
  visible: inAvailable || outAvailable

  function clamp01(v) { return Util.clamp(Number(v) || 0, 0, 1) }

  // During wheel adjustment, the bar-end icons briefly show the volume %.
  function percentAfter(delta, current) {
    return Math.round(Util.clamp(current + (delta > 0 ? 0.05 : -0.05), 0, 1) * 100)
  }

  // ---------------- interaction ----------------
  function toggleMicMute() {
    if (inViaWpctl) {
      if (UntypedInput.known) UntypedInput.setMuted(!UntypedInput.muted)
    } else if (source && source.audio) {
      source.audio.muted = !source.audio.muted
    }
  }

  function adjustMicVolume(delta) {
    var step = delta > 0 ? 0.05 : -0.05
    if (inViaWpctl) {
      if (UntypedInput.known) UntypedInput.setVolume(inVolume + step)
    } else if (source && source.audio) {
      source.audio.volume = Util.clamp(inVolume + step, 0, 1)
    }
  }

  function toggleOutputMute() {
    if (sink && sink.audio) sink.audio.muted = !sink.audio.muted
  }

  function adjustOutputVolume(delta) {
    var step = delta > 0 ? 0.05 : -0.05
    if (sink && sink.audio) sink.audio.volume = Util.clamp(outVolume + step, 0, 1)
  }

  // Track both nodes and run real-time peak monitors on each.
  PwObjectTracker { objects: root.trackedNodes }
  PwNodePeakMonitor { id: micMonitor; node: root.source; enabled: root.inAvailable }
  PwNodePeakMonitor { id: outMonitor; node: root.sink; enabled: root.outAvailable }

  Row {
    id: content
    anchors.centerIn: parent
    height: root.iconSize
    spacing: 0

    Item {
      id: barSlot
      width: root.barWidth
      height: root.iconSize

      LevelBar {
        id: levelBar
        anchors.centerIn: parent
        width: root.barWidth
        leftValue: root.inLevel
        rightValue: root.outLevel
        leftMuted: root.inMuted || !root.inAvailable
        rightMuted: root.outMuted || !root.outAvailable
        // Distinct colors: mic = green, system output = Omarchy theme accent (blue).
        leftFillColor: "#4fb05a"
        rightFillColor: Commons.Color.accent
        fontFamily: root.fontFamily
        iconSize: root.iconSize
      }

      Timer {
        id: leftPercentTimer
        interval: 500
        onTriggered: levelBar.leftShowPercent = false
      }
      Timer {
        id: rightPercentTimer
        interval: 500
        onTriggered: levelBar.rightShowPercent = false
      }

      // Left half: mic mute on click, volume on wheel, peak reset on middle click.
      MouseArea {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width / 2
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
          if (mouse.button === Qt.MiddleButton) levelBar.resetPeakHold()
          else root.toggleMicMute()
        }
        onWheel: function(wheel) {
          levelBar.leftPercent = root.percentAfter(wheel.angleDelta.y, root.inVolume)
          levelBar.leftShowPercent = true
          leftPercentTimer.restart()
          root.adjustMicVolume(wheel.angleDelta.y)
          wheel.accepted = true
        }
      }

      // Right half: output mute on click, volume on wheel.
      MouseArea {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width / 2
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggleOutputMute()
        onWheel: function(wheel) {
          levelBar.rightPercent = root.percentAfter(wheel.angleDelta.y, root.outVolume)
          levelBar.rightShowPercent = true
          rightPercentTimer.restart()
          root.adjustOutputVolume(wheel.angleDelta.y)
          wheel.accepted = true
        }
      }
    }
  }
}
