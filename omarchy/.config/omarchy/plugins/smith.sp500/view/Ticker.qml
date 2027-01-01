import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Downloads daily closes once a day: the S&P 500 from FRED (St. Louis Fed), and
// any tickers in `lists` from Yahoo Finance. Settings, kept in shell.json:
//   omarchy bar set smith.sp500 refreshHours 6 --json   (0: only at startup and on click)
//   omarchy bar set smith.sp500 lists '[["AAA","BBB"],["CCC"]]' --json
BarWidget {
  id: root
  moduleName: "smith.sp500"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property var summary: null
  property bool indexFailed: false
  property var funds: ({})
  property bool fundsFailed: false
  readonly property bool failed: indexFailed || fundsFailed
  property int retries: 0
  readonly property var lists: Model.cleanLists(root.setting("lists", []))
  // Each ticker once, as text so that it only changes when the tickers do.
  readonly property string symbols: {
    var all = [].concat.apply([], root.lists)
    return all.filter(function(symbol, i) { return all.indexOf(symbol) === i }).join(" ")
  }
  onSymbolsChanged: root.refreshFunds()
  property real nextRefresh: 0
  property bool popupOpen: false
  readonly property real refreshHours: {
    var hours = Number(root.setting("refreshHours", 24))
    return isFinite(hours) ? Util.clamp(hours, 0, 168) : 24
  }
  onRefreshHoursChanged: root.schedule()

  function close() { popupOpen = false }

  function change(percent) {
    return Model.arrow(percent) + Commons.I18n.formatNumber(Math.abs(percent), 1) + "%"
  }

  function formatTime(time, format) {
    return new Date(time).toLocaleString(Qt.locale(Commons.I18n.formatLocale), format)
  }

  // A close's date is UTC midnight; show that same day locally.
  function formatDay(time) {
    var day = new Date(time)
    return root.formatTime(new Date(day.getUTCFullYear(), day.getUTCMonth(), day.getUTCDate()).getTime(), "d MMM")
  }

  // The oldest close among the funds shown, or 0 before any has loaded.
  readonly property real fundsTime: {
    var times = root.symbols.split(" ").filter(function(s) { return root.funds[s] })
      .map(function(s) { return root.funds[s].time })
    return times.length ? Math.min.apply(null, times) : 0
  }

  // Retries sooner after a failure, such as starting before the network is up,
  // waiting twice as long each time so a mistyped ticker doesn't nag the server.
  function schedule() {
    var minutes = root.failed ? Math.min(1440, 5 * Math.pow(2, root.retries)) : root.refreshHours * 60
    root.nextRefresh = minutes > 0 ? Date.now() + Math.max(5, minutes) * 60000 : 0
  }

  function refresh() {
    root.retries = root.failed ? Math.min(10, root.retries + 1) : 0
    root.refreshIndex()
    root.refreshFunds()
  }

  function refreshFunds() {
    if (fundsFetch.running) return
    if (root.symbols === "") {
      root.fundsFailed = false
      return
    }
    var now = Math.floor(Date.now() / 1000)
    fundsFetch.symbols = root.symbols
    fundsFetch.command = ["curl", "-fsS", "--proto", "=https", "--max-time", "20", "--max-filesize", "200000",
      "-A", "bar-ticker/1.0", "-w", "\\n"].concat(root.symbols.split(" ").map(function(symbol) {
        return "https://query1.finance.yahoo.com/v8/finance/chart/" + symbol
          + "?interval=1d&period1=" + (now - 400 * 86400) + "&period2=" + now
      }))
    fundsFetch.running = true
  }

  function refreshIndex() {
    if (fetch.running) return
    var from = new Date()
    from.setDate(from.getDate() - 400)
    fetch.command = ["curl", "-fsS", "--proto", "=https", "--max-time", "20", "--max-filesize", "200000",
      "https://fred.stlouisfed.org/graph/fredgraph.csv?id=SP500&cosd=" + from.toISOString().slice(0, 10)]
    fetch.running = true
  }

  Component.onCompleted: refresh()

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Process {
    id: fetch
    stdout: StdioCollector {
      onStreamFinished: {
        var next = Model.summarize(text)
        // A failed refresh keeps the last good numbers; the card dates them.
        root.indexFailed = next === null
        if (next) root.summary = next
        root.schedule()
      }
    }
  }

  Process {
    id: fundsFetch
    property string symbols: ""
    stdout: StdioCollector {
      onStreamFinished: {
        var found = Model.summarizeFunds(text)
        var wanted = fundsFetch.symbols.split(" ")
        var next = {}
        var missing = false
        for (var i = 0; i < wanted.length; i++) {
          if (!found[wanted[i]]) missing = true
          next[wanted[i]] = found[wanted[i]] || root.funds[wanted[i]]
        }
        root.funds = next
        root.fundsFailed = missing
        root.schedule()
      }
    }
    // The tickers were edited during the download.
    onExited: if (fundsFetch.symbols !== root.symbols) Qt.callLater(root.refreshFunds)
  }

  // Checked against the clock, so the time shown holds after the computer sleeps.
  Timer {
    interval: 60000
    running: root.nextRefresh > 0
    repeat: true
    onTriggered: if (Date.now() >= root.nextRefresh) root.refresh()
  }

  // The card stays while the pointer is on the widget or the card, with time
  // to cross the gap between them.
  readonly property bool hovered: button.tooltipHovered || popup.containsMouse
  onHoveredChanged: {
    if (root.hovered) {
      closeTimer.stop()
      if (!root.popupOpen) openTimer.restart()
    } else {
      openTimer.stop()
      closeTimer.restart()
    }
  }
  Timer { id: openTimer; interval: 150; onTriggered: root.popupOpen = true }
  Timer { id: closeTimer; interval: 300; onTriggered: root.popupOpen = false }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: strings.t(root.vertical ? "label.vertical" : "label")
      .arg(root.summary ? root.change(root.summary.month) : "…")
    onPressed: root.refresh()
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  component Line: Item {
    property alias name: nameLabel.text
    property alias value: valueLabel.text
    width: parent.width
    implicitHeight: nameLabel.implicitHeight
    Label { id: nameLabel; anchors.left: parent.left }
    Label { id: valueLabel; anchors.right: parent.right; font.bold: true }
  }

  component Columns: Item {
    id: columns
    property alias name: nameText.text
    property alias month: monthText.text
    property alias year: yearText.text
    property bool heading: false
    width: parent.width
    implicitHeight: nameText.implicitHeight
    Label { id: nameText; anchors.left: parent.left; font.bold: columns.heading }
    Label {
      id: monthText
      anchors.right: parent.right
      anchors.rightMargin: Style.space(70)
      opacity: columns.heading ? 0.6 : 1
    }
    Label { id: yearText; anchors.right: parent.right; opacity: columns.heading ? 0.6 : 1 }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    triggerMode: "hover"
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(270))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      Item {
        width: parent.width
        implicitHeight: title.implicitHeight
        Label { id: title; anchors.left: parent.left; text: strings.t("title"); font.bold: true }
        Label {
          anchors.right: parent.right
          opacity: 0.6
          text: {
            if (!root.summary) return strings.t(root.indexFailed ? "failed" : "loading")
            return strings.t("asOf").arg(root.formatDay(root.summary.time))
          }
        }
      }

      Line {
        visible: root.summary !== null
        name: strings.t("month")
        value: root.summary ? root.change(root.summary.month) : ""
      }
      Line {
        visible: root.summary !== null
        name: strings.t("year")
        value: root.summary ? root.change(root.summary.year) : ""
      }
      Label {
        visible: root.summary !== null
        width: parent.width
        wrapMode: Text.WordWrap
        opacity: 0.6
        text: root.summary
          ? strings.t(root.summary.month >= root.summary.pace ? "ahead" : "behind").arg(root.change(root.summary.pace))
          : ""
      }

      Repeater {
        model: root.lists
        delegate: Column {
          id: list
          required property var modelData
          required property int index
          width: column.width
          topPadding: Style.space(8)
          spacing: Style.space(4)

          Columns {
            heading: true
            name: strings.t("list").arg(Commons.I18n.formatNumber(list.index + 1, 0))
            month: strings.t("month.short")
            year: strings.t("year.short")
          }
          Repeater {
            model: list.modelData
            delegate: Columns {
              required property string modelData
              readonly property var fund: root.funds[modelData] || null
              name: modelData
              month: fund ? root.change(fund.month) : "…"
              year: fund ? root.change(fund.year) : "…"
            }
          }
        }
      }
      Label {
        visible: root.fundsTime > 0
        width: parent.width
        wrapMode: Text.WordWrap
        opacity: 0.6
        text: root.fundsTime > 0 ? strings.t("fundsNote").arg(root.formatDay(root.fundsTime)) : ""
      }

      Item {
        width: parent.width
        implicitHeight: refreshButton.implicitHeight
        Label {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          opacity: 0.6
          text: {
            if (fetch.running || fundsFetch.running) return strings.t("refreshing")
            if (root.nextRefresh <= 0) return strings.t("manual")
            var sameDay = new Date(root.nextRefresh).toDateString() === new Date().toDateString()
            return strings.t("next").arg(root.formatTime(root.nextRefresh, sameDay ? "HH:mm" : "ddd HH:mm"))
          }
        }
        Button {
          id: refreshButton
          anchors.right: parent.right
          iconText: "󰑐"
          iconSpinning: fetch.running || fundsFetch.running
          foreground: Commons.Color.popups.text
          onClicked: root.refresh()
        }
      }
    }
  }
}
