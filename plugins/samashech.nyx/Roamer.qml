import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// Desktop companion window for one character (nyx, casse, vesper, momo, sera, roxy, lilith).
// Only her own body takes input (the window mask), so clicks pass through everywhere else.
PanelWindow {
  id: win

  property var nyx: null          // the bar widget: mood, lid, player, cpuTemp, pickLine(), tr(), setRoam()
  property string character: win.nyx ? win.nyx.character : "nyx"
  property int roamIndex: 0
  readonly property real bubbleW: bubble.visible ? bubble.width : 0
  readonly property real bubbleH: bubble.visible ? bubble.height : 0
  readonly property real bubbleY: bubble.y

  readonly property string accentColor: ({
    nyx: "#68e354", casse: "#e89878", vesper: "#c84bff", momo: "#ff5ca8",
    sera: "#38e8ff", roxy: "#ff2ea6", lilith: "#ff3b5c"
  })[win.character] || "#68e354"
  readonly property string burstBgColor: ({
    nyx: "#78f564", casse: "#ffd54a", vesper: "#c84bff", momo: "#ff7ac3",
    sera: "#38e8ff", roxy: "#ff4db8", lilith: "#ff4d6d"
  })[win.character] || "#78f564"
  readonly property string charPrefix: win.character === "nyx" ? "" : win.character + "."

  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "samashech-nyx-roam-" + win.character
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  anchors { top: true; bottom: true; left: true; right: true }
  visible: !blocked
  mask: Region { item: win.blocked ? null : hit }

  readonly property real sw: screen ? screen.width : 1920
  readonly property real sh: screen ? screen.height : 1080

  // ---------------------------------------------------------------- world
  property var platforms: []      // [{id, x1, x2, y, yBottom}], the floor last
  property var edges: []          // [{id, x, y1, y2, side}] vertical window edges for peeking
  property bool blocked: false
  property var reserved: [0, 0, 0, 0]
  property real monX: 0
  property real monY: 0
  readonly property var floor: ({ id: "floor", x1: reserved[0] + 34, x2: sw - reserved[2] - 34, y: sh - reserved[3] })

  function rescan() { if (win.nyx) win.nyx.rescan() }
  function onAppOpened(kind) {
    if (!win.visible || win.blocked) return
    win.speak(win.pickOne("roam.open." + kind, 2), 3.2)
    if (win.character === "roxy" && kind === "music" && !isBusyForPair(win.act)) {
      win.setAct("dance", win.rand(6, 10))
    }
  }
  function onBackspaceWarn() {
    if (!win.visible || win.blocked) return
    win.speak(win.pickOne("roam.backspace", 3), 3.2)
  }
  function onTypingTired() {
    if (!win.visible || win.blocked) return
    if (win.act === "stand" || win.act === "look" || win.act === "walk") {
      win.setAct("tired", 4.5)
      win.speak(win.pickOne("roam.typing", 3), 3.5)
    }
  }
  Connections {
    target: win.nyx
    function onWorldRawChanged() {
      if (win.nyx && win.nyx.worldRaw !== "") win.readWorld(win.nyx.worldRaw)
    }
    function onCursorTickChanged() {
      if (!win.nyx || !win.visible || win.blocked) return
      var lx = win.nyx.rawCursorX - win.monX
      var ly = win.nyx.rawCursorY - win.monY
      if (win.cursorX >= 0 && Math.hypot(lx - win.cursorX, ly - win.cursorY) < 6) win.cursorStill += 0.15
      else win.cursorStill = 0
      win.cursorX = lx; win.cursorY = ly
      win.gaze = win.idleIsh ? Math.max(-1, Math.min(1, (lx - win.fx) / 200)) : 0
      if (win.idleIsh && Math.hypot(lx - win.fx, ly - (win.fy - 75)) < 85) {
        win.lastTouchAt = win.t
        if (win.t - win.lastHoverAt > 8) {
          win.lastHoverAt = win.t
          win.facing = lx >= win.fx ? 1 : -1
          win.amused = true; amusedTimer.restart()
          win.spawnHearts(win.character === "momo" ? 4 : 2, true)
          if (win.sayLeft <= 0) win.speak(win.pickOne("roam.hover", 3), 2.5)
        }
      }
      if (win.act === "peek") {
        if (Math.hypot(lx - win.fx, ly - (win.fy - 95)) < 150 || (win.cursorStill === 0 && win.actLeft < 16.5)) {
          win.unpeek(true)
        }
      } else if (win.cursorStill >= (win.character === "lilith" || win.character === "vesper" ? 7 : 10) && (win.act === "stand" || win.act === "look") && win.edges.length > 0 && win.t - win.lastPeekAt > 35) {
        win.startPeek()
      }
    }
  }

  function readWorld(raw) {
    var parts = String(raw).split("@@nyx@@")
    if (parts.length !== 2) return
    var mons, clients
    try { mons = JSON.parse(parts[0]); clients = JSON.parse(parts[1]) } catch (e) { return }
    if (!Array.isArray(mons) || !Array.isArray(clients)) return
    var name = screen ? screen.name : ""
    var m = null
    for (var i = 0; i < mons.length; i++) if (mons[i].name === name) m = mons[i]
    if (!m && mons.length) m = mons[0]
    if (!m) return
    var res = Array.isArray(m.reserved) && m.reserved.length === 4 ? m.reserved.map(function(v) { return Math.max(0, Math.min(400, +v || 0)) }) : [0, 0, 0, 0]
    if (res.join() !== reserved.join()) reserved = res
    monX = +m.x || 0
    monY = +m.y || 0
    var ws = m.activeWorkspace ? m.activeWorkspace.id : -999
    var special = m.specialWorkspace && m.specialWorkspace.name ? String(m.specialWorkspace.name) : ""
    var block = special.indexOf("special:screensaver") === 0
    var list = []
    var edgeList = []
    for (var j = 0; j < clients.length && j < 200; j++) {
      var c = clients[j]
      if (!c || !c.mapped || c.hidden || !c.workspace || c.workspace.id !== ws) continue
      if (c.fullscreen === 2 || c.fullscreen === true) block = true
      if (!Array.isArray(c.at) || !Array.isArray(c.size)) continue
      var cid = String(c.address || j).slice(0, 24)
      var wx1 = (+c.at[0]) - (+m.x || 0)
      var wx2 = wx1 + (+c.size[0])
      var wy1 = (+c.at[1]) - (+m.y || 0)
      var wy2 = wy1 + (+c.size[1])
      if (wy2 - wy1 >= 180) {
        if (wx1 > res[0] + 60 && wx1 < sw - res[2] - 60) edgeList.push({ id: cid + ":L", x: wx1, y1: wy1, y2: wy2, side: -1 })
        if (wx2 > res[0] + 60 && wx2 < sw - res[2] - 60) edgeList.push({ id: cid + ":R", x: wx2, y1: wy1, y2: wy2, side: 1 })
      }
      var y = wy1
      var x1 = wx1 + 26
      var x2 = x1 + (+c.size[0]) - 52
      if (y < body.feetY + 24 || y > sh - 40 || x2 - x1 < 60) continue
      list.push({ id: cid, x1: x1, x2: x2, y: y, yBottom: wy2 })
    }
    list.push({ id: "floor", x1: floor.x1, x2: floor.x2, y: floor.y, yBottom: floor.y })
    platforms = list
    edges = edgeList
    blocked = block
    followPlatform()
  }

  // ---------------------------------------------------------------- her state
  property real fx: sw * 0.6       // feet x
  property real fy: -200          // feet y (starts above the screen: she drops in)
  readonly property int kbdZone: Math.max(0, Math.min(3, Math.floor(fx / Math.max(1, sw) * 4)))
  onKbdZoneChanged: if (nyx && nyx.kbd) nyx.syncRgb(false, "")
  Component.onCompleted: {
    if (nyx && nyx.kbd) nyx.syncRgb(false, "")
    if (nyx && nyx.worldRaw !== "") readWorld(nyx.worldRaw)
  }
  property var plat: null
  property string act: "fall"
  property real actLeft: 0
  property real targetX: 0
  property int facing: 1
  property real phase: 0
  property real t: 0
  property real vx: 0
  property real vy: 0
  property real fallFrom: -200
  // jump & climb
  property real jx0: 0; property real jy0: 0; property real jx1: 0; property real jy1: 0
  property real jT: 0.6; property real jU: 0; property real jH: 80
  property var jPlat: null
  property var climbPlat: null
  property real climbX: 0
  // speech
  property string say: ""
  property real sayLeft: 0
  property bool wasSleeping: false
  property bool amused: false
  property real lastPairAt: -15
  property string pendingReply: ""
  property string signText: ""
  property string queuedSign: ""
  Timer {
    id: replyTimer
    interval: 1000
    onTriggered: if (win.pendingReply !== "") { win.speak(win.pendingReply, 2.5); win.pendingReply = "" }
  }
  function triggerReply() { replyTimer.restart() }

  function showSign(label) {
    var clean = String(label || "").replace(/[<>]/g, "").trim().slice(0, 60)
    if (!clean) return
    if (act === "peek") unpeek(false)
    climbPlat = null
    var p = plat || floor
    var cx = clampX(sw / 2, p)
    if (Math.abs(fx - cx) > 28) {
      queuedSign = clean
      targetX = cx
      setAct("walk")
    } else {
      startSign(clean)
    }
  }

  function startSign(clean) {
    queuedSign = ""
    signText = clean
    setAct("sign", 20)
    speak(pickOne("roam.remind", 2).replace("%1", clean), 4.5)
  }
  // cursor tracking & peeking
  property real cursorX: -1
  property real cursorY: -1
  property real cursorStill: 0
  property real gaze: 0
  property real lastHoverAt: -10
  property real lastTouchAt: -12
  property var peekEdge: null
  property real lastPeekAt: -30
  readonly property bool idleIsh: !win.blocked && win.visible && (act === "stand" || act === "look" || act === "sit" || act === "floorsit" || act === "crosssit" || act === "peek" || act === "tease")

  function startPeek() {
    if (!edges.length) return
    var best = null
    var bestDist = 1e9
    for (var i = 0; i < edges.length; i++) {
      var e = edges[i]
      var d = Math.abs(e.x - fx)
      if (d < bestDist) { bestDist = d; best = e }
    }
    if (!best) return
    peekEdge = best
    lastPeekAt = t
    facing = best.side
    fx = best.x - best.side * 10
    fy = Math.min(best.y2 - 14, Math.max(best.y1 + 150, Math.min(floor.y, fy)))
    plat = null
    setAct("peek", 18)
  }

  function unpeek(caught) {
    if (peekEdge) {
      fx = Math.max(floor.x1, Math.min(floor.x2, peekEdge.x + peekEdge.side * 26))
      peekEdge = null
    }
    if (caught) speak(pickOne("roam.peek", 3), 3.0)
    if (Math.abs(fy - floor.y) < 18) {
      plat = floor
      fy = floor.y
      setAct("look", 2.2)
    } else {
      startFall()
    }
  }

  onIdleIshChanged: if (!idleIsh) gaze = 0

  // impacts
  property bool screamed: false
  property bool thrown: false
  property int bounces: 0
  property real squashY: 1
  readonly property real lie: act === "splat" ? 1 : 0
  property real lieShown: lie
  Behavior on lieShown { NumberAnimation { duration: win.lie ? 90 : 320; easing.type: Easing.OutCubic } }

  readonly property string pose: {
    if (act === "walk") return "walk"
    if (act === "fall" || act === "jump") return "jump"
    if (act === "sleep") return plat && plat.id !== "floor" ? "sitsleep" : "sleep"
    return act
  }
  readonly property string mood: {
    if (amused) return "happy"
    if (act === "splat") return "sleeping"
    if (act === "dizzy") return "bored"
    if (act === "fall" && screamed) return "hot"
    if (act === "sleep" || act === "yawn") return "sleeping"
    if (act === "drag") return "hot"
    if (act === "jump" || act === "wave" || act === "highfive" || act === "sign" || act === "kicklie") return "happy"
    if (act === "dance") return "vibing"
    if (act === "hot" || act === "tired" || act === "tease" || act === "spank" || act === "bent" || act === "kiss") return "hot"
    var m = nyx ? nyx.mood : "smug"
    return m === "sleeping" || m === "vibing" ? "smug" : m
  }
  readonly property bool seated: pose === "sit" || pose === "sitsleep" || pose === "floorsit" || pose === "sleep"
                                 || pose === "crosssit" || pose === "kicklie"
  readonly property real rigY: fy - (seated ? body.hipY + 5 : body.feetY) - 25 * lieShown

  function rand(a, b) { return a + Math.random() * (b - a) }
  function clampX(x, p) { return Math.max(p.x1, Math.min(p.x2, x)) }

  function speak(text, secs, interrupt) {
    say = String(text || "").replace(/[<>]/g, "").slice(0, 120)
    sayLeft = secs || 3.5
    if (nyx && say !== "") nyx.speakLine(character, say, !!interrupt, act)
  }
  function line(key) { return nyx ? nyx.tr(key) : "" }
  function pickOne(prefix, n) {
    var k = charPrefix + prefix + (1 + Math.floor(Math.random() * n))
    return line(k)
  }

  function setAct(a, secs) { act = a; actLeft = secs || 0 }

  // IPC `toss`: fling her across the screen
  function toss() {
    if (act === "drag") return
    vx = (fx > sw / 2 ? -1 : 1) * rand(1100, 1600)
    vy = -rand(900, 1300)
    startFall(); thrown = true
    speak(pickOne("roam.throw", 5), 1.8, true)
  }

  // IPC `cleaned`: sweep with a broom and announce freed space
  function cleaned(rawBytes, shouldSpeak) {
    var b = Math.max(0, parseFloat(String(rawBytes || "0")) || 0)
    var fmt = b >= 1073741824 ? (b / 1073741824).toFixed(1) + " GB"
            : b >= 1048576 ? Math.round(b / 1048576) + " MB"
            : Math.max(1, Math.round(b / 1024)) + " KB"
    if (act === "peek") unpeek(false)
    climbPlat = null
    setAct("sweep", 4.2)
    dustFactory.createObject(win.contentItem, { x: fx - 18, y: fy, strength: 0.7, side: 0 })
    dustFactory.createObject(win.contentItem, { x: fx + 18, y: fy, strength: 0.7, side: 0 })
    if (shouldSpeak !== false) speak(pickOne("roam.cleaned", 2).replace("%1", fmt), 4.2)
  }

  function startFall() { act = "fall"; fallFrom = fy; plat = null; climbPlat = null; screamed = false; bounces = 0 }

  // ---------------------------------------------------------------- impacts
  // strength 0..1 drives the squash, the dust and whether a comic burst shows.
  function impact(x, y, strength, word, side) {
    squashAnim.stop()
    squashY = 1 - 0.36 * strength
    squashAnim.start()
    dustFactory.createObject(win.contentItem, { x: x, y: y, strength: strength, side: side || 0 })
    if (word) powFactory.createObject(win.contentItem, { x: x, y: y - (side ? 70 : 40), strength: strength, word: line("sfx." + word) })
  }
  SequentialAnimation {
    id: squashAnim
    PauseAnimation { duration: 40 }
    NumberAnimation { target: win; property: "squashY"; to: 1; duration: 520; easing.type: Easing.OutElastic; easing.amplitude: 1.2; easing.period: 0.35 }
  }

  // v is the downward speed at contact (px/s)
  function touchDown(p, v) {
    var strength = Math.max(0, Math.min(1, (v - 450) / 1500))
    // a hard first hit bounces once
    if (v > 1500 && bounces < 1) {
      bounces++
      fy = p.y
      vy = -v * 0.32
      vx *= 0.6
      impact(fx, p.y, strength, "boing")
      return
    }
    land(p, v, strength)
  }

  function land(p, v, strength) {
    plat = p; fy = p.y; vx = 0; vy = 0
    v = v || 0; strength = strength || 0
    var wasThrown = thrown
    thrown = false
    if (v >= 1250 || (bounces > 0 && v >= 500)) {
      impact(fx, fy, Math.max(strength, 0.8), "splat")
      setAct("splat", 1.5)
      if (nyx && nyx.kbd) nyx.syncRgb(true, character)
      speak(pickOne("roam.splat", 5), 2.6)
    } else if (v >= 750) {
      impact(fx, fy, strength, "thud")
      setAct("land", 0.4)
      if (Math.random() < 0.75) speak(pickOne("roam.land", 4), 3)
    } else {
      if (v > 200) impact(fx, fy, strength * 0.6, "")
      setAct("land", 0.22)
      if (wasThrown && p.id !== "floor") speak(pickOne("roam.perch", 3), 3)
    }
    bounces = 0
  }

  // The window she stands on moved or closed: ride along, or fall.
  function followPlatform() {
    if (!plat || act === "fall" || act === "jump" || act === "drag") return
    var p = null
    for (var i = 0; i < platforms.length; i++) if (platforms[i].id === plat.id) p = platforms[i]
    if (!p) {
      speak(pickOne("roam.winclose", 3), 2.5)
      startFall()
      return
    }
    var nx = fx + (p.x1 - plat.x1)
    if (Math.abs(p.y - plat.y) > 1 || nx !== fx) {
      if (nx < p.x1 - 20 || nx > p.x2 + 20) { plat = p; startFall(); return }
      fx = clampX(nx, p); fy = p.y
    }
    plat = p
  }

  function pickGravitateTarget() {
    if (!nyx) return null
    var others = []
    var all = nyx.activeRoamers()
    for (var i = 0; i < all.length; i++) if (all[i] !== win) others.push(all[i])
    if (!others.length) return null
    var samePlat = []
    for (var j = 0; j < others.length; j++) if (plat && others[j].plat && plat.id === others[j].plat.id) samePlat.push(others[j])
    var pool = samePlat.length && Math.random() < 0.72 ? samePlat : others
    return pool[Math.floor(Math.random() * pool.length)]
  }

  function pickCursorPlatform() {
    if (cursorX < 0 || !platforms.length) return null
    var best = null
    var bestScore = 1e9
    for (var i = 0; i < platforms.length; i++) {
      var q = platforms[i]
      var cx = clampX(cursorX, q)
      var dx = Math.abs(cx - cursorX)
      var dy = Math.abs(q.y - cursorY)
      if (Math.abs(cx - fx) > 760) continue
      var score = dx * 2 + dy
      if (score < bestScore) { bestScore = score; best = q }
    }
    return best
  }

  function next() {
    var m = nyx ? nyx.mood : "smug"
    var p = plat || floor
    if (m === "sleeping") {
      if (!wasSleeping) { wasSleeping = true }
      setAct("sleep", 4); return
    }
    if (wasSleeping) { wasSleeping = false; speak(pickOne("roam.wake", 3), 3.5); setAct("look", 2.5); return }
    var hotThresh = character === "sera" ? 76 : 85
    if (nyx && nyx.cpuTemp >= hotThresh && Math.random() < (character === "sera" ? 0.74 : 0.56)) { setAct("hot", rand(3, 5)); return }
    if (nyx && nyx.player && Math.random() < (character === "roxy" ? 0.78 : character === "momo" ? 0.55 : 0.42)) { setAct("dance", rand(6, 11)); return }

    var h = new Date().getHours()
    var lateProb = character === "vesper" || character === "lilith" ? 0.30 : 0.16
    if ((h >= 22 || h < 5) && Math.random() < lateProb) {
      facing = -1
      setAct("pointclock", rand(3, 4.5))
      speak(pickOne("roam.late", 3), 3.5)
      return
    }

    // Crave user's cursor & attention: follow pointer, hop onto active window, show off right beside cursor
    if (cursorX >= 0 && cursorStill < 28) {
      var starved = t - lastTouchAt > 16
      var baseSeek = character === "momo" ? 0.70
                   : character === "roxy" ? 0.58
                   : character === "nyx" ? 0.54
                   : character === "sera" ? 0.48
                   : character === "lilith" ? 0.44
                   : character === "vesper" ? 0.38 : 0.34
      if (starved) baseSeek = Math.min(0.86, baseSeek + 0.18)
      var nearCursorX = Math.abs(fx - cursorX) < 110
      var nearCursorY = Math.abs((fy - 75) - cursorY) < 165
      if (nearCursorX && nearCursorY && Math.random() < (starved ? 0.72 : 0.55)) {
        facing = cursorX >= fx ? 1 : -1
        var arrivalPose = character === "casse" ? (Math.random() < 0.5 ? "tease" : "crosssit")
                        : character === "sera" ? (Math.random() < 0.55 ? "stretch" : "kicklie")
                        : (Math.random() < 0.76 ? "tease" : "kicklie")
        setAct(arrivalPose, rand(3.5, 5.5))
        spawnHearts(character === "momo" ? 5 : 3, true)
        if (sayLeft <= 0 && Math.random() < 0.8) {
          var useTease = Math.random() < 0.55
          speak(pickOne(useTease ? "roam.tease" : "roam.hover", useTease ? 4 : 3), 3.4)
        }
        return
      }
      if (Math.random() < baseSeek) {
        var cPlat = pickCursorPlatform()
        if (cPlat && (!plat || cPlat.id !== plat.id) && Math.random() < (character === "roxy" || character === "momo" ? 0.56 : 0.44)) {
          jumpTo(cPlat, clampX(cursorX + rand(-34, 34), cPlat))
          return
        }
        if (Math.abs(fx - cursorX) > 68) {
          targetX = clampX(cursorX + rand(-32, 32), p)
          if (Math.abs(targetX - fx) > 20) {
            setAct("walk")
            return
          }
        }
      }
    }

    // Gravitate toward other girls out on screen
    var mate = pickGravitateTarget()
    var clingWalk = character === "momo" ? 0.72 : character === "casse" ? 0.36 : 0.48
    var clingJump = character === "momo" ? 0.52 : character === "casse" ? 0.24 : 0.34
    if (mate) {
      if (plat && mate.plat && plat.id === mate.plat.id && Math.abs(fx - mate.fx) > 62 && Math.random() < clingWalk) {
        var sideOff = fx < mate.fx ? -24 : 24
        targetX = clampX(mate.fx + sideOff, p)
        setAct("walk")
        return
      }
      if (mate.plat && (!plat || plat.id !== mate.plat.id) && Math.random() < clingJump) {
        jumpTo(mate.plat, clampX(mate.fx + (Math.random() < 0.5 ? -26 : 26), mate.plat))
        return
      }
    }

    var r = Math.random()
    var loungeBias = character === "casse" || character === "lilith" ? 0.08 : 0
    var activeBias = character === "sera" || character === "roxy" ? 0.06 : 0
    var teaseCap = character === "vesper" || character === "nyx" ? 0.91 : character === "roxy" ? 0.82 : 0.87
    if (r < (character === "casse" ? 0.20 : character === "roxy" ? 0.32 : 0.26)) {
      var dist = rand(90, 520) * (Math.random() < 0.5 ? -1 : 1)
      targetX = clampX(fx + dist, p)
      if (Math.abs(targetX - fx) < 30) targetX = clampX(fx - dist, p)
      setAct("walk")
    } else if (r < 0.37) {
      setAct("look", rand(2, 5))
    } else if (r < 0.46 + loungeBias) {
      setAct(p.id === "floor" ? "floorsit" : "sit", rand(6, 15))
    } else if (r < 0.52 + loungeBias) {
      setAct("crosssit", rand(6, 12))
    } else if (r < (character === "sera" ? 0.65 : 0.58)) {
      setAct("kicklie", rand(5, 9))
    } else if (r < (character === "sera" ? 0.74 : 0.65)) {
      setAct("stretch", rand(2.4, 3.8))
    } else if (r < 0.68 + activeBias * 0.1) {
      setAct("yawn", rand(2.4, 3.6))
    } else if (r < teaseCap) {
      if (cursorX >= 0) facing = cursorX >= fx ? 1 : -1
      setAct("tease", rand(3.8, 5.8))
      spawnHearts(2, true)
      if (sayLeft <= 0 && Math.random() < 0.78) speak(pickOne("roam.tease", 4), 3.4)
    } else if (r < 0.96 && jumpSomewhere()) {
      return
    } else if (r < 0.98) {
      setAct("wave", 1.8)
    } else {
      setAct("stand", rand(1.5, 3))
    }
  }

  function jumpSomewhere() {
    var options = []
    for (var i = 0; i < platforms.length; i++) {
      var q = platforms[i]
      if (plat && q.id === plat.id) continue
      var nearX = clampX(fx, q)
      if (Math.abs(nearX - fx) > 700) continue
      options.push(q)
    }
    if (!options.length) return false
    var q2 = options[Math.floor(Math.random() * options.length)]
    if (q2.id !== "floor" && q2.y < fy - 45 && q2.yBottom >= fy - 24 && Math.random() < 0.45 && climbTo(q2)) return true
    jumpTo(q2, clampX(fx + rand(-160, 160), q2))
    return true
  }

  function climbTo(q) {
    var p = plat || floor
    var d1 = Math.abs(q.x1 - fx), d2 = Math.abs(q.x2 - fx)
    var sx = d1 <= d2 ? q.x1 : q.x2
    if (sx < p.x1 - 16 || sx > p.x2 + 16 || Math.abs(sx - fx) > 420) return false
    climbPlat = q
    climbX = sx
    targetX = clampX(sx, p)
    if (Math.abs(fx - targetX) <= 10) startClimb()
    else setAct("walk")
    return true
  }

  function startClimb() {
    if (!climbPlat) { next(); return }
    fx = climbX
    facing = (climbX <= (climbPlat.x1 + climbPlat.x2) / 2) ? 1 : -1
    plat = null
    phase = 0
    setAct("climb")
  }

  function jumpTo(p, x) {
    jx0 = fx; jy0 = fy; jx1 = x; jy1 = p.y; jPlat = p
    jH = Math.max(50, (jy0 - jy1) * 0.35 + 70)
    jT = 0.55 + Math.min(0.6, Math.hypot(jx1 - jx0, jy1 - jy0) / 1600)
    jU = 0
    facing = jx1 >= jx0 ? 1 : -1
    plat = null
    setAct("jump")
  }

  function isBusyForPair(a) {
    return a === "sleep" || a === "drag" || a === "splat" || a === "dizzy" || a === "sign"
        || a === "sweep" || a === "climb" || a === "jump" || a === "fall" || a === "spank" || a === "bent" || a === "kiss"
  }

  // ---------------------------------------------------------------- kissing
  property bool wantKiss: false
  property real wantKissAt: -100
  function startKiss(p2) {
    wantKiss = false; p2.wantKiss = false
    var mid = clampX((fx + p2.fx) / 2, plat)
    var sgn = fx <= p2.fx ? -1 : 1
    fx = clampX(mid + sgn * 11, plat)
    p2.fx = p2.clampX(mid - sgn * 11, p2.plat)
    facing = -sgn; p2.facing = sgn
    setAct("kiss", 4.8); p2.setAct("kiss", 4.8)
    powFactory.createObject(win.contentItem, { x: mid, y: rigY - 6, strength: 0.45, word: line("sfx.smooch") })
    spawnHearts(6, true); p2.spawnHearts(6, true)
    win.speak(pickOne("pair.kiss", 3), 2.6)
    p2.pendingReply = p2.pickOne("pair.kiss", 3)
    p2.triggerReply()
  }
  // Walk (or jump) over to p2 and kiss her when we get close.
  function goKiss(p2) {
    if (!p2 || !p2.plat || p2 === win) return
    if (act === "peek") unpeek(false)
    if (act === "sign") signText = ""
    climbPlat = null
    wantKiss = true; wantKissAt = t
    lastPairAt = t - 100; p2.lastPairAt = p2.t - 100
    if (!p2.isBusyForPair(p2.act)) { p2.setAct("look", 8); p2.facing = fx >= p2.fx ? 1 : -1 }
    var tx = p2.clampX(p2.fx + (fx <= p2.fx ? -24 : 24), p2.plat)
    if (plat && plat.id === p2.plat.id) { targetX = tx; setAct("walk") }
    else jumpTo(p2.plat, tx)
  }
  function flashAmused() { amused = true; amusedTimer.restart() }

  function hasLine(k) { var s = line(k); return s !== "" && s !== k }

  function speakPairExchange(p2, kind, count) {
    var a = win.character <= p2.character ? win.character : p2.character
    var b = win.character <= p2.character ? p2.character : win.character
    var idx = 1 + Math.floor(Math.random() * 2)
    var base = "pair.match." + a + "_" + b + "." + idx + "."
    if (Math.random() < 0.65 && hasLine(base + win.character) && hasLine(base + p2.character)) {
      win.speak(line(base + win.character), 2.8)
      p2.pendingReply = line(base + p2.character)
      p2.triggerReply()
      return
    }
    var n = 1 + Math.floor(Math.random() * count)
    win.speak(line(win.charPrefix + "pair." + kind + n), 2.6)
    p2.pendingReply = p2.line(p2.charPrefix + "pair." + kind + n)
    p2.triggerReply()
  }

  function meetPartners() {
    if (!nyx || !nyx.pair || isBusyForPair(act)) return
    if (!plat || t - lastPairAt <= 8) return
    var all = nyx.activeRoamers()
    for (var i = 0; i < all.length; i++) {
      var p2 = all[i]
      if (!p2 || p2.roamIndex <= win.roamIndex || !p2.visible || p2.blocked) continue
      if (p2.isBusyForPair(p2.act) || !p2.plat || p2.t - p2.lastPairAt <= 8) continue

      var sameSpot = plat.id === p2.plat.id && Math.abs(fx - p2.fx) < 78 && Math.abs(fy - p2.fy) < 12
      if (!sameSpot) {
        // now and then one of them crosses the platform to steal a kiss
        if (!wantKiss && !p2.wantKiss && plat.id === p2.plat.id && Math.abs(fx - p2.fx) < 460
            && t - lastPairAt > 20 && p2.t - p2.lastPairAt > 20
            && (act === "stand" || act === "look" || act === "walk") && Math.random() < 0.004) {
          if (Math.random() < 0.5) goKiss(p2); else p2.goKiss(win)
          return
        }
        if (t - lastPairAt > 14 && p2.t - p2.lastPairAt > 14 && sayLeft <= 0 && p2.sayLeft <= 0 && Math.random() < 0.012) {
          lastPairAt = t; p2.lastPairAt = p2.t
          facing = p2.fx >= fx ? 1 : -1
          p2.facing = -facing
          setAct("tease", 3.4); p2.setAct("tease", 3.4)
          spawnHearts(3, true); p2.spawnHearts(3, true)
          speakPairExchange(p2, "banter", 6)
          return
        }
        continue
      }

      lastPairAt = t; p2.lastPairAt = p2.t
      climbPlat = null; p2.climbPlat = null
      var kissAsked = (wantKiss && t - wantKissAt < 20) || (p2.wantKiss && p2.t - p2.wantKissAt < 20)
      var mode = kissAsked ? 99 : Math.floor(Math.random() * 7)
      if (mode === 99 || mode === 6) {
        startKiss(p2)
      } else if (mode === 0 || mode === 1) {
        // Playful spank / bent pose interaction
        var mid = clampX((fx + p2.fx) / 2, plat)
        var firstBias = p2.character === "momo" || win.character === "vesper" ? 0.78
                      : (win.character === "momo" || p2.character === "vesper" ? 0.22 : 0.52)
        var winSpanks = Math.random() < firstBias
        var spankDir = Math.random() < 0.5 ? 1 : -1
        var spanker = winSpanks ? win : p2
        var bentOne = winSpanks ? p2 : win
        spanker.fx = spanker.clampX(mid - spankDir * 16, spanker.plat)
        bentOne.fx = bentOne.clampX(mid + spankDir * 16, bentOne.plat)
        spanker.facing = spankDir
        bentOne.facing = spankDir
        spanker.setAct("spank", 2.6)
        bentOne.setAct("bent", 2.6)
        spanker.flashAmused(); bentOne.flashAmused()
        powFactory.createObject(win.contentItem, { x: mid, y: fy - 66, strength: 0.65, word: line("sfx.slap") })
        spawnHearts(5, true); p2.spawnHearts(5, true)
        speakPairExchange(p2, "spank", 4)
      } else if (mode === 2 || mode === 3) {
        // Close-up flirt & tease
        var mid2 = clampX((fx + p2.fx) / 2, plat)
        var sgn2 = fx <= p2.fx ? -1 : 1
        fx = clampX(mid2 + sgn2 * 15, plat)
        p2.fx = p2.clampX(mid2 - sgn2 * 15, p2.plat)
        facing = -sgn2; p2.facing = sgn2
        setAct("tease", 3.6); p2.setAct("tease", 3.6)
        flashAmused(); p2.flashAmused()
        spawnHearts(5, true); p2.spawnHearts(5, true)
        speakPairExchange(p2, "flirt", 4)
      } else if (mode === 4) {
        // Face-to-face banter
        var mid3 = clampX((fx + p2.fx) / 2, plat)
        var sgn3 = fx <= p2.fx ? -1 : 1
        fx = clampX(mid3 + sgn3 * 22, plat)
        p2.fx = p2.clampX(mid3 - sgn3 * 22, p2.plat)
        facing = -sgn3; p2.facing = sgn3
        setAct("look", 3.8); p2.setAct("look", 3.8)
        flashAmused(); p2.flashAmused()
        spawnHearts(3, true); p2.spawnHearts(3, true)
        speakPairExchange(p2, "banter", 6)
      } else if (Math.random() < 0.5) {
        var mid4 = clampX((fx + p2.fx) / 2, plat)
        var sgn4 = fx <= p2.fx ? -1 : 1
        fx = clampX(mid4 + sgn4 * 17, plat)
        p2.fx = p2.clampX(mid4 - sgn4 * 17, p2.plat)
        facing = -sgn4; p2.facing = sgn4
        setAct("highfive", 2.2); p2.setAct("highfive", 2.2)
        powFactory.createObject(win.contentItem, { x: mid4, y: fy - 110, strength: 0.55, word: line("sfx.slap") })
        spawnHearts(3, true); p2.spawnHearts(3, true)
        speakPairExchange(p2, "highfive", 2)
      } else {
        var jumper = (act === "walk" || Math.random() < 0.5) ? win : p2
        var other = (jumper === win) ? p2 : win
        var jdir = jumper.fx <= other.fx ? 1 : -1
        jumper.jumpTo(jumper.plat, jumper.clampX(other.fx + jdir * 92, jumper.plat))
        jumper.speak(jumper.pickOne("pair.dodge", 2), 2.4)
      }
      return
    }
  }

  function step(dt) {
    t += dt
    if (sayLeft > 0) { sayLeft -= dt; if (sayLeft <= 0) say = "" }
    if (nyx && nyx.pair) meetPartners()
    switch (act) {
    case "walk":
      var dir = targetX > fx ? 1 : -1
      facing = dir
      var speed = character === "sera" ? 98
                : character === "roxy" ? 92
                : character === "momo" ? 86
                : character === "nyx" ? 80
                : character === "lilith" ? 74
                : character === "vesper" ? 70 : 64
      fx += dir * speed * dt
      phase += dt * speed / 13
      if ((dir > 0 && fx >= targetX) || (dir < 0 && fx <= targetX)) {
        fx = targetX; phase = 0
        if (queuedSign !== "") startSign(queuedSign)
        else if (climbPlat) startClimb()
        else next()
      }
      break
    case "climb":
      if (!climbPlat) { startFall(); break }
      var cSpeed = 68
      fy -= cSpeed * dt
      phase += dt * cSpeed / 11
      if (fy <= climbPlat.y) {
        var cp = climbPlat
        climbPlat = null
        fx = clampX(fx, cp)
        fy = cp.y
        plat = cp
        phase = 0
        setAct("land", 0.2)
      }
      break
    case "jump":
      jU += dt / jT
      var u = Math.min(1, jU)
      fx = jx0 + (jx1 - jx0) * u
      fy = jy0 + (jy1 - jy0) * u - jH * 4 * u * (1 - u)
      if (u >= 1) { fallFrom = 0; land(jPlat, 420, 0) }
      break
    case "fall":
      var oy = fy
      vy = Math.min(2400, vy + 2600 * dt)
      var wantX = fx + vx * dt
      var nx = Math.max(floor.x1, Math.min(floor.x2, wantX))
      if (nx !== wantX) {
        // side walls (screen edges)
        var hitSpeed = Math.abs(vx)
        if (hitSpeed > 420) {
          var wallX = nx === floor.x1 ? nx - 30 : nx + 30
          impact(wallX, fy - body.feetY * 0.55, Math.min(1, hitSpeed / 1400), "bonk", nx === floor.x1 ? -1 : 1)
          speak(pickOne("roam.wall", 4), 2.6)
        }
        vx = -vx * 0.35
      }
      vx *= Math.pow(0.35, dt)
      var ny = fy + vy * dt
      // ceiling
      if (vy < 0 && ny - body.feetY < 0) {
        ny = body.feetY
        if (vy < -500) {
          impact(nx, 6, Math.min(1, -vy / 1200), "bonk", 0)
          speak(pickOne("roam.ceiling", 3), 2.6)
        }
        vy = -vy * 0.25
      }
      // the long way down
      if (!screamed && vy > 1350 && ny - fallFrom > 260) {
        screamed = true
        if (sayLeft <= 0.5) speak(pickOne("roam.scream", 4), 1.4)
      }
      var hitP = null
      if (vy > 0) for (var i = 0; i < platforms.length; i++) {
        var p = platforms[i]
        if (p.y >= oy - 1 && p.y <= ny && nx >= p.x1 - 10 && nx <= p.x2 + 10 && (!hitP || p.y < hitP.y)) hitP = p
      }
      fx = nx
      if (hitP) { fx = clampX(nx, hitP); touchDown(hitP, vy) }
      else if (ny >= floor.y) { touchDown(floor, vy) }
      else fy = ny
      if (act === "fall" && vx !== 0 && Math.abs(vx) > 30) facing = vx > 0 ? 1 : -1
      break
    case "drag":
      break
    default:
      if (act === "sweep" && Math.floor((t - dt) * 3.5) !== Math.floor(t * 3.5)) {
        dustFactory.createObject(win.contentItem, { x: fx + Math.sin(t * 9) * 20, y: fy, strength: 0.45, side: 0 })
      }
      if ((act === "tease" || act === "hot" || act === "spank" || act === "bent") && Math.floor((t - dt) * 1.25) !== Math.floor(t * 1.25)) {
        spawnHearts(1, true)
      }
      if (act === "kiss" && Math.floor((t - dt) * 2.5) !== Math.floor(t * 2.5)) {
        spawnHearts(1, true)
      }
      actLeft -= dt
      if (actLeft <= 0) {
        if (act === "splat") { setAct("dizzy", 2.4); speak(pickOne("roam.dizzy", 4), 2.6) }
        else if (act === "peek") unpeek(false)
        else {
          if (act === "sign") signText = ""
          next()
        }
      }
    }
  }

  // Smooth frames while she moves; a slow tick while she idles.
  readonly property bool moving: act === "walk" || act === "climb" || act === "jump" || act === "fall" || act === "drag" || act === "dance" || act === "hot"
                                 || act === "wave" || act === "highfive" || act === "sign" || act === "land" || act === "splat" || act === "dizzy"
                                 || act === "stretch" || act === "yawn" || act === "kicklie" || act === "pointclock" || act === "tired" || act === "peek" || act === "sweep" || act === "tease" || act === "spank" || act === "bent" || act === "kiss"
  FrameAnimation {
    running: win.visible && win.moving
    onTriggered: win.step(Math.min(0.05, frameTime))
  }
  Timer {
    interval: win.act === "sleep" ? 120 : 66
    repeat: true
    running: win.visible && !win.moving
    onTriggered: win.step(interval / 1000)
  }
  Timer { id: amusedTimer; interval: 1800; onTriggered: win.amused = false }

  // ---------------------------------------------------------------- her
  readonly property bool isCasse: character === "casse"

  Item {
    id: bodyClip
    x: win.act === "peek" && win.peekEdge && win.peekEdge.side === 1 ? win.peekEdge.x : 0
    y: 0
    width: win.act === "peek" && win.peekEdge
      ? (win.peekEdge.side === 1 ? Math.max(0, win.sw - win.peekEdge.x) : Math.max(0, win.peekEdge.x))
      : win.sw
    height: win.sh
    clip: win.act === "peek" && win.peekEdge !== null

    Body {
      id: body
      x: win.fx - width / 2 - bodyClip.x
      y: win.rigY
      character: win.character
      mood: win.mood
      lid: win.act === "kiss" ? 0.1 : (win.nyx ? win.nyx.lid : 1)
      gaze: win.gaze
      cpuTemp: win.nyx ? win.nyx.cpuTemp : 0
      fanRpm: win.nyx ? win.nyx.fanRpm : 0
      pose: win.pose
      phase: win.phase
      t: win.t
      facing: win.facing
      squashY: win.squashY
      stretch: win.act === "fall" ? 1 + Math.min(0.14, Math.abs(win.vy) / 14000) : 1
      transformOrigin: Item.Bottom
      rotation: 90 * win.facing * win.lieShown
    }
  }

  // dizzy stars circling her head
  Repeater {
    model: 3
    Text {
      required property int index
      visible: win.act === "dizzy"
      readonly property real ang: win.t * 4.2 + index * 2.094
      textFormat: Text.PlainText
      text: "★"
      color: win.accentColor
      font.pixelSize: 11 + 3 * (0.5 + 0.5 * Math.sin(ang))
      x: win.fx + body.a.dx * win.facing + 24 * Math.cos(ang) - width / 2
      y: win.rigY + 4 + 7 * Math.sin(ang) - height / 2
      z: Math.sin(ang) > 0 ? 2 : -1
      opacity: 0.6 + 0.4 * Math.sin(ang)
    }
  }

  // ---------------------------------------------------------------- effects
  Component {
    id: dustFactory
    Item {
      id: dust
      property real strength: 0.5
      property int side: 0          // -1 left wall, 1 right wall, 0 ground/ceiling
      property real p: 0
      z: 3
      Repeater {
        model: 5 + Math.round(dust.strength * 6)
        Rectangle {
          required property int index
          readonly property real dir: dust.side === 0
            ? (index % 2 ? 1 : -1) * (0.35 + 0.65 * ((index * 37) % 11) / 10)
            : -dust.side * (0.3 + 0.7 * ((index * 29) % 7) / 6)
          readonly property real lift: 0.3 + ((index * 53) % 9) / 9
          readonly property real size: 5 + dust.strength * 7 * (0.5 + ((index * 17) % 5) / 5)
          width: size * (1 + dust.p * 0.8); height: width; radius: width / 2
          color: index % 3 === 0 ? win.accentColor : (win.isCasse ? "#f0dfd5" : "#d8d4e2")
          opacity: 0.75 * (1 - dust.p)
          x: dust.side === 0 ? dir * (20 + 70 * dust.strength) * dust.p - width / 2
                             : dir * (12 + 50 * dust.strength) * dust.p - width / 2
          y: dust.side === 0 ? -lift * (10 + 26 * dust.strength) * Math.sin(dust.p * 2.2) - height / 2
                             : (index - 4) * 7 * dust.p - height / 2
        }
      }
      NumberAnimation on p { from: 0; to: 1; duration: 520 + dust.strength * 240; easing.type: Easing.OutCubic; onFinished: dust.destroy() }
    }
  }

  Component {
    id: powFactory
    Item {
      id: pow
      property real strength: 0.5
      property string word: ""
      property real p: 0
      readonly property real r: 24 + 18 * strength
      z: 4
      rotation: (Math.random() - 0.5) * 30
      scale: p < 0.25 ? 0.6 + p * 2.2 : 1.15 - (p - 0.25) * 0.2
      opacity: p < 0.6 ? 1 : 1 - (p - 0.6) / 0.4
      Canvas {
        id: burst
        width: pow.r * 2.4; height: pow.r * 2.4
        x: -width / 2; y: -height / 2
        onPaint: {
          var c = getContext("2d"), cx = width / 2, cy = height / 2, n = 12
          c.reset()
          c.beginPath()
          for (var i = 0; i < n * 2; i++) {
            var rr = (i % 2 ? 0.62 : 1) * pow.r * (0.9 + 0.2 * ((i * 7) % 5) / 4)
            var a = i * Math.PI / n
            c.lineTo(cx + Math.cos(a) * rr * 1.15, cy + Math.sin(a) * rr)
          }
          c.closePath()
          c.fillStyle = win.burstBgColor; c.fill()
          c.lineWidth = 2.5; c.strokeStyle = win.isCasse ? "#3b1d11" : "#121714"; c.stroke()
        }
      }
      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: pow.word
        color: win.isCasse ? "#3b1d11" : "#121714"
        font.family: Style.font.family
        font.pixelSize: 10 + 5 * pow.strength
        font.bold: true
        font.italic: true
      }
      NumberAnimation on p { from: 0; to: 1; duration: 700; easing.type: Easing.Linear; onFinished: pow.destroy() }
    }
  }

  function spawnHearts(n, force) {
    if (win.isCasse && !force) return
    var count = n || 2
    for (var i = 0; i < count; i++) {
      heartFactory.createObject(win.contentItem, {
        x: win.fx + (Math.random() - 0.5) * 36,
        y: win.rigY + 8 + Math.random() * 18,
        drift: (Math.random() - 0.5) * 34,
        pink: i % 2 === 0
      })
    }
  }

  Component {
    id: heartFactory
    Text {
      id: heart
      property real drift: 0
      property bool pink: true
      property real p: 0
      z: 4
      textFormat: Text.PlainText
      text: "\u2665"
      color: pink ? "#ff6b9d" : win.accentColor
      font.pixelSize: 13 + (pink ? 2 : 0)
      font.bold: true
      opacity: p < 0.2 ? p * 5 : 1 - (p - 0.2) / 0.8
      scale: 0.75 + 0.35 * Math.sin(p * Math.PI)
      transform: Translate { x: heart.drift * heart.p; y: -42 * heart.p }
      NumberAnimation on p { from: 0; to: 1; duration: Style.duration(950); easing.type: Easing.OutCubic; onFinished: heart.destroy() }
    }
  }

  // zZ while napping
  Text {
    visible: win.act === "sleep"
    textFormat: Text.PlainText
    text: "z Z"
    x: win.fx + 18 * win.facing - (win.facing < 0 ? width : 0)
    y: win.rigY - 14 - 6 * Math.sin(win.t * 1.5)
    opacity: 0.55 + 0.35 * Math.sin(win.t * 1.5)
    color: win.accentColor
    font.pixelSize: 15
    font.bold: true
    font.italic: true
  }

  // the part of the surface that takes input
  Item {
    id: hit
    x: win.fx - 34
    y: win.rigY - 2
    width: 68
    height: (win.seated ? body.hipY + 10 : body.feetY + 6)

    MouseArea {
      id: mouse
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      hoverEnabled: true
      cursorShape: pressed && win.act === "drag" ? Qt.ClosedHandCursor : Qt.OpenHandCursor
      property real gdx: 0; property real gdy: 0
      property real px: 0; property real py: 0
      property real lx: 0; property real ly: 0; property real lt: 0
      property real velX: 0; property real velY: 0
      property bool moved: false

      function scenePos(m) { return mouse.mapToItem(null, m.x, m.y) }

      onEntered: {
        win.lastTouchAt = win.t
        if (win.cursorX >= 0) win.facing = win.cursorX >= win.fx ? 1 : -1
        if (win.idleIsh && win.t - win.lastHoverAt > (win.character === "momo" ? 2.5 : 4.5)) {
          win.lastHoverAt = win.t
          win.amused = true; amusedTimer.restart()
          win.spawnHearts(win.character === "momo" ? 5 : 3, true)
          if (win.sayLeft <= 0) win.speak(win.pickOne("roam.hover", 3), 2.5, true)
        }
      }

      onPressed: function(m) {
        win.lastTouchAt = win.t
        win.climbPlat = null
        win.queuedSign = ""
        if (win.act === "sign") win.signText = ""
        if (win.act === "peek") win.unpeek(true)
        if (m.button === Qt.RightButton) {
          win.amused = true; amusedTimer.restart()
          win.spawnHearts(5, true)
          win.speak(win.pickOne("roam.laugh", 3), 2.5, true)
          if (win.nyx) win.nyx.reportLaugh()
          return
        }
        var p = scenePos(m)
        gdx = p.x - win.fx; gdy = p.y - win.fy
        px = p.x; py = p.y; lx = p.x; ly = p.y; lt = Date.now()
        velX = 0; velY = 0; moved = false
      }
      onPositionChanged: function(m) {
        if (!(m.buttons & Qt.LeftButton)) return
        var p = scenePos(m)
        if (!moved && Math.hypot(p.x - px, p.y - py) > 6) {
          moved = true
          win.plat = null
          win.setAct("drag")
          win.speak(win.pickOne("roam.grab", 4), 2.5, true)
        }
        if (!moved) return
        var now = Date.now(), dt = Math.max(1, now - lt)
        velX = velX * 0.5 + 0.5 * (p.x - lx) / dt * 1000
        velY = velY * 0.5 + 0.5 * (p.y - ly) / dt * 1000
        lx = p.x; ly = p.y; lt = now
        win.fx = Math.max(win.floor.x1, Math.min(win.floor.x2, p.x - gdx))
        win.fy = Math.max(body.feetY * 0.5, Math.min(win.floor.y, p.y - gdy))
        if (Math.abs(velX) > 40) win.facing = velX > 0 ? 1 : -1
      }
      onReleased: function(m) {
        if (m.button !== Qt.LeftButton) return
        if (moved) {
          win.vx = Math.max(-1600, Math.min(1600, velX * 0.7))
          win.vy = Math.max(-1400, Math.min(1400, velY * 0.6))
          win.startFall()
          win.thrown = true
          if (Math.hypot(velX, velY) > 1100) win.speak(win.pickOne("roam.throw", 5), 1.8, true)
        } else {
          win.lastTouchAt = win.t
          if (win.cursorX >= 0) win.facing = win.cursorX >= win.fx ? 1 : -1
          if (win.nyx) win.nyx.pickLine()
          win.speak(win.nyx ? win.nyx.randomLineFor(win.character) : "", 4, true)
          win.amused = true; amusedTimer.restart(); win.spawnHearts(win.character === "momo" ? 6 : 4, true)
          if (win.act !== "sleep") win.setAct(Math.random() < 0.8 ? "tease" : "wave", 2.8)
          else { win.wasSleeping = false; win.setAct("look", 2) }
        }
      }
      onDoubleClicked: function(m) {
        if (m.button === Qt.LeftButton && win.nyx) win.nyx.setRoam(false)
      }
    }
  }

  // overhead reminder sign board held up in "sign" pose
  Rectangle {
    id: signBoard
    visible: win.act === "sign" && win.signText !== ""
    readonly property real maxW: 240
    width: Math.max(96, Math.min(maxW, signMeasure.width + 26))
    height: signLabel.implicitHeight + 18
    TextMetrics { id: signMeasure; text: win.signText; font: signLabel.font }
    x: Math.max(win.reserved[0] + 8, Math.min(win.sw - width - 8, win.fx - width / 2))
    y: Math.max(8, win.rigY - height + 4)
    z: 5
    radius: 8
    color: win.isCasse ? "#fff6f0" : (win.character === "momo" ? "#fff2f8" : (win.character === "lilith" ? "#211218" : "#151c17"))
    border.width: 2
    border.color: win.accentColor
    rotation: 2 * Math.sin(win.t * 3.5)
    Text {
      id: signLabel
      anchors.centerIn: parent
      width: signBoard.width - 20
      horizontalAlignment: Text.AlignHCenter
      textFormat: Text.PlainText
      wrapMode: Text.WordWrap
      text: win.signText
      color: (win.isCasse || win.character === "momo") ? "#3b1d11" : "#f4f0f6"
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
      font.bold: true
    }
  }

  // speech bubble
  Rectangle {
    id: bubble
    visible: win.say !== ""
    readonly property real maxW: 230
    width: Math.min(maxW, measure.width + 22)
    height: sayText.implicitHeight + 14
    TextMetrics { id: measure; text: win.say; font: sayText.font }
    x: Math.max(win.reserved[0] + 8, Math.min(win.sw - width - 8, win.fx - width / 2))
    readonly property real stackBelowY: {
      if (!win.nyx || !win.nyx.pair) return 0
      var all = win.nyx.activeRoamers()
      var topY = 1e9
      var found = false
      for (var i = 0; i < all.length; i++) {
        var o = all[i]
        if (!o || o === win || o.roamIndex >= win.roamIndex || o.say === "") continue
        if (Math.abs(o.fx - win.fx) < (width + o.bubbleW) / 2 + 8) {
          found = true
          if (o.bubbleY < topY) topY = o.bubbleY
        }
      }
      return found ? topY : 0
    }
    y: {
      var baseY = (signBoard.visible ? signBoard.y : win.rigY) - height - 6
      if (stackBelowY > 0) baseY = Math.min(baseY, stackBelowY - height - 6)
      return Math.max(8, baseY)
    }
    radius: 10
    color: Commons.Color.popups.background
    border.width: 1
    border.color: Qt.rgba(Commons.Color.popups.border.r, Commons.Color.popups.border.g, Commons.Color.popups.border.b, 0.6)
    Text {
      id: sayText
      anchors.centerIn: parent
      width: bubble.width - 20
      horizontalAlignment: Text.AlignHCenter
      textFormat: Text.PlainText
      wrapMode: Text.WordWrap
      text: win.say
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }
}
