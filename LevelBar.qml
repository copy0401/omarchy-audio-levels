import QtQuick
import qs.Commons
import qs.Commons as Commons

// Single horizontal level bar split into two halves:
//   left fill  grows from the center toward the left  (microphone input)
//   right fill grows from the center toward the right (system output)
//
// The input half uses a three-zone dB scale:
//   -60..-12 dB  green   (#00e676)  normal
//   -12..-3 dB   amber   (#ffd600)  hot
//   -3..0 dB     red     (#ff1744)  clipping
// The peak-hold marker is bright white until it reaches the red zone, where
// it latches to pure red and stays until manually reset (middle click).
Item {
  id: root

  property real leftValue: 0
  property real rightValue: 0
  property bool leftMuted: false
  property bool rightMuted: false

  // Two distinct Omarchy theme colors, one per half.
  property color leftFillColor: Commons.Color.accent
  property color rightFillColor: Commons.Color.foreground

  // Input zones (linear peak thresholds derived from dB).
  readonly property real warnThreshold: 0.251  // -12 dB
  readonly property real clipThreshold: 0.708  // -3 dB
  property color safeColor: "#00e676"
  property color warnColor: "#ffd600"
  property color clipColor: "#ff1744"

  // Peak-hold colors.
  property color peakLineColor: "#ffffff"
  property color peakLatchColor: "#ff0000"

  // Icons drawn inside the bar ends, replaced by % during wheel adjustment.
  property string fontFamily: ""
  property real iconSize: Style.bar.iconSize
  property bool leftShowPercent: false
  property bool rightShowPercent: false
  property int leftPercent: 0
  property int rightPercent: 0

  implicitWidth: Style.space(72)
  implicitHeight: Style.space(12)

  function clamp01(v) { return Util.clamp(Number(v) || 0, 0, 1) }
  readonly property real leftLevel: root.clamp01(root.leftValue)
  readonly property real rightLevel: root.clamp01(root.rightValue)
  readonly property bool rightClip: root.rightLevel > 0.95

  // Color for a given input level (green -> amber -> red).
  function inputColor(level) {
    if (level >= root.clipThreshold) return root.clipColor
    if (level >= root.warnThreshold) return root.warnColor
    return root.safeColor
  }

  // ---- Peak hold: jump up instantly, decay slowly, then reset ----
  property real leftHold: 0
  property real leftHoldDecay: 0.008
  property int holdIdleTicks: 0
  // Latched when the peak reached the red zone: holds until manual reset.
  property bool peakLatched: false

  function resetPeakHold() {
    root.leftHold = 0
    root.holdIdleTicks = 0
    root.peakLatched = false
  }

  Timer {
    interval: 33
    repeat: true
    running: root.visible && !root.leftMuted
    onTriggered: {
      if (root.leftLevel > root.leftHold) {
        root.leftHold = root.leftLevel
        root.holdIdleTicks = 0
        if (root.leftHold >= root.clipThreshold) root.peakLatched = true
      } else if (!root.peakLatched) {
        root.holdIdleTicks++
        // ~1.5s with no new peak -> snap the hold back to the live level.
        if (root.holdIdleTicks > 45) {
          root.leftHold = root.leftLevel
          root.holdIdleTicks = 0
        } else if (root.leftHold > root.leftLevel) {
          root.leftHold = Math.max(root.leftLevel, root.leftHold - root.leftHoldDecay)
        }
      }
      // When latched, the marker freezes until resetPeakHold() is called.
    }
  }

  Rectangle {
    id: track
    anchors.fill: parent
    radius: height / 2
    color: Util.alpha(Commons.Color.foreground, 0.18)

    // Left half: microphone input, grows from the center to the left.
    Rectangle {
      id: leftFill
      anchors.right: parent.horizontalCenter
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: root.leftLevel > 0 ? Math.max(1, parent.width / 2 * root.leftLevel) : 0
      topLeftRadius: 0
      bottomLeftRadius: 0
      topRightRadius: 0
      bottomRightRadius: 0
      color: root.leftMuted ? Util.alpha(Commons.Color.muted, 0.9) : root.inputColor(root.leftLevel)
      visible: root.leftLevel > 0
      Behavior on width {
        NumberAnimation { duration: Style.duration(60); easing.type: Easing.OutCubic }
      }
      Behavior on color {
        ColorAnimation { duration: Style.duration(80) }
      }
    }

    // Peak-hold line: bright white, or pure red once the red zone was hit.
    // Inset from the track's rounded corners so the square end doesn't
    // look like a bright dot.
    Rectangle {
      id: leftPeakLine
      anchors.right: parent.horizontalCenter
      anchors.rightMargin: Math.max(1, root.leftHold * parent.width / 2)
      anchors.verticalCenter: parent.verticalCenter
      height: parent.height - Math.max(2, Style.space(2))
      width: Math.max(1, Style.space(2))
      color: root.peakLatched ? root.peakLatchColor : root.peakLineColor
      visible: root.leftHold > 0.01 && !root.leftMuted
      Behavior on color {
        ColorAnimation { duration: Style.duration(80) }
      }
    }

    // Right half: system output, grows from the center to the right.
    Rectangle {
      id: rightFill
      anchors.left: parent.horizontalCenter
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: root.rightLevel > 0 ? Math.max(1, parent.width / 2 * root.rightLevel) : 0
      topLeftRadius: 0
      bottomLeftRadius: 0
      topRightRadius: 0
      bottomRightRadius: 0
      color: root.rightMuted
        ? Util.alpha(Commons.Color.muted, 0.9)
        : (root.rightClip ? root.clipColor : root.rightFillColor)
      visible: root.rightLevel > 0
      Behavior on width {
        NumberAnimation { duration: Style.duration(60); easing.type: Easing.OutCubic }
      }
      Behavior on color {
        ColorAnimation { duration: Style.duration(80) }
      }
    }

    // Microphone icon inside the left end of the bar.
    Text {
      id: inIcon
      anchors.left: parent.left
      anchors.leftMargin: Style.space(3)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.leftShowPercent
        ? (I18n.formatNumber(root.leftPercent, 0) + "%")
        : (root.leftMuted ? "󰍭" : "󰍬")
      color: root.leftMuted ? Commons.Color.muted : Commons.Color.foreground
      font.family: root.fontFamily
      font.pixelSize: root.leftShowPercent ? Style.font.caption : root.iconSize
    }

    // Speaker icon inside the right end of the bar.
    Text {
      id: outIcon
      anchors.right: parent.right
      anchors.rightMargin: Style.space(3)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: root.rightShowPercent ? (I18n.formatNumber(root.rightPercent, 0) + "%") : "󰕾"
      color: root.rightMuted ? Commons.Color.muted : Commons.Color.foreground
      font.family: root.fontFamily
      font.pixelSize: root.rightShowPercent ? Style.font.caption : root.iconSize
    }
  }
}
