import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "omarchy.active-window"


  readonly property var toplevel: ToplevelManager.activeToplevel
  readonly property string title: toplevel ? (toplevel.title || toplevel.appId || "") : ""
  readonly property string appName: {
    // Read the list so the name re-resolves once desktop entries finish loading.
    var appsRevision = DesktopEntries.applications.values.length
    var appId = toplevel ? (toplevel.appId || "") : ""
    if (!appId) return title
    var entry = DesktopEntries.heuristicLookup(appId)
    return entry && entry.name ? entry.name : appId
  }
  // Terminals all share one name, so they get their window title too.
  readonly property var terminalIds: ["foot", "footclient", "alacritty", "kitty", "com.mitchellh.ghostty"]
  readonly property string label: {
    var appId = toplevel ? String(toplevel.appId || "").toLowerCase() : ""
    if (terminalIds.indexOf(appId) < 0) return appName
    // Drop leading status symbols: agents animate them, which would flicker.
    var detail = title.replace(/^[\u2190-\u2BFF\uFE0F]+\s+/, "").trim()
    return detail && detail.toLowerCase() !== appName.toLowerCase() ? appName + ": " + detail : appName
  }
  readonly property int maxLabelWidth: Number(setting("maxWidth", 280))
  readonly property bool tooltipHovered: visible && opacity > 0 && mouseArea.containsMouse

  visible: label !== "" && !vertical
  implicitWidth: visible ? Math.min(maxLabelWidth, labelText.implicitWidth) + Style.spacing.controlPaddingX * 2 : 0
  implicitHeight: barSize

  Behavior on implicitWidth {
    NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
  }

  Item {
    anchors.fill: parent
    anchors.leftMargin: Style.space(8)
    anchors.rightMargin: Style.space(8)
    clip: true

    Text {
      id: labelText
      textFormat: Text.PlainText
      anchors.verticalCenter: parent.verticalCenter
      anchors.left: parent.left
      width: parent.width
      text: root.label
      color: root.bar ? root.bar.barForeground : Commons.Color.foreground
      font.family: root.bar ? root.bar.fontFamily : Style.font.family
      font.pixelSize: Style.font.body
      elide: Text.ElideRight
      opacity: 0.85
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    cursorShape: Qt.PointingHandCursor

    onClicked: if (root.toplevel) root.toplevel.activate()
    onEntered: if (root.bar) root.bar.showTooltip(root, root.title)
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }
}
