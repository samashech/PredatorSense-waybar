import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Study Buddy: minimal local AI study and distraction tracker.
// Runs locally via `studyctl` (Hyprland activewindow + in-memory grim/tesseract + local Ollama).
Panel {
  id: root
  moduleName: "samashech.study"
  ipcTarget: "samashech.study"
  manageIpc: false

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string python: "/usr/bin/python3"
  readonly property string helper: Qt.resolvedUrl("studyctl").toString().replace(/^file:\/\//, "")
  readonly property color fg: root.barForeground
  readonly property color urgentColor: root.bar ? root.bar.urgent : Commons.Color.urgent
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family
  readonly property bool vertical: root.bar ? root.bar.vertical : false

  // ---------------------------------------------------------------- state
  property bool loaded: false
  property bool sessionWanted: false
  property bool paused: false
  property string tab: "subjects"          // subjects | activity | settings
  property string selectedDate: ""
  property string todayDate: ""

  property var totals: ({
    study_sec: 0,
    tech_sec: 0,
    distraction_sec: 0,
    idle_sec: 0,
    productive_sec: 0,
    focus_pct: 100,
    goal_sec: 10800
  })
  property var subjects: []
  property var techItems: []
  property var distractions: []
  property var recent: []
  property var week: []
  property var rules: []
  property var cfg: ({
    daily_goal_min: 180,
    poll_seconds: 10,
    idle_seconds: 180,
    nudge_enabled: true,
    nudge_minutes: 5,
    count_tech_as_productive: true,
    cpu_only: true,
    vision_fallback: true,
    auto_start_ollama: true,
    model: "auto"
  })
  property var live: ({
    active: false,
    paused: false,
    idle: false,
    bucket: "",
    subject: "",
    topic: "",
    source_type: "",
    app_class: "",
    title: "",
    channel: "",
    classifier: "",
    reason: "",
    consecutive_distraction_sec: 0,
    distracted_alert: false,
    active_model: "",
    segment_id: 0
  })
  property var capabilities: ({
    ollama_up: false,
    active_model: "",
    models: []
  })

  property var expandedSubjects: ({})
  property bool techExpanded: false
  property bool distractionsExpanded: false
  property int expandedSegId: -1
  property var editingSegObj: null
  property bool editingNow: false
  property bool editingSeg: false
  property bool editingText: false
  property bool copiedFeedback: false
  property string lastMprisKey: ""
  property int todayProductiveSec: 0

  readonly property int idleSeconds: Math.max(60, Number(cfg.idle_seconds || 180))
  readonly property bool liveActive: daemon.running && !!live.active
  readonly property bool livePaused: liveActive && (!!live.paused || paused)
  readonly property bool liveIdle: liveActive && !!live.idle
  readonly property bool liveDistractedAlert: liveActive && !livePaused && !liveIdle && !!live.distracted_alert

  readonly property int barTimeSec: todayProductiveSec
  readonly property bool showBarTime: liveActive || barTimeSec > 0
  readonly property string barGlyph: livePaused || liveIdle ? "󰏤" : "󰑴"
  readonly property color barAccentColor: liveDistractedAlert ? urgentColor : Commons.Color.accent
  readonly property bool barUseActiveColor: liveActive && !livePaused && !liveIdle
  readonly property color barIconColor: barUseActiveColor ? barAccentColor : fg

  // ---------------------------------------------------------------- helpers
  function safe(s) {
    return String(s || "").replace(/</g, "\u2039").replace(/>/g, "\u203a")
  }

  function fmtDur(sec) {
    var s = Math.max(0, Math.round(Number(sec || 0)))
    if (s === 0) return "0m"
    if (s < 60) return "<1m"
    var m = Math.floor(s / 60)
    var h = Math.floor(m / 60)
    var rem = m % 60
    if (h > 0) return rem > 0 ? (h + "h " + rem + "m") : (h + "h")
    return m + "m"
  }

  function fmtCompact(sec) {
    var s = Math.max(0, Math.round(Number(sec || 0)))
    if (s < 60) return s > 0 ? "<1m" : "0m"
    var m = Math.floor(s / 60)
    var h = Math.floor(m / 60)
    var rem = m % 60
    if (h > 0) return h + "h" + (rem > 0 ? (rem < 10 ? "0" : "") + rem : "")
    return m + "m"
  }

  function bucketColor(bucket) {
    if (bucket === "study") return Commons.Color.accent
    if (bucket === "tech_learning") return Qt.rgba(fg.r, fg.g, fg.b, 0.72)
    if (bucket === "distraction") return urgentColor
    return Qt.rgba(fg.r, fg.g, fg.b, 0.35)
  }

  function sourceLabel(src, channel) {
    var base = strings.t("source." + (src || "other"))
    if (src === "ai_chat" && channel) return safe(channel)
    if (src === "youtube" && channel) return base + " · " + safe(channel)
    return base
  }

  function sourcesSummary(list) {
    if (!list || list.length === 0) return ""
    var out = []
    for (var i = 0; i < list.length; i++) out.push(strings.t("source." + list[i]))
    return out.join(" · ")
  }

  function liveStatusLine() {
    if (!liveActive) return strings.t("ready")
    if (livePaused) return strings.t("paused")
    if (liveIdle) return strings.t("away")
    if (live.bucket === "pending" || live.classifier === "pending") return strings.t("classifying")
    if (live.bucket === "study") return strings.t("status.studying") + (live.subject ? " · " + safe(live.subject) : "")
    if (live.bucket === "tech_learning") return strings.t("status.tech") + (live.channel ? " · " + safe(live.channel) : "")
    if (live.bucket === "distraction") {
      var mins = Math.floor(Number(live.consecutive_distraction_sec || 0) / 60)
      return strings.t("status.distracted") + (mins > 0 ? " · " + mins + "m" : "")
    }
    return strings.t("classifying")
  }

  function barTooltip() {
    var todayTxt = fmtDur(barTimeSec)
    if (!liveActive) return strings.t("tooltip.stopped").arg(todayTxt)
    var what = live.subject || live.topic || liveStatusLine()
    return strings.t("tooltip.active").arg(safe(what)).arg(liveStatusLine()).arg(todayTxt)
  }

  function engineLine() {
    var caps = capabilities || ({})
    var mode = cfg.cpu_only ? "CPU" : "Auto"
    var m = (live.active_model || caps.active_model || "")
    if (m) return "Ollama · " + m + " (" + mode + ")"
    if (caps.ollama_up) return "Ollama online (" + mode + ")"
    return "Local heuristics" + (caps.tesseract ? " + OCR" : "")
  }

  function applySnapshot(raw) {
    try {
      var data = JSON.parse(String(raw || ""))
      if (!data || typeof data !== "object") return
      if (data.today) todayDate = String(data.today)
      if (data.date) {
        if (!selectedDate || data.date === selectedDate || !daemon.running)
          selectedDate = String(data.date)
      }
      // Update day totals/lists when viewing the snapshot's own date, or always for today when not inspecting history.
      if (!selectedDate || String(data.date) === selectedDate || String(data.date) === todayDate && selectedDate === todayDate) {
        if (data.totals) totals = data.totals
        if (Array.isArray(data.subjects)) subjects = data.subjects
        if (Array.isArray(data.tech_items)) techItems = data.tech_items
        if (Array.isArray(data.distractions)) distractions = data.distractions
        if (Array.isArray(data.recent)) recent = data.recent
      }
      if (String(data.date) === String(data.today) && data.totals) {
        todayProductiveSec = Number(data.totals.productive_sec || data.totals.study_sec || 0)
      } else if (Array.isArray(data.week)) {
        for (var wi = 0; wi < data.week.length; wi++) {
          if (String(data.week[wi].date) === todayDate) {
            todayProductiveSec = Number(data.week[wi].productive_sec || data.week[wi].study_sec || 0)
            break
          }
        }
      }
      if (Array.isArray(data.week)) week = data.week
      if (Array.isArray(data.rules)) rules = data.rules
      if (data.config) cfg = data.config
      if (data.live) live = data.live
      if (data.capabilities) capabilities = data.capabilities
      loaded = true
    } catch (e) {}
  }

  function refreshStatus(dateOverride) {
    if (statusProc.running) return
    var d = dateOverride !== undefined ? dateOverride : selectedDate
    statusProc.command = d ? [python, "-I", helper, "status", d] : [python, "-I", helper, "status"]
    statusProc.running = true
  }

  function selectDate(d) {
    if (!d || d === selectedDate) return
    selectedDate = d
    expandedSubjects = ({})
    expandedSegId = -1
    editingSegObj = null
    editingSeg = false
    editingText = false
    refreshStatus(d)
  }

  function toggleSubjectExpand(name) {
    var next = Object.assign({}, expandedSubjects)
    next[name] = !next[name]
    expandedSubjects = next
  }

  // ---------------------------------------------------------------- session & inputs
  function startSession() {
    paused = false
    sessionWanted = true
    if (todayDate) selectedDate = todayDate
    if (!daemon.running) daemon.running = true
  }

  function stopSession() {
    sessionWanted = false
    paused = false
    editingNow = false
    editingText = false
    if (daemon.running) {
      daemon.write("stop\n")
      stopKillTimer.restart()
    } else {
      refreshStatus(todayDate)
    }
  }

  function toggleSession() {
    if (sessionWanted || daemon.running) stopSession()
    else startSession()
  }

  function togglePause() {
    if (!daemon.running) return
    paused = !paused
    daemon.write("pause " + (paused ? "true" : "false") + "\n")
  }

  function sendIdle() {
    if (!daemon.running) return
    daemon.write("idle " + (idleMonitor.isIdle ? "true" : "false") + "\n")
  }

  // Forward only browser MPRIS players (never Spotify/MPD/VLC) so studyctl can verify YouTube channels.
  readonly property var browserMprisPlayer: {
    var list = Mpris.players ? Mpris.players.values : []
    var fallback = null
    for (var i = 0; i < list.length; i++) {
      var p = list[i]
      if (!p) continue
      var id = (String(p.identity || "") + " " + String(p.dbusName || "")).toLowerCase()
      if (id.indexOf("spotify") >= 0 || id.indexOf("mpd") >= 0 || id.indexOf("vlc") >= 0) continue
      var isBrowser = id.indexOf("brave") >= 0 || id.indexOf("chrom") >= 0 || id.indexOf("firefox") >= 0
        || id.indexOf("zen") >= 0 || id.indexOf("vivaldi") >= 0 || id.indexOf("edge") >= 0
        || id.indexOf("opera") >= 0 || id.indexOf("librewolf") >= 0 || id.indexOf("mozilla") >= 0
      if (!isBrowser) continue
      if (p.isPlaying) return p
      if (!fallback && p.trackTitle) fallback = p
    }
    return fallback
  }

  readonly property string browserMprisJson: {
    var p = browserMprisPlayer
    if (!p) return ""
    return JSON.stringify({
      identity: String(p.identity || ""),
      dbusName: String(p.dbusName || ""),
      title: String(p.trackTitle || ""),
      artist: String(p.trackArtist || ""),
      playing: !!p.isPlaying
    })
  }

  onBrowserMprisJsonChanged: sendMpris()
  function sendMpris() {
    if (!daemon.running) return
    if (browserMprisJson === lastMprisKey) return
    lastMprisKey = browserMprisJson
    daemon.write("mpris " + (browserMprisJson || "{}") + "\n")
  }

  // ---------------------------------------------------------------- mutations
  property var setQueue: []
  function setOption(key, value) {
    setQueue = setQueue.concat([[key, String(value)]])
    pumpSet()
  }
  function pumpSet() {
    if (setProc.running || setQueue.length === 0) return
    var item = setQueue[0]
    setQueue = setQueue.slice(1)
    setProc.command = [python, "-I", helper, "set", item[0], item[1]]
    setProc.running = true
  }

  function defaultRuleFor(channel, title) {
    if (channel && String(channel).trim() !== "") return ["channel", String(channel).trim()]
    var t = String(title || "")
      .replace(/ (-|—) (Brave Origin|Brave Nightly|Brave Beta|Brave|Google Chrome|Chromium|Mozilla Firefox|Zen Browser|Vivaldi|Microsoft Edge|Opera|LibreWolf|Floorp|Helium)$/i, "")
      .replace(/ (-|—|\|) YouTube$/i, "")
      .trim()
    if (t !== "") return ["title_contains", t.slice(0, 80)]
    return ["", ""]
  }

  function retagLive(bucket, subject, topic, remember) {
    if (actionProc.running) return
    var rule = remember ? defaultRuleFor(live.channel, live.title) : ["", ""]
    var cmd = [
      python, "-I", helper, "retag-live",
      bucket,
      subject || (bucket === "tech_learning" ? "CS & Tech" : ""),
      topic || live.topic || live.title || "Session",
      live.app_class || "",
      live.title || "",
      live.channel || ""
    ]
    if (rule[0] && rule[1]) {
      cmd.push(rule[0])
      cmd.push(rule[1])
    }
    actionProc.recheckAfter = true
    actionProc.command = cmd
    actionProc.running = true
    editingNow = false
    editingText = false
  }

  function retagSegment(seg, bucket, subject, topic, remember) {
    if (!seg || actionProc.running) return
    var rule = remember ? defaultRuleFor(seg.channel, seg.title) : ["", ""]
    var cmd = [
      python, "-I", helper, "retag",
      String(seg.id),
      bucket,
      subject || (bucket === "tech_learning" ? "CS & Tech" : ""),
      topic || seg.topic || seg.title || "Session"
    ]
    if (rule[0] && rule[1]) {
      cmd.push(rule[0])
      cmd.push(rule[1])
    }
    actionProc.recheckAfter = (selectedDate === todayDate && daemon.running)
    actionProc.command = cmd
    actionProc.running = true
    editingSegObj = null
    editingSeg = false
    editingText = false
  }

  function deleteRule(ruleId) {
    if (actionProc.running) return
    actionProc.recheckAfter = daemon.running
    actionProc.command = [python, "-I", helper, "delete-rule", String(ruleId)]
    actionProc.running = true
  }

  function exportToday() {
    if (exportProc.running) return
    var d = selectedDate || todayDate
    exportProc.command = d ? [python, "-I", helper, "export", d, "--copy"] : [python, "-I", helper, "export", "--copy"]
    exportProc.running = true
  }

  // ---------------------------------------------------------------- processes
  IdleMonitor {
    id: idleMonitor
    timeout: root.idleSeconds
    respectInhibitors: true
    onIsIdleChanged: root.sendIdle()
  }

  Process {
    id: statusProc
    running: true
    command: [root.python, "-I", root.helper, "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applySnapshot(text)
    }
  }

  Process {
    id: daemon
    command: [root.python, "-I", root.helper, "run"]
    running: root.sessionWanted
    stdinEnabled: true
    stdout: SplitParser {
      onRead: function(line) { root.applySnapshot(line) }
    }
    onRunningChanged: {
      if (running) {
        root.lastMprisKey = ""
        Qt.callLater(function() {
          root.sendIdle()
          root.sendMpris()
        })
      } else {
        stopKillTimer.stop()
        root.live = Object.assign({}, root.live, { active: false, paused: false, idle: false, distracted_alert: false })
        if (root.sessionWanted) daemonRetry.restart()
        else root.refreshStatus(root.selectedDate || root.todayDate)
      }
    }
  }

  Timer {
    id: stopKillTimer
    interval: 3500
    onTriggered: {
      if (!root.sessionWanted && daemon.running) daemon.running = false
    }
  }

  Timer {
    id: daemonRetry
    interval: 2500
    onTriggered: if (root.sessionWanted && !daemon.running) daemon.running = true
  }

  Process {
    id: setProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var next = JSON.parse(text)
          if (next && typeof next === "object") root.cfg = next
        } catch (e) {}
      }
    }
    onExited: {
      root.pumpSet()
      if (root.setQueue.length === 0) {
        if (daemon.running) daemon.write("refresh\n")
        else root.refreshStatus()
      }
    }
  }

  Process {
    id: actionProc
    property bool recheckAfter: false
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applySnapshot(text)
    }
    onExited: {
      if (recheckAfter && daemon.running) daemon.write("recheck\n")
      recheckAfter = false
    }
  }

  Process {
    id: exportProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var res = JSON.parse(text)
          if (res && res.ok) {
            root.copiedFeedback = true
            copiedTimer.restart()
          }
        } catch (e) {}
      }
    }
  }

  Timer {
    id: copiedTimer
    interval: 2000
    onTriggered: root.copiedFeedback = false
  }

  onOpenedChanged: {
    if (opened) {
      if (!daemon.running) refreshStatus()
      else daemon.write("refresh\n")
    } else {
      editingNow = false
      editingSegObj = null
      editingSeg = false
      editingText = false
    }
  }

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function start(): void { root.startSession() }
    function stop(): void { root.stopSession() }
    function toggleSession(): void { root.toggleSession() }
    function pause(): void { if (daemon.running && !root.paused) root.togglePause() }
    function resume(): void { if (daemon.running && root.paused) root.togglePause() }
  }

  // ---------------------------------------------------------------- bar pill
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: !root.vertical && !root.showBarTime
    text: (!root.vertical && !root.showBarTime) ? root.barGlyph : ""
    hasVisualContent: true
    fixedWidth: root.vertical ? -1 : (root.showBarTime ? Math.round(hPill.implicitWidth + Style.space(16)) : -1)
    fixedHeight: root.vertical && root.showBarTime ? (Style.bar.iconSlot + Style.space(14)) : -1
    active: root.barUseActiveColor
    activeColor: root.barAccentColor
    foreground: root.fg
    dimmed: root.sessionWanted && (root.liveIdle || root.livePaused)
    tooltipText: root.barTooltip()
    onPressed: function(b) {
      if (b === Qt.RightButton) root.toggleSession()
      else if (b === Qt.MiddleButton) root.togglePause()
      else root.toggle()
    }

    Row {
      id: hPill
      visible: !root.vertical && root.showBarTime
      anchors.centerIn: parent
      spacing: Style.space(5)
      scale: button.pressScale

      OpticalGlyph {
        width: Style.bar.iconCanvas
        height: Style.bar.iconCanvas
        paintedSize: Style.bar.iconSize
        text: root.barGlyph
        fontFamily: button.fontFamily
        fontSize: Style.bar.iconFont
        color: root.barIconColor
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        textFormat: Text.PlainText
        text: root.fmtDur(root.barTimeSec)
        font.family: button.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.bold: root.liveActive
        color: root.barIconColor
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    Column {
      id: vPill
      visible: root.vertical
      anchors.centerIn: parent
      spacing: Style.space(1)
      scale: button.pressScale

      OpticalGlyph {
        width: Style.bar.iconCanvas
        height: Style.bar.iconCanvas
        paintedSize: Style.bar.iconSize
        text: root.barGlyph
        fontFamily: button.fontFamily
        fontSize: Style.bar.iconFont
        color: root.barIconColor
        anchors.horizontalCenter: parent.horizontalCenter
      }

      Text {
        visible: root.showBarTime
        textFormat: Text.PlainText
        text: root.fmtCompact(root.barTimeSec)
        font.family: button.fontFamily
        font.pixelSize: Style.font.caption
        color: root.barIconColor
        anchors.horizontalCenter: parent.horizontalCenter
      }
    }
  }

  // ---------------------------------------------------------------- panel
  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(400))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      implicitHeight: column.implicitHeight
      blocked: root.editingText
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(10)

        // ---- header + manual start/stop/pause
        Item {
          width: parent.width
          implicitHeight: Math.max(headerLeft.implicitHeight, headerControls.implicitHeight)

          Row {
            id: headerLeft
            anchors.left: parent.left
            anchors.right: headerControls.left
            anchors.rightMargin: Style.space(8)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(10)

            PlainText {
              text: root.barGlyph
              font.pixelSize: Style.font.display
              color: root.barUseActiveColor ? root.barAccentColor : root.fg
              anchors.verticalCenter: parent.verticalCenter
            }

            Column {
              width: parent.width - Style.space(36)
              anchors.verticalCenter: parent.verticalCenter
              PlainText {
                width: parent.width
                text: strings.t("title")
                font.pixelSize: Style.font.title
                font.bold: true
                elide: Text.ElideRight
              }
              PlainText {
                width: parent.width
                text: root.liveStatusLine()
                font.pixelSize: Style.font.caption
                opacity: root.liveActive ? 0.85 : 0.55
                color: root.liveDistractedAlert ? root.urgentColor : root.fg
                elide: Text.ElideRight
              }
            }
          }

          Row {
            id: headerControls
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(6)

            Button {
              visible: root.sessionWanted
              iconText: root.paused ? "󰐊" : "󰏤"
              tooltipText: root.paused ? strings.t("resume") : strings.t("pause")
              bordered: true
              foreground: root.fg
              fontFamily: root.fontFamily
              fontSize: Style.font.bodySmall
              horizontalPadding: Style.space(8)
              verticalPadding: Style.space(5)
              onClicked: root.togglePause()
            }

            Button {
              text: root.sessionWanted ? strings.t("stop") : strings.t("start")
              iconText: root.sessionWanted ? "󰓛" : "󰐊"
              bordered: true
              active: root.sessionWanted
              foreground: root.fg
              accent: root.sessionWanted ? root.urgentColor : Commons.Color.accent
              fontFamily: root.fontFamily
              fontSize: Style.font.bodySmall
              horizontalPadding: Style.space(10)
              verticalPadding: Style.space(5)
              onClicked: root.toggleSession()
            }
          }
        }

        // ---- summary card + 3-segment bar + 7-day strip
        Rectangle {
          width: parent.width
          implicitHeight: summaryCol.implicitHeight + Style.space(16)
          radius: Style.cornerRadius > 0 ? Style.cornerRadius : Style.space(6)
          color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.05)

          Column {
            id: summaryCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.space(10)
            spacing: Style.space(7)

            Item {
              width: parent.width
              implicitHeight: totalText.implicitHeight
              PlainText {
                id: totalText
                text: root.fmtDur(root.totals.study_sec)
                font.pixelSize: Style.font.display
                font.bold: true
              }
              PlainText {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: strings.t("focusPct").arg(Commons.I18n.formatNumber(root.totals.focus_pct || 0))
                font.bold: true
                color: Number(root.totals.focus_pct || 0) < 70 && Number(root.totals.distraction_sec || 0) > 0
                  ? root.urgentColor : Commons.Color.accent
              }
            }

            PlainText {
              width: parent.width
              font.pixelSize: Style.font.caption
              opacity: 0.65
              elide: Text.ElideRight
              text: {
                var goalSec = Math.max(60, Number(root.totals.goal_sec || 10800))
                var goalPct = Math.round(100 * Number(root.totals.productive_sec || 0) / goalSec)
                return strings.t("summarySub")
                  .arg(root.fmtDur(root.totals.distraction_sec))
                  .arg(root.fmtDur(root.totals.tech_sec))
                  .arg(Commons.I18n.formatNumber(goalPct))
                  .arg(root.fmtDur(goalSec))
              }
            }

            // 3-segment progress bar: study | tech | distraction
            Rectangle {
              id: progressTrack
              width: parent.width
              height: Style.space(6)
              radius: height / 2
              color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12)
              clip: true

              readonly property real denom: Math.max(
                Number(root.totals.goal_sec || 10800),
                Number(root.totals.study_sec || 0) + Number(root.totals.tech_sec || 0) + Number(root.totals.distraction_sec || 0),
                1
              )
              readonly property real studyW: width * Number(root.totals.study_sec || 0) / denom
              readonly property real techW: width * Number(root.totals.tech_sec || 0) / denom
              readonly property real distW: width * Number(root.totals.distraction_sec || 0) / denom

              Rectangle {
                x: 0; y: 0; height: parent.height
                width: Math.min(parent.width, progressTrack.studyW)
                color: Commons.Color.accent
                Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
              }
              Rectangle {
                x: Math.min(parent.width, progressTrack.studyW)
                y: 0; height: parent.height
                width: Math.min(Math.max(0, parent.width - x), progressTrack.techW)
                color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.55)
                Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
              }
              Rectangle {
                x: Math.min(parent.width, progressTrack.studyW + progressTrack.techW)
                y: 0; height: parent.height
                width: Math.min(Math.max(0, parent.width - x), progressTrack.distW)
                color: root.urgentColor
                Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
              }
            }

            // 7-day minimal bar strip
            Row {
              id: weekStrip
              visible: root.week.length > 0
              width: parent.width
              spacing: Style.space(4)
              readonly property real cellW: root.week.length > 0 ? (width - spacing * (root.week.length - 1)) / root.week.length : 0
              readonly property real maxWeekSec: {
                var m = Number(root.totals.goal_sec || 3600)
                for (var i = 0; i < root.week.length; i++) {
                  var d = root.week[i]
                  m = Math.max(m, Number(d.productive_sec || 0) + Number(d.distraction_sec || 0))
                }
                return Math.max(m, 1)
              }

              Repeater {
                model: root.week
                Item {
                  required property var modelData
                  readonly property bool isSel: modelData.date === root.selectedDate
                  readonly property real totalDay: Number(modelData.productive_sec || 0) + Number(modelData.distraction_sec || 0)
                  readonly property real prodH: Math.round(Style.space(22) * Number(modelData.productive_sec || 0) / weekStrip.maxWeekSec)
                  readonly property real distH: Math.round(Style.space(22) * Number(modelData.distraction_sec || 0) / weekStrip.maxWeekSec)

                  width: weekStrip.cellW
                  height: Style.space(38)

                  Rectangle {
                    anchors.fill: parent
                    radius: Style.space(4)
                    color: isSel ? Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.14)
                         : dayMouse.containsMouse ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.07) : "transparent"
                  }

                  Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: dayLbl.top
                    anchors.bottomMargin: Style.space(2)
                    width: Style.space(12)
                    height: Style.space(22)

                    Rectangle {
                      anchors.bottom: parent.bottom
                      width: parent.width
                      height: totalDay > 0 ? Math.max(Style.space(2), prodH + distH) : Style.space(2)
                      radius: Style.space(2)
                      color: totalDay > 0 ? root.urgentColor : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)
                      clip: true

                      Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: Math.min(parent.height, prodH)
                        color: Commons.Color.accent
                      }
                    }
                  }

                  PlainText {
                    id: dayLbl
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Style.space(1)
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: String(modelData.label || "")
                    font.pixelSize: Style.font.caption
                    font.bold: isSel
                    opacity: isSel ? 1 : 0.6
                    color: isSel ? Commons.Color.accent : root.fg
                  }

                  MouseArea {
                    id: dayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectDate(modelData.date)
                  }
                }
              }
            }
          }
        }

        // ---- live "Now" card (only while active and not away)
        Rectangle {
          visible: root.liveActive && !root.liveIdle && !root.livePaused
          width: parent.width
          implicitHeight: nowCol.implicitHeight + Style.space(14)
          radius: Style.cornerRadius > 0 ? Style.cornerRadius : Style.space(6)
          color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.05)

          Column {
            id: nowCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.space(8)
            spacing: Style.space(6)

            Item {
              width: parent.width
              implicitHeight: Math.max(nowTitleRow.implicitHeight, nowSourceLbl.implicitHeight)

              Row {
                id: nowTitleRow
                anchors.left: parent.left
                anchors.right: nowSourceLbl.left
                anchors.rightMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(7)

                Rectangle {
                  width: Style.space(7); height: Style.space(7); radius: width / 2
                  color: root.bucketColor(root.live.bucket)
                  anchors.verticalCenter: parent.verticalCenter
                }

                PlainText {
                  width: parent.width - Style.space(14)
                  elide: Text.ElideRight
                  font.bold: true
                  text: {
                    var s = root.live.subject || ""
                    var t = root.live.topic || root.live.title || strings.t("classifying")
                    return s ? (root.safe(s) + " — " + root.safe(t)) : root.safe(t)
                  }
                }
              }

              PlainText {
                id: nowSourceLbl
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: Style.font.caption
                opacity: 0.6
                text: root.sourceLabel(root.live.source_type, root.live.channel)
              }
            }

            // 1-click retag strip
            Row {
              width: parent.width
              spacing: Style.space(6)

              Repeater {
                model: [
                  { bucket: "study", label: strings.t("bucket.study") },
                  { bucket: "tech_learning", label: strings.t("bucket.tech_learning") },
                  { bucket: "distraction", label: strings.t("bucket.distraction") }
                ]
                Button {
                  required property var modelData
                  text: modelData.label
                  bordered: true
                  selected: root.live.bucket === modelData.bucket
                  foreground: root.fg
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  horizontalPadding: Style.space(8)
                  verticalPadding: Style.space(3)
                  onClicked: root.retagLive(modelData.bucket, root.live.subject, root.live.topic, true)
                }
              }

              Button {
                text: strings.t("edit")
                bordered: true
                active: root.editingNow
                foreground: root.fg
                fontFamily: root.fontFamily
                fontSize: Style.font.caption
                horizontalPadding: Style.space(8)
                verticalPadding: Style.space(3)
                onClicked: {
                  root.editingNow = !root.editingNow
                  if (root.editingNow) {
                    nowSubjectField.text = root.live.subject || ""
                    nowTopicField.text = root.live.topic || root.live.title || ""
                    nowRemember.remember = true
                  } else {
                    root.editingText = false
                  }
                }
              }
            }

            // Inline editor for live item
            Column {
              visible: root.editingNow
              width: parent.width
              spacing: Style.space(6)

              TextField {
                id: nowSubjectField
                width: parent.width
                placeholderText: strings.t("subjectPlaceholder")
                foreground: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                verticalPadding: Style.space(4)
                onActiveFocusChanged: root.editingText = nowSubjectField.activeFocus || nowTopicField.activeFocus || segSubjectField.activeFocus || segTopicField.activeFocus
              }
              TextField {
                id: nowTopicField
                width: parent.width
                placeholderText: strings.t("topicPlaceholder")
                foreground: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                verticalPadding: Style.space(4)
                onActiveFocusChanged: root.editingText = nowSubjectField.activeFocus || nowTopicField.activeFocus || segSubjectField.activeFocus || segTopicField.activeFocus
              }
              Item {
                width: parent.width
                implicitHeight: Math.max(nowRemember.implicitHeight, nowSaveBtn.implicitHeight)

                Button {
                  id: nowRemember
                  property bool remember: true
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  iconText: remember ? "󰄲" : "󰄱"
                  text: strings.t("remember")
                  foreground: root.fg
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  horizontalPadding: Style.space(4)
                  verticalPadding: Style.space(3)
                  onClicked: remember = !remember
                }
                Button {
                  id: nowSaveBtn
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  text: strings.t("save")
                  bordered: true
                  selected: true
                  foreground: root.fg
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  horizontalPadding: Style.space(10)
                  verticalPadding: Style.space(3)
                  onClicked: {
                    var b = root.live.bucket === "distraction" ? "study" : (root.live.bucket || "study")
                    root.retagLive(b, nowSubjectField.text.trim(), nowTopicField.text.trim(), nowRemember.remember)
                  }
                }
              }
            }
          }
        }

        // ---- 3-tab selector
        ButtonGroup {
          width: parent.width
          focusable: false
          options: [
            { value: "subjects", label: strings.t("tab.subjects"), icon: "󰂺" },
            { value: "activity", label: strings.t("tab.activity"), icon: "󰄉" },
            { value: "settings", label: strings.t("tab.settings"), icon: "󰒓" }
          ]
          value: root.tab
          foreground: root.fg
          fontFamily: root.fontFamily
          fontSize: Style.font.bodySmall
          onChanged: function(v) {
            root.tab = v
            root.editingSeg = false
            root.editingSegObj = null
            root.editingText = false
          }
        }

        // ---- Tab 1: Subjects & merged topics
        Flickable {
          id: subjectsFlick
          visible: root.tab === "subjects"
          width: parent.width
          height: Math.min(subjectsCol.implicitHeight, Style.space(250))
          contentHeight: subjectsCol.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height

          Column {
            id: subjectsCol
            width: subjectsFlick.width
            spacing: Style.space(4)

            readonly property real maxSubjectSec: {
              var m = 0
              for (var i = 0; i < root.subjects.length; i++) m = Math.max(m, Number(root.subjects[i].duration_sec || 0))
              return Math.max(m, 1)
            }

            PlainText {
              visible: root.subjects.length === 0 && root.techItems.length === 0
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.WordWrap
              opacity: 0.6
              topPadding: Style.space(12)
              bottomPadding: Style.space(12)
              text: strings.t("emptySubjects")
            }

            Repeater {
              model: root.subjects
              Column {
                id: subjRow
                required property var modelData
                readonly property var subjTopics: modelData.topics || []
                readonly property bool isExp: !!root.expandedSubjects[modelData.name]
                width: subjectsCol.width
                spacing: Style.space(2)

                Item {
                  width: parent.width
                  height: Style.space(32)

                  Rectangle {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height
                    radius: Style.space(6)
                    width: Math.max(Style.space(4), parent.width * Number(modelData.duration_sec || 0) / subjectsCol.maxSubjectSec)
                    color: Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, subjMouse.containsMouse ? 0.18 : 0.10)
                  }

                  Row {
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(8)
                    anchors.right: subjDurLbl.left
                    anchors.rightMargin: Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.space(6)

                    PlainText {
                      text: isExp ? "󰅀" : "󰅂"
                      opacity: 0.6
                      font.pixelSize: Style.font.caption
                      anchors.verticalCenter: parent.verticalCenter
                    }
                    PlainText {
                      width: parent.width - Style.space(18)
                      text: root.safe(modelData.name)
                      elide: Text.ElideRight
                      font.bold: true
                      anchors.verticalCenter: parent.verticalCenter
                    }
                  }

                  PlainText {
                    id: subjDurLbl
                    anchors.right: parent.right
                    anchors.rightMargin: Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    font.bold: true
                    text: root.fmtDur(modelData.duration_sec)
                  }

                  MouseArea {
                    id: subjMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleSubjectExpand(modelData.name)
                  }
                }

                // Expanded topics merged across YouTube, PDFs, notes, AI chats
                Column {
                  visible: isExp
                  width: parent.width
                  leftPadding: Style.space(16)
                  spacing: Style.space(3)

                  Repeater {
                    model: subjRow.subjTopics
                    Item {
                      required property var modelData
                      width: parent.width - Style.space(16)
                      implicitHeight: topicCol.implicitHeight + Style.space(4)

                      Column {
                        id: topicCol
                        anchors.left: parent.left
                        anchors.right: topicDurLbl.left
                        anchors.rightMargin: Style.space(8)
                        anchors.verticalCenter: parent.verticalCenter
                        PlainText {
                          width: parent.width
                          text: root.safe(modelData.name)
                          elide: Text.ElideRight
                          opacity: 0.9
                        }
                        PlainText {
                          visible: modelData.sources && modelData.sources.length > 0
                          width: parent.width
                          text: root.sourcesSummary(modelData.sources)
                          font.pixelSize: Style.font.caption
                          opacity: 0.5
                          elide: Text.ElideRight
                        }
                      }

                      PlainText {
                        id: topicDurLbl
                        anchors.right: parent.right
                        anchors.rightMargin: Style.space(8)
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: 0.75
                        text: root.fmtDur(modelData.duration_sec)
                      }
                    }
                  }
                }
              }
            }

            // Tech & CS learning collapsible bucket
            Column {
              visible: Number(root.totals.tech_sec || 0) > 0
              width: subjectsCol.width
              spacing: Style.space(3)

              Item {
                width: parent.width
                height: Style.space(30)
                Rectangle {
                  anchors.fill: parent
                  radius: Style.space(6)
                  color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, techMouse.containsMouse ? 0.08 : 0.04)
                }
                Row {
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(8)
                  anchors.right: techDurLbl.left
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(6)
                  PlainText { text: root.techExpanded ? "󰅀" : "󰅂"; opacity: 0.6; font.pixelSize: Style.font.caption; anchors.verticalCenter: parent.verticalCenter }
                  PlainText { text: strings.t("techSection"); opacity: 0.85; elide: Text.ElideRight }
                }
                PlainText {
                  id: techDurLbl
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  opacity: 0.8
                  font.bold: true
                  text: root.fmtDur(root.totals.tech_sec)
                }
                MouseArea {
                  id: techMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.techExpanded = !root.techExpanded
                }
              }

              Column {
                visible: root.techExpanded
                width: parent.width
                leftPadding: Style.space(16)
                spacing: Style.space(3)
                Repeater {
                  model: root.techItems
                  Item {
                    required property var modelData
                    width: parent.width - Style.space(16)
                    implicitHeight: techRowCol.implicitHeight + Style.space(3)
                    Column {
                      id: techRowCol
                      anchors.left: parent.left
                      anchors.right: techItemDur.left
                      anchors.rightMargin: Style.space(8)
                      PlainText { width: parent.width; text: root.safe(modelData.label); elide: Text.ElideRight; opacity: 0.88 }
                      PlainText {
                        visible: !!modelData.channel
                        width: parent.width
                        text: root.safe(modelData.channel)
                        font.pixelSize: Style.font.caption
                        opacity: 0.5
                        elide: Text.ElideRight
                      }
                    }
                    PlainText {
                      id: techItemDur
                      anchors.right: parent.right
                      anchors.rightMargin: Style.space(8)
                      anchors.verticalCenter: parent.verticalCenter
                      opacity: 0.75
                      text: root.fmtDur(modelData.duration_sec)
                    }
                  }
                }
              }
            }

            // Distractions collapsible bucket
            Column {
              visible: Number(root.totals.distraction_sec || 0) > 0
              width: subjectsCol.width
              spacing: Style.space(3)

              Item {
                width: parent.width
                height: Style.space(30)
                Rectangle {
                  anchors.fill: parent
                  radius: Style.space(6)
                  color: Qt.rgba(root.urgentColor.r, root.urgentColor.g, root.urgentColor.b, distMouse.containsMouse ? 0.14 : 0.08)
                }
                Row {
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(8)
                  anchors.right: distDurLbl.left
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(6)
                  PlainText { text: root.distractionsExpanded ? "󰅀" : "󰅂"; opacity: 0.7; color: root.urgentColor; font.pixelSize: Style.font.caption; anchors.verticalCenter: parent.verticalCenter }
                  PlainText { text: strings.t("distractionsSection"); color: root.urgentColor; opacity: 0.92; elide: Text.ElideRight }
                }
                PlainText {
                  id: distDurLbl
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  color: root.urgentColor
                  font.bold: true
                  text: root.fmtDur(root.totals.distraction_sec)
                }
                MouseArea {
                  id: distMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.distractionsExpanded = !root.distractionsExpanded
                }
              }

              Column {
                visible: root.distractionsExpanded
                width: parent.width
                leftPadding: Style.space(16)
                spacing: Style.space(3)
                Repeater {
                  model: root.distractions
                  Item {
                    required property var modelData
                    width: parent.width - Style.space(16)
                    implicitHeight: distRowCol.implicitHeight + Style.space(3)
                    Column {
                      id: distRowCol
                      anchors.left: parent.left
                      anchors.right: distItemDur.left
                      anchors.rightMargin: Style.space(8)
                      PlainText { width: parent.width; text: root.safe(modelData.label); elide: Text.ElideRight; opacity: 0.88 }
                      PlainText {
                        visible: !!modelData.channel
                        width: parent.width
                        text: root.safe(modelData.channel)
                        font.pixelSize: Style.font.caption
                        opacity: 0.5
                        elide: Text.ElideRight
                      }
                    }
                    PlainText {
                      id: distItemDur
                      anchors.right: parent.right
                      anchors.rightMargin: Style.space(8)
                      anchors.verticalCenter: parent.verticalCenter
                      opacity: 0.75
                      text: root.fmtDur(modelData.duration_sec)
                    }
                  }
                }
              }
            }
          }
        }

        // ---- Tab 2: Activity log with 1-click retag + inline edit
        Flickable {
          id: activityFlick
          visible: root.tab === "activity"
          width: parent.width
          height: Math.min(activityCol.implicitHeight, Style.space(250))
          contentHeight: activityCol.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height

          Column {
            id: activityCol
            width: activityFlick.width
            spacing: Style.space(4)

            PlainText {
              visible: root.recent.length === 0
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              opacity: 0.6
              topPadding: Style.space(12)
              bottomPadding: Style.space(12)
              text: strings.t("emptyActivity")
            }

            Repeater {
              model: root.recent
              Column {
                id: segRow
                required property var modelData
                readonly property var seg: modelData
                readonly property bool isSel: root.expandedSegId === Number(seg.id)
                width: activityCol.width
                spacing: Style.space(4)

                Item {
                  width: parent.width
                  height: Math.max(Style.space(34), segTextCol.implicitHeight + Style.space(8))

                  Rectangle {
                    anchors.fill: parent
                    radius: Style.space(6)
                    color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, segRow.isSel ? 0.10 : (segMouse.containsMouse ? 0.07 : 0))
                  }

                  Rectangle {
                    id: dot
                    width: Style.space(7); height: Style.space(7); radius: width / 2
                    anchors.left: parent.left
                    anchors.leftMargin: Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.bucketColor(segRow.seg.bucket)
                  }

                  Column {
                    id: segTextCol
                    anchors.left: dot.right
                    anchors.leftMargin: Style.space(8)
                    anchors.right: segDurLbl.left
                    anchors.rightMargin: Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    PlainText {
                      width: parent.width
                      elide: Text.ElideRight
                      text: root.safe(segRow.seg.topic || segRow.seg.title || "Session")
                    }
                    PlainText {
                      width: parent.width
                      elide: Text.ElideRight
                      opacity: 0.55
                      font.pixelSize: Style.font.caption
                      text: (segRow.seg.subject ? root.safe(segRow.seg.subject) + " · " : "") + root.sourceLabel(segRow.seg.source_type, segRow.seg.channel)
                    }
                  }

                  PlainText {
                    id: segDurLbl
                    anchors.right: parent.right
                    anchors.rightMargin: Style.space(8)
                    anchors.verticalCenter: parent.verticalCenter
                    font.bold: true
                    text: root.fmtDur(segRow.seg.duration_sec)
                  }

                  MouseArea {
                    id: segMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                      var sid = Number(segRow.seg.id)
                      if (root.expandedSegId === sid) {
                        root.expandedSegId = -1
                        root.editingSeg = false
                        root.editingSegObj = null
                        root.editingText = false
                      } else {
                        root.expandedSegId = sid
                        root.editingSeg = false
                        root.editingSegObj = null
                        root.editingText = false
                      }
                    }
                  }
                }

                // Expanded quick-retag controls for this segment
                Row {
                  visible: segRow.isSel
                  width: parent.width - Style.space(18)
                  x: Style.space(12)
                  spacing: Style.space(6)

                  Repeater {
                    model: [
                      { bucket: "study", label: strings.t("bucket.study") },
                      { bucket: "tech_learning", label: strings.t("bucket.tech_learning") },
                      { bucket: "distraction", label: strings.t("bucket.distraction") }
                    ]
                    Button {
                      required property var modelData
                      text: modelData.label
                      bordered: true
                      selected: segRow.seg.bucket === modelData.bucket
                      foreground: root.fg
                      fontFamily: root.fontFamily
                      fontSize: Style.font.caption
                      horizontalPadding: Style.space(8)
                      verticalPadding: Style.space(3)
                      onClicked: root.retagSegment(segRow.seg, modelData.bucket, segRow.seg.subject, segRow.seg.topic, true)
                    }
                  }

                  Button {
                    text: strings.t("edit")
                    bordered: true
                    active: root.editingSeg && root.editingSegObj && Number(root.editingSegObj.id) === Number(segRow.seg.id)
                    foreground: root.fg
                    fontFamily: root.fontFamily
                    fontSize: Style.font.caption
                    horizontalPadding: Style.space(8)
                    verticalPadding: Style.space(3)
                    onClicked: {
                      var same = root.editingSeg && root.editingSegObj && Number(root.editingSegObj.id) === Number(segRow.seg.id)
                      if (same) {
                        root.editingSeg = false
                        root.editingSegObj = null
                        root.editingText = false
                      } else {
                        root.editingSegObj = segRow.seg
                        segSubjectField.text = segRow.seg.subject || ""
                        segTopicField.text = segRow.seg.topic || segRow.seg.title || ""
                        segRemember.remember = true
                        root.editingSeg = true
                      }
                    }
                  }
                }
              }
            }
          }
        }

        // Inline segment editor outside Repeater so live ticks never interrupt typing
        Rectangle {
          visible: root.tab === "activity" && root.editingSeg && root.editingSegObj !== null
          width: parent.width
          implicitHeight: segEditCol.implicitHeight + Style.space(12)
          radius: Style.cornerRadius > 0 ? Style.cornerRadius : Style.space(6)
          color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.05)

          Column {
            id: segEditCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Style.space(6)
            spacing: Style.space(5)

            TextField {
              id: segSubjectField
              width: parent.width
              placeholderText: strings.t("subjectPlaceholder")
              foreground: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              verticalPadding: Style.space(4)
              onActiveFocusChanged: root.editingText = nowSubjectField.activeFocus || nowTopicField.activeFocus || segSubjectField.activeFocus || segTopicField.activeFocus
            }
            TextField {
              id: segTopicField
              width: parent.width
              placeholderText: strings.t("topicPlaceholder")
              foreground: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              verticalPadding: Style.space(4)
              onActiveFocusChanged: root.editingText = nowSubjectField.activeFocus || nowTopicField.activeFocus || segSubjectField.activeFocus || segTopicField.activeFocus
            }
            Item {
              width: parent.width
              implicitHeight: Math.max(segRemember.implicitHeight, segSaveBtn.implicitHeight)
              Button {
                id: segRemember
                property bool remember: true
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                iconText: remember ? "󰄲" : "󰄱"
                text: strings.t("remember")
                foreground: root.fg
                fontFamily: root.fontFamily
                fontSize: Style.font.caption
                horizontalPadding: Style.space(4)
                verticalPadding: Style.space(3)
                onClicked: remember = !remember
              }
              Button {
                id: segSaveBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: strings.t("save")
                bordered: true
                selected: true
                foreground: root.fg
                fontFamily: root.fontFamily
                fontSize: Style.font.caption
                horizontalPadding: Style.space(10)
                verticalPadding: Style.space(3)
                onClicked: {
                  var seg = root.editingSegObj
                  if (!seg) return
                  var b = seg.bucket === "distraction" ? "study" : (seg.bucket || "study")
                  root.retagSegment(seg, b, segSubjectField.text.trim(), segTopicField.text.trim(), segRemember.remember)
                }
              }
            }
          }
        }

        // ---- Tab 3: Settings & learned rules
        Flickable {
          id: settingsFlick
          visible: root.tab === "settings"
          width: parent.width
          height: Math.min(settingsCol.implicitHeight, Style.space(250))
          contentHeight: settingsCol.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentHeight > height

          Column {
            id: settingsCol
            width: settingsFlick.width
            spacing: Style.space(8)

            // Daily goal stepper
            Item {
              width: parent.width
              implicitHeight: Math.max(goalLabel.implicitHeight, goalRow.implicitHeight)
              PlainText {
                id: goalLabel
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: strings.t("goal")
                font.bold: true
              }
              Row {
                id: goalRow
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(6)
                Button {
                  text: "-30m"
                  bordered: true
                  foreground: root.fg
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  horizontalPadding: Style.space(8)
                  verticalPadding: Style.space(3)
                  onClicked: root.setOption("daily_goal_min", Math.max(15, Number(root.cfg.daily_goal_min || 180) - 30))
                }
                PlainText {
                  anchors.verticalCenter: parent.verticalCenter
                  font.bold: true
                  text: root.fmtDur(Number(root.cfg.daily_goal_min || 180) * 60)
                }
                Button {
                  text: "+30m"
                  bordered: true
                  foreground: root.fg
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  horizontalPadding: Style.space(8)
                  verticalPadding: Style.space(3)
                  onClicked: root.setOption("daily_goal_min", Math.min(720, Number(root.cfg.daily_goal_min || 180) + 30))
                }
              }
            }

            Toggle {
              width: parent.width
              label: strings.t("techAsProductive")
              description: strings.t("techAsProductiveDesc")
              checked: !!root.cfg.count_tech_as_productive
              foreground: root.fg
              fontFamily: root.fontFamily
              onClicked: root.setOption("count_tech_as_productive", !root.cfg.count_tech_as_productive)
            }

            Toggle {
              width: parent.width
              label: strings.t("nudge")
              description: strings.t("nudgeDesc")
              checked: !!root.cfg.nudge_enabled
              foreground: root.fg
              fontFamily: root.fontFamily
              onClicked: root.setOption("nudge_enabled", !root.cfg.nudge_enabled)
            }

            Row {
              visible: !!root.cfg.nudge_enabled
              width: parent.width
              spacing: Style.space(6)
              Repeater {
                model: [3, 5, 10, 15]
                Button {
                  required property int modelData
                  text: modelData + "m"
                  bordered: true
                  selected: Number(root.cfg.nudge_minutes || 5) === modelData
                  foreground: root.fg
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  horizontalPadding: Style.space(10)
                  verticalPadding: Style.space(3)
                  onClicked: root.setOption("nudge_minutes", modelData)
                }
              }
            }

            Toggle {
              width: parent.width
              label: strings.t("cpuOnly")
              description: strings.t("cpuOnlyDesc")
              checked: !!root.cfg.cpu_only
              foreground: root.fg
              fontFamily: root.fontFamily
              onClicked: root.setOption("cpu_only", !root.cfg.cpu_only)
            }

            Toggle {
              width: parent.width
              label: strings.t("visionFallback")
              description: strings.t("visionFallbackDesc")
              checked: !!root.cfg.vision_fallback
              foreground: root.fg
              fontFamily: root.fontFamily
              onClicked: root.setOption("vision_fallback", !root.cfg.vision_fallback)
            }

            Toggle {
              width: parent.width
              label: strings.t("autoStartOllama")
              description: strings.t("autoStartOllamaDesc")
              checked: !!root.cfg.auto_start_ollama
              foreground: root.fg
              fontFamily: root.fontFamily
              onClicked: root.setOption("auto_start_ollama", !root.cfg.auto_start_ollama)
            }

            PlainText {
              width: parent.width
              font.pixelSize: Style.font.caption
              opacity: 0.6
              elide: Text.ElideRight
              text: strings.t("engineStatus").arg(root.engineLine())
            }

            PanelSeparator { foreground: root.fg }
            PanelSectionHeader {
              text: strings.t("rulesHeader")
              foreground: root.fg
              fontFamily: root.fontFamily
            }

            PlainText {
              visible: root.rules.length === 0
              width: parent.width
              font.pixelSize: Style.font.caption
              opacity: 0.55
              wrapMode: Text.WordWrap
              text: strings.t("noRules")
            }

            Repeater {
              model: root.rules
              Item {
                required property var modelData
                width: settingsCol.width
                height: Style.space(26)
                PlainText {
                  anchors.left: parent.left
                  anchors.right: delRuleBtn.left
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  elide: Text.ElideRight
                  font.pixelSize: Style.font.caption
                  text: "[" + strings.t("rule." + modelData.match_type) + "] " + root.safe(modelData.pattern) + " → " + strings.t("bucket." + modelData.bucket)
                }
                Button {
                  id: delRuleBtn
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  iconText: "󰅖"
                  foreground: root.fg
                  fontFamily: root.fontFamily
                  fontSize: Style.font.caption
                  horizontalPadding: Style.space(5)
                  verticalPadding: Style.space(2)
                  onClicked: root.deleteRule(modelData.id)
                }
              }
            }
          }
        }

        PanelSeparator { foreground: root.fg }

        // ---- footer
        Item {
          width: parent.width
          implicitHeight: copyBtn.implicitHeight

          Button {
            id: copyBtn
            anchors.left: parent.left
            text: root.copiedFeedback ? strings.t("copied") : strings.t("copySummary")
            iconText: root.copiedFeedback ? "󰄬" : "󰆏"
            bordered: true
            foreground: root.fg
            fontFamily: root.fontFamily
            fontSize: Style.font.bodySmall
            horizontalPadding: Style.space(10)
            verticalPadding: Style.space(5)
            onClicked: root.exportToday()
          }

          Button {
            visible: !!root.todayDate && root.selectedDate !== root.todayDate
            anchors.right: parent.right
            text: strings.t("today")
            iconText: "󰃭"
            bordered: true
            foreground: root.fg
            fontFamily: root.fontFamily
            fontSize: Style.font.bodySmall
            horizontalPadding: Style.space(10)
            verticalPadding: Style.space(5)
            onClicked: root.selectDate(root.todayDate)
          }
        }
      }
    }
  }

  component PlainText: Text {
    textFormat: Text.PlainText
    color: root.fg
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
  }
}
