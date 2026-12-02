import QtQuick
import QtQml
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Desktop & bar companions: Nyx, Casse, Vesper, Momo, Sera, Roxy, Lilith.
// Click for a portrait card with character selector and desktop roaming toggles.
Panel {
  id: root
  moduleName: "samashech.nyx"
  ipcTarget: "samashech.nyx"
  manageIpc: false

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property color fg: root.barForeground
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

  // ---------------------------------------------------------------- character & roaming state
  readonly property var roster: ["nyx", "casse", "vesper", "momo", "sera", "roxy", "lilith"]
  readonly property var characterNames: ({
    nyx: "Nyx", casse: "Casse", vesper: "Vesper", momo: "Momo", sera: "Sera", roxy: "Roxy", lilith: "Lilith"
  })
  readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/omarchy-nyx"
  readonly property string rgbHelper: Qt.resolvedUrl("nyxrgb").toString().replace(/^file:\/\//, "")
  readonly property string keyHelper: Qt.resolvedUrl("keyrate").toString().replace(/^file:\/\//, "")
  readonly property string voiceHelper: Qt.resolvedUrl("nyxvoice").toString().replace(/^file:\/\//, "")
  property bool roam: true
  property bool pair: false
  property bool kbd: false
  property bool voice: true
  property real lastVoiceAt: 0
  property string character: "nyx"
  readonly property string charPrefix: character === "nyx" ? "" : character + "."
  property bool stateLoaded: false
  readonly property string voiceSockPath: (Quickshell.env("XDG_RUNTIME_DIR") || ("/tmp/omarchy-nyx-" + Quickshell.env("UID"))) + "/omarchy-nyx-voice.sock"

  // Persistent socket to the voice daemon: no process spawn per line (~150ms saved).
  // Falls back to the nyxvoice helper (which auto-starts the daemon) when disconnected.
  Socket {
    id: voiceSock
    path: root.voiceSockPath
    connected: false
  }
  Timer {
    id: voiceReconnect
    interval: 1200
    onTriggered: if (root.voice && !voiceSock.connected) { voiceSock.connected = false; voiceSock.connected = true }
  }
  function voiceSend(msg, fallbackArgs) {
    if (voiceSock.connected) {
      voiceSock.write(JSON.stringify(msg) + "\n")
      voiceSock.flush()
      return
    }
    if (fallbackArgs) Quickshell.execDetached([root.voiceHelper].concat(fallbackArgs))
    voiceReconnect.restart()
  }
  function voiceWarm() {
    var chars = [root.character]
    if (root.pair) for (var i = 0; i < root.roster.length; i++) if (chars.indexOf(root.roster[i]) < 0) chars.push(root.roster[i])
    voiceSend({ cmd: "warm", characters: chars }, ["warm"].concat(chars))
  }

  FileView {
    path: root.stateDir + "/state.json"
    printErrors: false
    onLoaded: {
      try {
        var s = JSON.parse(text())
        if (typeof s.roam === "boolean") root.roam = s.roam
        if (typeof s.pair === "boolean") root.pair = s.pair
        if (typeof s.kbd === "boolean") root.kbd = s.kbd
        if (typeof s.voice === "boolean") root.voice = s.voice
        if (root.roster.indexOf(s.character) >= 0) root.character = s.character
      } catch (e) {}
      root.stateLoaded = true
      if (root.primaryBar && root.voice && root.roam) root.voiceWarm()
    }
    onLoadFailed: {
      root.stateLoaded = true
      if (root.primaryBar && root.voice && root.roam) root.voiceWarm()
    }
  }
  Process { id: saver }
  function saveState() {
    saver.command = ["sh", "-c", "mkdir -p \"$1\" && printf '%s' \"$2\" > \"$1/state.json\"", "sh",
                     root.stateDir, JSON.stringify({ roam: root.roam, pair: root.pair, kbd: root.kbd, voice: root.voice, character: root.character })]
    saver.running = true
  }
  function speakLine(ch, txt, interrupt, actName) {
    if (!root.voice) return
    var clean = String(txt || "").replace(/[<>]/g, "").trim()
    if (!clean) return
    var now = Date.now()
    if (!interrupt && now - root.lastVoiceAt < 2200) return
    root.lastVoiceAt = now
    var who = String(ch || root.character), act = String(actName || root.mood)
    root.voiceSend({ cmd: "say", character: who, interrupt: !!interrupt, act: act, text: clean },
                   ["say", who, interrupt ? "interrupt" : "queue", act, clean])
  }
  function setRoam(v) {
    roam = !!v
    saveState()
    if (!roam && kbd) Quickshell.execDetached(["/usr/bin/python3", "-I", root.rgbHelper, "off"])
    if (!roam && !opened) root.voiceSend({ cmd: "stop" }, ["stop"])
    if (roam && voice && primaryBar) root.voiceWarm()
  }
  function setPair(v) {
    pair = !!v
    saveState()
    if (kbd && roam) syncRgb(false, "")
    if (pair && voice && roam && primaryBar) voiceWarm()
  }
  function setKbd(v) {
    kbd = !!v
    saveState()
    if (!kbd) Quickshell.execDetached(["/usr/bin/python3", "-I", root.rgbHelper, "off"])
    else syncRgb(false, "")
  }
  function setVoice(v) {
    voice = !!v
    saveState()
    if (!voice) root.voiceSend({ cmd: "stop" }, ["stop"])
    else root.voiceWarm()
  }
  function setCharacter(c) {
    character = (roster.indexOf(c) >= 0) ? c : "nyx"
    saveState()
    pickLine()
    if (kbd && roam) syncRgb(false, "")
    if (voice && primaryBar) root.voiceWarm()
  }
  function activeRoamers() {
    var list = []
    for (var i = 0; i < roamersInst.count; i++) {
      var item = roamersInst.objectAt(i)
      if (item && item.visible && !item.blocked) list.push(item)
    }
    return list
  }
  function findRoamer(ch) {
    for (var i = 0; i < roamersInst.count; i++) {
      var item = roamersInst.objectAt(i)
      if (item && item.character === ch) return item
    }
    return null
  }
  function syncRgb(isSplat, who) {
    if (!root.kbd || !root.roam) return
    var pairs = []
    for (var i = 0; i < roamersInst.count; i++) {
      var r = roamersInst.objectAt(i)
      if (r && r.visible && !r.blocked) pairs.push(r.character + ":" + r.kbdZone)
    }
    if (!pairs.length) pairs.push(root.character + ":-1")
    var cmd = ["/usr/bin/python3", "-I", root.rgbHelper, isSplat ? "splat" : "zone"]
    if (isSplat) cmd.push(String(who || root.character))
    for (var j = 0; j < pairs.length; j++) cmd.push(pairs[j])
    Quickshell.execDetached(cmd)
  }

  // ---------------------------------------------------------------- senses
  property int cpuTemp: 0
  property int fanRpm: 0
  readonly property var player: {
    var list = Mpris.players.values
    for (var i = 0; i < list.length; i++) if (list[i].isPlaying) return list[i]
    return null
  }
  readonly property bool lowBattery: {
    var d = UPower.displayDevice
    return !!(d && d.isPresent && d.state === UPowerDeviceState.Discharging && d.percentage <= 0.2)
  }
  readonly property int batteryPct: {
    var d = UPower.displayDevice
    return d && d.isPresent ? Math.round(d.percentage * 100) : -1
  }
  IdleMonitor { id: idle; timeout: 120; respectInhibitors: true }

  property bool amused: false
  function reportLaugh() { Quickshell.execDetached(["omarchy-shell", "samashech.achievements", "bump", "nyx", "1"]) }
  property real lid: 1           // shared blink for the bar face and the portrait
  Timer { id: amusedTimer; interval: 1800; onTriggered: root.amused = false }

  readonly property string mood: amused ? "happy" : (idle.isIdle && !player) ? "sleeping"
    : cpuTemp >= 85 ? "hot" : player ? "vibing" : lowBattery ? "bored" : "smug"

  readonly property string moodLabel: strings.t(charPrefix + "mood." + root.mood)

  property string tempPath: ""
  property string fanPath: ""
  Process {
    running: true
    command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name 2>/dev/null); if [ \"$n\" = \"acer\" ] && [ -e \"$h/fan1_input\" ]; then echo \"FAN:$h/fan1_input\"; fi; for l in $h/temp*_label; do [ -e \"$l\" ] || continue; case \"$n:$(cat $l)\" in coretemp:Package*|k10temp:Tctl) echo \"TEMP:${l%_label}_input\";; esac; done; done"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").trim().split("\n")
        for (var i = 0; i < lines.length; i++) {
          var s = lines[i].trim()
          if (s.indexOf("TEMP:") === 0) {
            var tp = s.slice(5)
            if (/^\/sys\/class\/hwmon\/hwmon\d+\/temp\d+_input$/.test(tp)) root.tempPath = tp
          } else if (s.indexOf("FAN:") === 0) {
            var fp = s.slice(4)
            if (/^\/sys\/class\/hwmon\/hwmon\d+\/fan\d+_input$/.test(fp)) root.fanPath = fp
          }
        }
      }
    }
  }
  FileView {
    id: tempFile
    path: root.tempPath
    printErrors: false
    onLoaded: { var t = parseInt(text()); if (t > 0 && t < 150000) root.cpuTemp = Math.round(t / 1000) }
  }
  FileView {
    id: fanFile
    path: root.fanPath
    printErrors: false
    onLoaded: { var r = parseInt(text()); if (r >= 0 && r < 20000) root.fanRpm = r }
  }
  Timer {
    interval: 3000
    repeat: true
    running: root.tempPath !== "" || root.fanPath !== ""
    triggeredOnStart: true
    onTriggered: {
      if (root.tempPath !== "") tempFile.reload()
      if (root.fanPath !== "") fanFile.reload()
    }
  }

  // ---------------------------------------------------------------- what she says
  property string line: ""
  function safe(s) { return String(s || "").replace(/[<>]/g, "").slice(0, 60) }
  function randomLineFor(ch) {
    var h = new Date().getHours()
    var pool = []
    if (mood === "hot") pool = ["hot1", "hot2", "hot3"]
    else if (mood === "vibing") pool = ["music1", "music2", "music3"]
    else if (lowBattery) pool = ["battery1", "battery2"]
    else if (h >= 1 && h < 5) pool = ["late1", "late2", "late3"]
    else if (h < 11) pool = ["morning1", "morning2"]
    else pool = ["idle1", "idle2", "idle3", "idle4", "idle5"]
    var key = pool[Math.floor(Math.random() * pool.length)]
    var prefix = (!ch || ch === "nyx") ? "line." : ch + ".line."
    return strings.t(prefix + key)
      .replace("%1", player ? safe(player.trackTitle) : "")
      .replace("%2", String(cpuTemp))
      .replace("%3", String(batteryPct))
  }
  function pickLine() { line = randomLineFor(character) }
  onOpenedChanged: if (opened) { pickLine(); speakLine(character, line, true, mood) }
  function tr(key) { return strings.t(key) }

  // Roamers on desktop: only the bar on the first screen lets them out.
  readonly property var barScreen: QsWindow.window ? QsWindow.window.screen : null
  readonly property bool primaryBar: !!barScreen && Quickshell.screens.length > 0 && barScreen.name === Quickshell.screens[0].name
  readonly property bool anyRoamerVisible: {
    for (var i = 0; i < roamersInst.count; i++) {
      var r = roamersInst.objectAt(i)
      if (r && r.visible && !r.blocked) return true
    }
    return false
  }

  // Centralized world / cursor / keyboard telemetry so 7 roamers share 1 poller each
  property string worldRaw: ""
  property real rawCursorX: -1
  property real rawCursorY: -1
  property int cursorTick: 0
  property real lastOpenAt: -15
  property real fastTypingSecs: 0
  property real bsRecent: 0
  property real lastBsAt: -30
  property real lastTiredAt: -60
  property real upSecs: 0

  Timer {
    interval: 1000
    repeat: true
    running: root.roam && root.stateLoaded && root.primaryBar
    onTriggered: root.upSecs += 1
  }

  Process {
    id: worldScan
    command: ["sh", "-c", "hyprctl -j monitors; echo '@@nyx@@'; hyprctl -j clients"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.worldRaw = text }
  }
  Timer {
    interval: 2500
    repeat: true
    running: root.roam && root.stateLoaded && root.primaryBar
    triggeredOnStart: true
    onTriggered: root.rescan()
  }
  Timer { id: worldRescanSoon; interval: 180; onTriggered: root.rescan() }
  function rescan() { if (!worldScan.running) worldScan.running = true }

  function pickSpeaker(preferredOrder) {
    var list = activeRoamers()
    if (!list.length) return null
    for (var i = 0; i < preferredOrder.length; i++) {
      for (var j = 0; j < list.length; j++) if (list[j].character === preferredOrder[i]) return list[j]
    }
    for (var k = 0; k < list.length; k++) if (list[k].character === root.character) return list[k]
    return list[Math.floor(Math.random() * list.length)]
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (!root.roam || !root.primaryBar) return
      var n = String(event && event.name ? event.name : "")
      if (/^(openwindow|closewindow|movewindow|changefloatingmode|workspace|focusedmon|fullscreen|activespecial)/.test(n)) worldRescanSoon.restart()
      if (n === "openwindow" && root.upSecs - root.lastOpenAt > 10) {
        var fields = String(event && event.data ? event.data : "").split(",")
        var cls = (fields.length >= 3 ? fields[2] : "").toLowerCase().trim()
        if (!cls) return
        var kind = "other"
        if (/spotify|music|cava|amberol|elisa|rhythmbox/.test(cls)) kind = "music"
        else if (/code|codium|zed|nvim|neovim|jetbrains|cursor|alacritty|kitty|foot|ghostty|wezterm/.test(cls)) kind = "code"
        else if (/brave|chrome|chromium|firefox|zen|nyxt|vivaldi|librewolf/.test(cls)) kind = "browser"
        else if (Math.random() > 0.45) return
        var order = kind === "browser" ? ["roxy", "nyx", "lilith"]
                  : kind === "music" ? ["roxy", "sera", "nyx"]
                  : kind === "code" ? ["lilith", "vesper", "nyx"]
                  : ["lilith", "momo", "casse"]
        var speaker = root.pickSpeaker(order)
        if (!speaker) return
        root.lastOpenAt = root.upSecs
        speaker.onAppOpened(kind)
      }
    }
  }

  Process {
    id: curProc
    command: ["hyprctl", "cursorpos"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var m = String(text || "").trim().match(/^(-?\d+)\s*,\s*(-?\d+)$/)
        if (!m) return
        root.rawCursorX = parseInt(m[1], 10)
        root.rawCursorY = parseInt(m[2], 10)
        root.cursorTick += 1
      }
    }
  }
  Timer {
    interval: 150
    repeat: true
    running: root.roam && root.stateLoaded && root.primaryBar && root.anyRoamerVisible
    onTriggered: if (!curProc.running) curProc.running = true
  }

  Process {
    id: keyProc
    running: root.roam && root.stateLoaded && root.primaryBar && root.anyRoamerVisible
    command: ["/usr/bin/python3", "-I", root.keyHelper]
    stdout: SplitParser {
      onRead: function(line) {
        var p = String(line || "").trim().split("\t")
        if (p.length !== 2) return
        var k = parseInt(p[0], 10) || 0
        var b = parseInt(p[1], 10) || 0
        if (k >= 5) root.fastTypingSecs += 1
        else root.fastTypingSecs = Math.max(0, root.fastTypingSecs - 1.5)
        root.bsRecent = root.bsRecent * 0.7 + b
        var sp = root.pickSpeaker(["lilith", root.character, "vesper", "nyx"])
        if (!sp) return
        if (root.bsRecent >= 6 && root.upSecs - root.lastBsAt > 25) {
          root.lastBsAt = root.upSecs
          root.bsRecent = 0
          sp.onBackspaceWarn()
        } else if (root.fastTypingSecs >= 30 && root.upSecs - root.lastTiredAt > 45) {
          root.lastTiredAt = root.upSecs
          root.fastTypingSecs = 0
          sp.onTypingTired()
        }
      }
    }
  }

  Instantiator {
    id: roamersInst
    active: root.roam && root.stateLoaded && root.primaryBar
    model: root.pair ? root.roster : [root.character]
    onObjectAdded: if (root.kbd) root.syncRgb(false, "")
    onObjectRemoved: if (root.kbd) root.syncRgb(false, "")
    delegate: Roamer {
      required property string modelData
      required property int index
      nyx: root
      screen: root.barScreen
      character: modelData
      roamIndex: index
      fx: (root.barScreen ? root.barScreen.width : 1920) * (0.14 + (index % 7) * 0.12)
    }
  }

  property var trackedReminders: ({})
  function fireReminder(label) {
    var clean = safe(label)
    if (!clean) return
    var target = findRoamer("lilith") || findRoamer(root.character) || (roamersInst.count > 0 ? roamersInst.objectAt(0) : null)
    if (target) target.showSign(clean)
  }
  Process {
    id: remProc
    command: ["omarchy-reminder", "show", "--json"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        // `omarchy-reminder show --json` prints {count, active, tooltip, reminders: [...]}
        var parsed
        try { parsed = JSON.parse(String(text || "{}")) } catch (e) { return }
        var arr = parsed && Array.isArray(parsed.reminders) ? parsed.reminders.slice(0, 50) : []
        var map = root.trackedReminders || ({})
        var now = Date.now() / 1000
        for (var i = 0; i < arr.length; i++) {
          var r = arr[i]
          if (!r || !r.unit || !r.at) continue
          var u = String(r.unit)
          if (!map[u]) map[u] = { at: +r.at, label: root.safe(r.label || "Reminder"), fired: false }
        }
        for (var k in map) {
          var item = map[k]
          if (item && !item.fired && now >= item.at - 2) {
            item.fired = true
            root.fireReminder(item.label)
          }
          if (item && now > item.at + 60) delete map[k]
        }
        root.trackedReminders = map
      }
    }
  }
  Timer {
    interval: 2500
    repeat: true
    running: root.roam && root.primaryBar
    triggeredOnStart: true
    onTriggered: if (!remProc.running) remProc.running = true
  }

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function toss(): void {
      for (var i = 0; i < roamersInst.count; i++) {
        var r = roamersInst.objectAt(i)
        if (r) r.toss()
      }
    }
    function cleaned(bytes: string): void {
      var sp = root.pickSpeaker(["lilith", root.character, "momo", "nyx"])
      for (var i = 0; i < roamersInst.count; i++) {
        var r = roamersInst.objectAt(i)
        if (r) r.cleaned(bytes, r === sp)
      }
    }
    function remind(minutes: string, text: string): void {
      var clean = root.safe(text || "Reminder")
      if (!clean) return
      if (minutes === "now" || minutes === "0") {
        root.fireReminder(clean)
        return
      }
      var mins = parseInt(String(minutes || ""), 10)
      if (!(mins >= 1 && mins <= 1440)) return
      // the poll above picks up the new systemd timer and shows the sign when it's due
      Quickshell.execDetached(["omarchy-reminder", String(mins), clean])
    }
    function roam(on: string): void { root.setRoam(on === "on" || on === "true" || (on === "" && !root.roam)) }
    function pair(on: string): void { root.setPair(on === "on" || on === "true" || (on === "" && !root.pair)) }
    function select(name: string): void { root.setCharacter(name) }
    function kiss(): void {
      if (!root.roam) root.setRoam(true)
      if (!root.pair) root.setPair(true)
      kissTimer.restart()
    }
  }
  // gives freshly spawned roamers a moment to land before the first one goes over
  Timer {
    id: kissTimer
    interval: 1800
    onTriggered: {
      var list = root.activeRoamers()
      if (list.length < 2) return
      var a = list[Math.floor(Math.random() * list.length)]
      var others = list.filter(function(r) { return r !== a })
      a.goKiss(others[Math.floor(Math.random() * others.length)])
    }
  }

  // ---------------------------------------------------------------- bar face
  implicitWidth: Style.bar.iconSlot
  implicitHeight: Style.bar.iconSlot + Style.space(4)

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: function(m) {
      if (m.button === Qt.RightButton) { root.amused = true; amusedTimer.restart(); root.reportLaugh() }
      else root.toggle()
    }
    onEntered: if (root.bar) root.bar.showTooltip(root, root.moodLabel)
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  Item {
    id: barFace
    width: Style.space(24); height: width
    anchors.centerIn: parent
    property real bob: 0
    transform: Translate { y: barFace.bob }
    SequentialAnimation {
      running: root.mood === "vibing"
      loops: Animation.Infinite
      onRunningChanged: if (!running) barFace.bob = 0
      NumberAnimation { target: barFace; property: "bob"; to: -Style.space(2); duration: 260; easing.type: Easing.OutQuad }
      NumberAnimation { target: barFace; property: "bob"; to: 0; duration: 260; easing.type: Easing.InQuad }
    }
    Face { anchors.fill: parent; character: root.character; mood: root.mood; lid: root.lid }
  }

  // blinking, shared by both faces
  Timer {
    interval: 3500 + Math.random() * 3500
    repeat: true
    running: root.mood === "smug" || root.mood === "bored" || root.mood === "hot"
    onTriggered: { interval = 3500 + Math.random() * 3500; blink.restart() }
  }
  SequentialAnimation {
    id: blink
    NumberAnimation { target: root; property: "lid"; to: 0.1; duration: 70 }
    NumberAnimation { target: root; property: "lid"; to: 1; duration: 120 }
  }

  // ---------------------------------------------------------------- portrait card
  KeyboardPanel {
    id: panel
    anchorItem: root
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(350))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      anchors.fill: parent
      implicitHeight: row.implicitHeight + Style.space(12) + charRow.height + Style.space(12) + roamRow.height + Style.space(10) + pairRow.height + Style.space(10) + kbdRow.height + Style.space(10) + voiceRow.height
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Row {
        id: row
        width: parent.width
        spacing: Style.space(14)
        Face {
          id: big
          width: Style.space(110); height: width
          character: root.character
          mood: root.mood
          lid: root.lid
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { root.amused = true; amusedTimer.restart(); root.pickLine(); root.speakLine(root.character, root.line, true, root.mood); root.reportLaugh() }
          }
        }
        Column {
          width: row.width - big.width - row.spacing
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(6)
          Text {
            text: root.characterNames[root.character] || "Nyx"
            textFormat: Text.PlainText
            color: root.fg; font.family: root.fontFamily
            font.pixelSize: Style.font.title; font.bold: true
          }
          Text {
            width: parent.width
            text: root.moodLabel
            textFormat: Text.PlainText
            color: root.fg; opacity: 0.55; font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
          Text {
            width: parent.width
            text: "“" + root.line + "”"
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.fg; font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
            font.italic: true
          }
        }
      }

      // ---------------------------------------------------------------- character selector (all 7 characters)
      Column {
        id: charRow
        y: row.height + Style.space(12)
        width: parent.width
        spacing: Style.space(6)

        Text {
          text: strings.t("character.label")
          textFormat: Text.PlainText
          color: root.fg; font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }

        Flow {
          id: charFlow
          width: parent.width
          spacing: Style.space(6)

          Repeater {
            model: [
              { id: "nyx", label: "Nyx" },
              { id: "casse", label: "Casse" },
              { id: "vesper", label: "Vesper" },
              { id: "momo", label: "Momo" },
              { id: "sera", label: "Sera" },
              { id: "roxy", label: "Roxy" },
              { id: "lilith", label: "Lilith" }
            ]
            Rectangle {
              required property var modelData
              readonly property bool active: root.character === modelData.id
              width: pillContent.implicitWidth + Style.space(16)
              height: Style.space(26)
              radius: height / 2
              color: active ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18)
                            : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.06)
              border.width: 1
              border.color: active ? Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.45)
                                   : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.14)

              Row {
                id: pillContent
                anchors.centerIn: parent
                spacing: Style.space(5)
                Face {
                  width: Style.space(16); height: width
                  anchors.verticalCenter: parent.verticalCenter
                  character: modelData.id
                  mood: "smug"
                }
                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  text: modelData.label
                  textFormat: Text.PlainText
                  color: root.fg
                  opacity: active ? 1.0 : 0.68
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: active
                }
              }

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.setCharacter(modelData.id)
              }
            }
          }
        }
      }

      Item {
        id: roamRow
        y: charRow.y + charRow.height + Style.space(12)
        width: parent.width
        height: Math.max(roamText.implicitHeight, roamSwitch.implicitHeight)
        Column {
          id: roamText
          anchors.left: parent.left
          anchors.right: roamSwitch.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          Text {
            text: strings.t("roam.toggle")
            textFormat: Text.PlainText
            color: root.fg; font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }
          Text {
            width: parent.width
            text: strings.t("roam.hint")
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.fg; opacity: 0.5; font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
        ToggleSwitch {
          id: roamSwitch
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          checked: root.roam
          onToggled: root.setRoam(!root.roam)
        }
      }

      Item {
        id: pairRow
        y: roamRow.y + roamRow.height + Style.space(10)
        width: parent.width
        height: Math.max(pairText.implicitHeight, pairSwitch.implicitHeight)
        Column {
          id: pairText
          anchors.left: parent.left
          anchors.right: pairSwitch.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          Text {
            text: strings.t("pair.toggle")
            textFormat: Text.PlainText
            color: root.fg; font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }
          Text {
            width: parent.width
            text: strings.t("pair.hint")
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.fg; opacity: 0.5; font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
        ToggleSwitch {
          id: pairSwitch
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          checked: root.pair
          onToggled: root.setPair(!root.pair)
        }
      }

      Item {
        id: kbdRow
        y: pairRow.y + pairRow.height + Style.space(10)
        width: parent.width
        height: Math.max(kbdText.implicitHeight, kbdSwitch.implicitHeight)
        Column {
          id: kbdText
          anchors.left: parent.left
          anchors.right: kbdSwitch.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          Text {
            text: strings.t("kbd.toggle")
            textFormat: Text.PlainText
            color: root.fg; font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }
          Text {
            width: parent.width
            text: strings.t("kbd.hint")
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.fg; opacity: 0.5; font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
        ToggleSwitch {
          id: kbdSwitch
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          checked: root.kbd
          onToggled: root.setKbd(!root.kbd)
        }
      }

      Item {
        id: voiceRow
        y: kbdRow.y + kbdRow.height + Style.space(10)
        width: parent.width
        height: Math.max(voiceText.implicitHeight, voiceSwitch.implicitHeight)
        Column {
          id: voiceText
          anchors.left: parent.left
          anchors.right: voiceSwitch.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          Text {
            text: strings.t("voice.toggle")
            textFormat: Text.PlainText
            color: root.fg; font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
          }
          Text {
            width: parent.width
            text: strings.t("voice.hint")
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            color: root.fg; opacity: 0.5; font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
        ToggleSwitch {
          id: voiceSwitch
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          checked: root.voice
          onToggled: root.setVoice(!root.voice)
        }
      }
    }
  }
}
