import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Apple-style Liquid Glass toggle switch when Liquid Glass Windows is enabled,
// falling back to Omarchy's stock ToggleSwitch styling/motion when disabled.
Item {
  id: root

  property bool checked: false
  property bool busy: false
  readonly property bool mirrored: LayoutMirroring.enabled

  property bool interactive: true
  property bool hasCursor: false
  property bool cursorRing: interactive
  property int cursorPad: Style.space(6)
  property bool rounded: Style.cornerRadius > 0
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent

  signal toggled()
  signal hovered(bool isHovered)

  readonly property alias containsMouse: mouse.containsMouse
  readonly property bool hot: hasCursor || mouse.containsMouse

  property int trackHeight: Math.max(22, Math.round(Style.spacing.controlHeight * 0.55))
  property int trackWidth: Math.round(trackHeight * 1.9)
  property int knobSize: Math.max(6, Math.round(trackHeight * 0.72))
  property int knobInset: Math.max(1, Math.round((trackHeight - knobSize) / 2))

  property bool liquidGlassEnabled: false

  FileView {
    path: Quickshell.env("HOME") + "/.config/omarchy/liquid-glass-windows.enabled"
    watchChanges: true
    printErrors: false
    onLoaded: root.liquidGlassEnabled = true
    onFileChanged: reload()
    onLoadFailed: root.liquidGlassEnabled = false
  }

  readonly property bool isLightTheme: (0.2126 * Commons.Color.background.r + 0.7152 * Commons.Color.background.g + 0.0722 * Commons.Color.background.b) > 0.45
  readonly property bool onSide: root.checked !== root.mirrored
  readonly property int effectiveInset: root.liquidGlassEnabled ? Math.max(2, Math.round(root.trackHeight * 0.10)) : root.knobInset
  readonly property int baseKnobSize: root.liquidGlassEnabled ? Math.max(8, root.trackHeight - effectiveInset * 2) : root.knobSize
  readonly property bool morphActive: root.liquidGlassEnabled && (mouse.pressed || travelAnim.running)
  readonly property int knobWidth: root.morphActive
    ? Math.min(root.trackWidth - effectiveInset * 2, Math.round(baseKnobSize * 1.38))
    : baseKnobSize
  readonly property int knobHeight: root.morphActive
    ? Math.min(root.trackHeight, Math.round(baseKnobSize * 1.06))
    : baseKnobSize

  readonly property int _pad: cursorRing ? cursorPad : 0

  implicitWidth: trackWidth + _pad * 2
  implicitHeight: trackHeight + _pad * 2

  BorderSurface {
    anchors.fill: parent
    visible: root.cursorRing && root.hot
    color: "transparent"
    radius: root.liquidGlassEnabled ? height / 2 : Style.cornerRadius
    borderSpec: Border.controlSpec("hover-cursor", root.foreground, root.accent)
  }

  // Stock BorderSurface track (used when Liquid Glass is disabled)
  BorderSurface {
    id: stockTrack
    visible: !root.liquidGlassEnabled
    width: root.trackWidth
    height: root.trackHeight
    anchors.centerIn: parent
    radius: root.rounded ? height / 2 : 0
    color: root.checked
      ? Style.selectedFillFor(root.foreground, root.accent)
      : Style.normalFillFor(root.foreground, root.accent)
    borderSpec: Border.controlSpec(root.checked ? "selected" : "normal", root.foreground, root.accent)

    Behavior on color { ColorAnimation { duration: Style.duration(120) } }

    Rectangle {
      width: root.knobSize
      height: root.knobSize
      radius: root.rounded ? height / 2 : 0
      x: root.onSide ? stockTrack.width - width - root.knobInset : root.knobInset
      anchors.verticalCenter: parent.verticalCenter
      color: root.checked ? Style.selectedStateColor(root.foreground, root.accent) : Qt.darker(root.foreground, 1.25)

      Behavior on x { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      Behavior on color { ColorAnimation { duration: Style.duration(120) } }
    }
  }

  // Apple Liquid Glass pill track (used when Liquid Glass Windows is enabled)
  Rectangle {
    id: glassTrack
    visible: root.liquidGlassEnabled
    width: root.trackWidth
    height: root.trackHeight
    anchors.centerIn: parent
    radius: height / 2
    color: root.checked
      ? (root.hot ? Qt.lighter(root.accent, 1.12) : root.accent)
      : (root.isLightTheme
        ? (root.hot ? Qt.rgba(0, 0, 0, 0.22) : Qt.rgba(0, 0, 0, 0.16))
        : (root.hot ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.15)))
    border.width: 1
    border.color: root.checked
      ? Qt.rgba(1, 1, 1, 0.34)
      : (root.isLightTheme ? Qt.rgba(0, 0, 0, 0.16) : Qt.rgba(1, 1, 1, 0.26))

    Behavior on color { ColorAnimation { duration: Style.duration(260); easing.type: Easing.OutCubic } }
    Behavior on border.color { ColorAnimation { duration: Style.duration(260) } }

    // Top inner glass sheen along the pill track
    Rectangle {
      anchors.fill: parent
      anchors.margins: 1
      radius: height / 2
      gradient: Gradient {
        GradientStop { position: 0.0; color: root.checked ? Qt.rgba(1, 1, 1, 0.24) : Qt.rgba(1, 1, 1, 0.16) }
        GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.0) }
        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, root.checked ? 0.10 : 0.08) }
      }
    }

    // Soft ambient shadow beneath the droplet thumb
    Rectangle {
      x: glassKnob.x
      y: glassKnob.y + 1
      width: glassKnob.width
      height: glassKnob.height
      radius: height / 2
      color: Qt.rgba(0, 0, 0, root.morphActive ? 0.18 : 0.26)
    }

    // Liquid Glass thumb: crisp white at rest, stretches into a translucent
    // specular glass lens while pressed or gliding across the track.
    Rectangle {
      id: glassKnob
      width: root.knobWidth
      height: root.knobHeight
      radius: height / 2
      x: root.onSide ? glassTrack.width - width - root.effectiveInset : root.effectiveInset
      anchors.verticalCenter: parent.verticalCenter
      color: root.morphActive ? Qt.rgba(1, 1, 1, 0.56) : "#FFFFFF"
      border.width: 1
      border.color: root.morphActive ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(1, 1, 1, 0.85)

      Behavior on x {
        NumberAnimation {
          id: travelAnim
          duration: Style.duration(340)
          easing.type: Easing.OutBack
          easing.overshoot: 1.35
        }
      }
      Behavior on width {
        NumberAnimation {
          duration: Style.duration(210)
          easing.type: Easing.OutCubic
        }
      }
      Behavior on height {
        NumberAnimation {
          duration: Style.duration(210)
          easing.type: Easing.OutCubic
        }
      }
      Behavior on color {
        ColorAnimation { duration: Style.duration(180) }
      }

      // Specular glass highlight arc inside the thumb
      Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: height / 2
        gradient: Gradient {
          GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, root.morphActive ? 0.55 : 0.35) }
          GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.0) }
          GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, root.morphActive ? 0.06 : 0.08) }
        }
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.interactive
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onContainsMouseChanged: root.hovered(containsMouse)
    onClicked: if (!root.busy) root.toggled()
  }
}
