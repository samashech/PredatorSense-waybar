import QtQuick

// Draws the full rigged paper-doll body for either Nyx ("nyx") or Casse ("casse").
// Uses smooth, sculpted anatomical curves (curvy hips, tapered thighs & calves,
// contoured waist/bust, and tapered arms/hands) and balanced head-to-body proportions.
//
// Standing, her feet touch y = 151; sitting, her hips are at y = 88.
Item {
  id: body
  width: 64
  height: 156

  property string character: "nyx" // "nyx" or "casse"
  property string mood: "smug"
  property real lid: 1
  property real gaze: 0            // -1..1 screen-space gaze
  property int cpuTemp: 0
  property int fanRpm: 0
  readonly property real wind: fanRpm >= 3000 ? Math.min(1, (fanRpm - 3000) / 2500) : 0
  property string pose: "stand"    // stand look walk sit floorsit sleep sitsleep dance wave hot drag jump land
  property real phase: 0           // walk cycle
  property real t: 0               // running clock for idle motion
  property int facing: 1
  property real squashY: 1         // impact squash (1 = none), about the feet
  property real stretch: 1         // falling stretch

  readonly property real feetY: 151
  readonly property real hipY: 88
  readonly property bool isCasse: character === "casse"

  onCharacterChanged: {
    backHair.requestPaint()
    tailCanvas.requestPaint()
    torso.requestPaint()
    earsCanvas.requestPaint()
  }

  readonly property var a: angles(pose, phase, t)

  function angles(pose, phase, t) {
    var s = Math.sin(phase), c = Math.cos(phase)
    var br = Math.sin(t * 2.2)
    var r = { lt: -2, lk: 0, rt: 2, rk: 0, la: -7, le: 10, ra: 7, re: -10, dy: 0, dx: 0, tilt: 0 }
    switch (pose) {
    case "walk":
      r.lt = 28 * s; r.rt = -28 * s
      r.lk = 6 + 45 * Math.max(0, c); r.rk = 6 + 45 * Math.max(0, -c)
      r.la = -24 * s; r.ra = 24 * s; r.le = 16; r.re = 16
      r.dy = 62 * (1 - Math.cos(28 * Math.abs(s) * Math.PI / 180))
      r.tilt = 2 * s
      break
    case "look":
      r.dy = br * 0.6; r.tilt = 9 * Math.sin(t * 0.9)
      r.la = -7 + br * 1.5; r.ra = 7 - br * 1.5
      break
    case "sit":
    case "sitsleep":
      r.lt = 84; r.rt = 78
      r.lk = 80 + 16 * Math.sin(t * 3); r.rk = 80 + 16 * Math.sin(t * 3 + 2.2)
      r.la = -22; r.le = 14; r.ra = 22; r.re = -14
      if (pose === "sitsleep") { r.lk = 84; r.rk = 78; r.tilt = 13 + br; r.la = -12; r.ra = 12 }
      break
    case "floorsit":
      r.lt = 88; r.rt = 86; r.lk = 0; r.rk = 4 + 4 * Math.sin(t * 2.4)
      r.la = -34; r.le = -10; r.ra = 34; r.re = 10
      r.tilt = 4 * Math.sin(t * 0.8)
      break
    case "crosssit":
      r.lt = 74; r.rt = 74; r.lk = -58; r.rk = -58
      r.la = -26; r.le = 22; r.ra = 26; r.re = -22
      r.tilt = 3 * Math.sin(t * 1.1)
      break
    case "kicklie":
      var kk = Math.sin(t * 5.2)
      r.lt = 78 + 18 * kk; r.rt = 78 - 18 * kk
      r.lk = 18 + 26 * Math.max(0, kk); r.rk = 18 + 26 * Math.max(0, -kk)
      r.la = -46; r.le = 12; r.ra = 46; r.re = -12
      r.tilt = -11 + 2 * br; r.dy = 4
      break
    case "stretch":
      var st = Math.sin(t * 2.6)
      r.lt = -3; r.rt = 3; r.lk = 0; r.rk = 0
      r.la = -158 - 6 * st; r.ra = 158 + 6 * st; r.le = -10; r.re = 10
      r.tilt = -6 * st; r.dy = -1.5 * Math.abs(st)
      break
    case "yawn":
      r.lt = -2; r.rt = 2; r.lk = 0; r.rk = 0
      r.la = -135; r.ra = 135; r.le = -42; r.re = 42
      r.tilt = 10 + 3 * br; r.dy = 0.8 * br
      break
    case "pointclock":
      r.lt = -3; r.rt = 3; r.lk = 0; r.rk = 0
      r.la = -148; r.le = -6; r.ra = 14; r.re = -18
      r.tilt = -7 + 2 * br; r.dy = 0.5 * br
      break
    case "tired":
      r.lt = -4; r.rt = 4; r.lk = 12; r.rk = 12
      r.la = -4 + 2 * br; r.le = 8; r.ra = 4 - 2 * br; r.re = -8
      r.tilt = 14 + 2 * br; r.dy = 3 + 0.8 * Math.abs(br)
      break
    case "peek":
      r.lt = -6; r.rt = 6; r.lk = 14; r.rk = 14
      r.la = -28; r.le = 35; r.ra = 28; r.re = -35
      r.tilt = 22 + 2.5 * br; r.dx = 14; r.dy = 4
      break
    case "climb":
      r.lt = 34 + 26 * s; r.rt = 34 - 26 * s
      r.lk = 44 + 20 * Math.max(0, c); r.rk = 44 + 20 * Math.max(0, -c)
      r.la = -138 + 30 * s; r.ra = 138 + 30 * s
      r.le = 26; r.re = -26
      r.dy = 2 * Math.sin(phase * 2)
      r.tilt = -4 + 3 * s
      break
    case "sweep":
      var sw = Math.sin(t * 9)
      r.lt = -6 + 6 * sw; r.rt = 6 + 6 * sw
      r.lk = 8; r.rk = 8
      r.la = -38 + 20 * sw; r.le = 40
      r.ra = 32 + 20 * sw; r.re = -40
      r.tilt = 6 * sw; r.dx = 3 * sw; r.dy = Math.abs(sw) * 1.5
      break
    case "sleep":
      r.lt = 88; r.rt = 86; r.lk = 2; r.rk = 6
      r.la = -14; r.ra = 14; r.le = 0; r.re = 0
      r.tilt = 15 + br * 1.2; r.dy = 2
      break
    case "dance":
      var d = Math.sin(t * 7)
      r.lt = -4 + 12 * d; r.rt = 4 + 12 * d
      r.lk = 14 * Math.max(0, d); r.rk = 14 * Math.max(0, -d)
      r.la = -140 + 22 * d; r.ra = 140 + 22 * d; r.le = 30 * d; r.re = 30 * d
      r.dy = 3 * Math.abs(Math.sin(t * 7)); r.dx = 3 * d; r.tilt = 7 * d
      break
    case "wave":
      r.dy = br * 0.5
      r.ra = 152; r.re = -12 - 28 * Math.sin(t * 12)
      r.tilt = -5
      break
    case "highfive":
      var hf2 = Math.sin(t * 8)
      r.lt = -4; r.rt = 4; r.lk = 0; r.rk = 0
      r.ra = 148 + 8 * hf2; r.re = -18
      r.la = -18; r.le = 16
      r.tilt = -6; r.dx = 4
      break
    case "sign":
      var sg = Math.sin(t * 3.5)
      r.lt = -4; r.rt = 4; r.lk = 0; r.rk = 0
      r.la = -164 + 4 * sg; r.ra = 164 - 4 * sg
      r.le = -12; r.re = 12
      r.tilt = 2 * sg; r.dy = 0.6 * Math.abs(sg)
      break
    case "hot":
      var hf = (body.cpuTemp >= 90 || body.fanRpm >= 3500) ? 21 : 14
      r.dy = br * 0.5
      r.ra = 135; r.re = -(55 + 22 * Math.sin(t * hf))
      r.la = -28; r.le = 36; r.tilt = -6
      break
    case "tease":
      var ts = Math.sin(t * 2.8)
      r.lt = -6 + 4 * ts; r.rt = 6 + 4 * ts
      r.lk = 14 * Math.max(0, ts); r.rk = 14 * Math.max(0, -ts)
      r.la = -136; r.le = -46
      r.ra = 36; r.re = -76
      r.dx = 3.2 * ts; r.tilt = 8 * ts - 4; r.dy = 1.2 * Math.abs(ts)
      break
    case "kiss":
      // lean in, arms up around her partner, back foot popped
      var kb = Math.sin(t * 3.2)
      r.lt = 4; r.lk = 2; r.rt = -8; r.rk = 64 + 10 * kb
      r.la = 118 + 5 * kb; r.le = -38; r.ra = 106 - 5 * kb; r.re = -40
      r.tilt = 10 + 1.5 * kb; r.dx = 3; r.dy = 0.6 * Math.abs(kb)
      break
    case "spank":
      var sp = Math.sin(t * 11)
      r.lt = -6; r.rt = 8; r.lk = 6; r.rk = 10
      r.la = -18; r.le = 24
      r.ra = 68 + 30 * sp; r.re = -22
      r.tilt = 7 + 4 * sp; r.dx = 2 * sp
      break
    case "bent":
      var jg = Math.sin(t * 11)
      r.lt = -12; r.rt = 12; r.lk = 18; r.rk = 18
      r.la = -28; r.le = 36; r.ra = 28; r.re = -36
      r.tilt = 28 + 3 * jg; r.dy = 7 + 1.5 * Math.abs(jg); r.dx = -2 * jg
      break
    case "drag":
      var k = Math.sin(t * 6), k2 = Math.sin(t * 6 + 1.3)
      r.lt = -6 + 12 * k; r.rt = 6 + 12 * k2
      r.lk = 14 + 18 * Math.max(0, k); r.rk = 14 + 18 * Math.max(0, k2)
      r.la = -168; r.ra = 168; r.le = 0; r.re = 0
      r.tilt = 4 * Math.sin(t * 3)
      break
    case "jump":
      r.lt = 32; r.lk = 64; r.rt = -10; r.rk = 42
      r.la = -105; r.ra = 105; r.le = 20; r.re = -20
      break
    case "splat":
      r.lt = -1; r.rt = 1; r.lk = 4; r.rk = 10
      r.la = -168; r.ra = 168; r.le = 0; r.re = 0
      break
    case "dizzy":
      var w = Math.sin(t * 5)
      r.lt = -6; r.rt = 6; r.lk = 12; r.rk = 12
      r.la = -45 + 15 * w; r.ra = 45 + 15 * w; r.le = 20; r.re = -20
      r.tilt = 11 * w; r.dx = 3 * w; r.dy = 4
      break
    case "land":
      r.lt = 22; r.lk = 44; r.rt = -22; r.rk = 44
      r.la = -40; r.ra = 40
      r.dy = 9
      break
    default:
      r.dy = br * 0.6
      r.la = -7 + br * 1.5; r.ra = 7 - br * 1.5
    }
    if (body.wind > 0) r.tilt += body.wind * 3.5 * Math.sin(t * 9)
    return r
  }

  transform: [
    Scale { origin.x: body.width / 2; xScale: body.facing },
    Scale {
      origin.x: body.width / 2; origin.y: body.feetY
      yScale: body.squashY * body.stretch
      xScale: (1 + (1 - body.squashY) * 0.9) / Math.sqrt(body.stretch)
    }
  ]

  Item {
    id: rig
    x: body.a.dx
    y: body.a.dy
    width: body.width
    height: body.height

    // ---- Back hair layer (Nyx black, Vesper silver, Momo twin-tails, Sera high ponytail, Roxy split-dye)
    Canvas {
      id: backHair
      visible: body.character !== "casse" && body.character !== "lilith"
      x: 3; y: 20
      width: 58; height: 76
      transformOrigin: Item.Top
      rotation: body.a.tilt * 0.65 + body.wind * (8 + 5 * Math.sin(body.t * 11))
                + (body.character === "sera" ? 4 * Math.sin(body.t * 3.6) : 0)
      onPaint: {
        var c = getContext("2d")
        c.reset()
        c.lineCap = "round"; c.lineJoin = "round"
        var ch = body.character
        if (ch === "momo") {
          // pastel-pink twin-tails cascading beside shoulders
          var mg = c.createLinearGradient(0, 0, 58, 76)
          mg.addColorStop(0, "#ffc2e2"); mg.addColorStop(1, "#d94b96")
          c.fillStyle = mg; c.strokeStyle = "#9c3068"; c.lineWidth = 1.2
          c.beginPath()
          c.moveTo(10, 10); c.bezierCurveTo(2, 26, 1, 50, 6, 68); c.bezierCurveTo(12, 66, 16, 48, 16, 22); c.closePath()
          c.fill(); c.stroke()
          c.beginPath()
          c.moveTo(48, 10); c.bezierCurveTo(56, 26, 57, 50, 52, 68); c.bezierCurveTo(46, 66, 42, 48, 42, 22); c.closePath()
          c.fill(); c.stroke()
          return
        }
        if (ch === "sera") {
          // high wavy ponytail sweeping off to the side
          var sg = c.createLinearGradient(24, 0, 56, 56)
          sg.addColorStop(0, "#dca058"); sg.addColorStop(1, "#7d4816")
          c.fillStyle = sg; c.strokeStyle = "#4d2b0a"; c.lineWidth = 1.2
          c.beginPath()
          c.moveTo(32, 4); c.bezierCurveTo(48, 2, 56, 18, 52, 36); c.bezierCurveTo(56, 46, 50, 56, 44, 58)
          c.bezierCurveTo(42, 46, 43, 30, 36, 18); c.closePath()
          c.fill(); c.stroke()
          return
        }
        if (ch === "roxy") {
          // split-dye neon-pink & black shoulder locks
          c.fillStyle = "#ff2ea6"
          c.beginPath()
          c.moveTo(14, 8); c.bezierCurveTo(4, 20, 4, 42, 10, 54); c.lineTo(29, 50); c.lineTo(29, 8); c.closePath()
          c.fill()
          c.fillStyle = "#1a171f"
          c.beginPath()
          c.moveTo(44, 8); c.bezierCurveTo(54, 20, 54, 42, 48, 54); c.lineTo(29, 50); c.lineTo(29, 8); c.closePath()
          c.fill()
          return
        }
        c.beginPath()
        c.moveTo(14, 8)
        c.bezierCurveTo(6, 20, 5, 38, 7, 54)
        c.bezierCurveTo(8, 65, 12, 71, 17, 73)
        c.bezierCurveTo(26, 70, 36, 70, 44, 73)
        c.bezierCurveTo(51, 68, 45, 56, 49, 44)
        c.bezierCurveTo(53, 32, 51, 20, 44, 8)
        c.closePath()
        if (ch === "vesper") {
          c.strokeStyle = "rgba(200,75,255,0.55)"; c.lineWidth = 1.6; c.stroke()
          var vg = c.createLinearGradient(0, 0, 58, 76)
          vg.addColorStop(0, "#f0f2f8"); vg.addColorStop(0.55, "#c6cad9"); vg.addColorStop(1, "#8a90a6")
          c.fillStyle = vg; c.fill()
        } else {
          c.strokeStyle = "rgba(115,215,88,0.45)"; c.lineWidth = 1.6; c.stroke()
          var g = c.createLinearGradient(0, 0, 58, 76)
          g.addColorStop(0, "#1e2420"); g.addColorStop(0.5, "#131715"); g.addColorStop(1, "#0b0e0c")
          c.fillStyle = g; c.fill()
        }
      }
    }

    // ---- Swaying succubus tail (Vesper) or fluffy bunny/cat tail (Momo)
    Canvas {
      id: tailCanvas
      visible: body.character === "vesper" || body.character === "momo"
      x: -10; y: 74
      width: 34; height: 42
      transformOrigin: Item.TopRight
      rotation: body.character === "vesper" ? 14 * Math.sin(body.t * 3.0) : 10 * Math.sin(body.t * 5.2)
      onPaint: {
        var c = getContext("2d")
        c.reset()
        c.lineCap = "round"; c.lineJoin = "round"
        if (body.character === "vesper") {
          c.strokeStyle = "#1b1424"; c.lineWidth = 2.6
          c.beginPath()
          c.moveTo(31, 8); c.bezierCurveTo(18, 2, 8, 14, 12, 26); c.quadraticCurveTo(15, 33, 8, 36)
          c.stroke()
          // spade tail tip
          c.fillStyle = "#c84bff"; c.strokeStyle = "#16101f"; c.lineWidth = 0.9
          c.beginPath()
          c.moveTo(4, 34); c.lineTo(10, 31); c.lineTo(11, 38); c.lineTo(6, 40); c.closePath()
          c.fill(); c.stroke()
        } else if (body.character === "momo") {
          // cute fluffy bunny/cat puff tail
          c.fillStyle = "#fff5fa"; c.strokeStyle = "#ff7ec0"; c.lineWidth = 1.1
          c.beginPath(); c.arc(26, 12, 5.2, 0, Math.PI * 2); c.fill(); c.stroke()
        }
      }
    }

    // ---- sculpted legs sit behind the pelvis seam
    Leg { x: (body.isCasse ? 24 : 25) - 6; y: body.hipY - 2; rotation: -body.a.lt; knee: body.a.lk; isLeft: true; isCasse: body.isCasse; character: body.character }
    Leg { x: (body.isCasse ? 40 : 39) - 6; y: body.hipY - 2; rotation: -body.a.rt; knee: body.a.rk; isLeft: false; isCasse: body.isCasse; character: body.character }

    // ---- sculpted arms (behind torso shoulder cap so shoulder seams blend cleanly!)
    Arm {
      x: 16.5 - 4.5; y: 54
      rotation: -body.a.la; elbow: -body.a.le
      isLeft: true
      isCasse: body.isCasse
      character: body.character
      flame: body.character === "nyx" && (body.mood === "hot" || body.pose === "dance" || body.cpuTemp >= 90)
      flameScale: body.cpuTemp >= 90 ? 1.45 + 0.15 * Math.sin(body.t * 10) : 1.0
    }
    Arm {
      x: 47.5 - 4.5; y: 54
      rotation: -body.a.ra; elbow: -body.a.re
      isLeft: false
      isCasse: body.isCasse
      character: body.character
      flame: body.character === "nyx" && (body.mood === "hot" || body.pose === "wave" || body.pose === "dance" || body.cpuTemp >= 90)
      flameScale: body.cpuTemp >= 90 ? 1.45 + 0.15 * Math.sin(body.t * 10 + 1.2) : 1.0
      handFan: body.isCasse && (body.pose === "hot" || body.mood === "hot" || body.cpuTemp >= 90)
    }

    // ---- sculpted hourglass torso (Nyx's string bikini OR Casse's push-up bra & high-waisted yoga pants)
    Canvas {
      id: torso
      x: 8; y: 50
      width: 48; height: 45
      onPaint: {
        var c = getContext("2d")
        c.reset()
        c.lineCap = "round"; c.lineJoin = "round"

        function hourglassPath() {
          c.beginPath()
          c.moveTo(15, 1)
          c.lineTo(25, 1)
          c.lineTo(26, 3.5)
          c.quadraticCurveTo(33.5, 4.5, 36, 8.5)
          c.bezierCurveTo(34.5, 15, 31, 21, 27.5, 27.5) // bust to narrow wasp waist
          c.bezierCurveTo(31.5, 32, 33.5, 36.5, 32.5, 40.5) // curvy hip flare
          c.quadraticCurveTo(26, 43, 20, 43.5)
          c.quadraticCurveTo(14, 43, 7.5, 40.5)
          c.bezierCurveTo(6.5, 36.5, 8.5, 32, 12.5, 27.5)
          c.bezierCurveTo(9, 21, 5.5, 15, 4, 8.5)
          c.quadraticCurveTo(6.5, 4.5, 14, 3.5)
          c.closePath()
        }

        function casseBodyPath() {
          c.beginPath()
          c.moveTo(19, 1)
          c.lineTo(29, 1)
          c.lineTo(30, 3.5)
          c.quadraticCurveTo(37.5, 4.5, 40, 8.5)
          c.bezierCurveTo(42.8, 13.8, 42.8, 19.6, 36.2, 22.5) // fuller, wider bust
          c.quadraticCurveTo(32.5, 24.6, 31.5, 27.6)           // narrow waist
          c.bezierCurveTo(38.5, 30.2, 44.5, 35.8, 42.8, 41.2) // wide, curvy hips & ass
          c.bezierCurveTo(40.5, 43.8, 32.0, 44.5, 24, 44.2)
          c.bezierCurveTo(16.0, 44.5, 7.5, 43.8, 5.2, 41.2)
          c.bezierCurveTo(3.5, 35.8, 9.5, 30.2, 16.5, 27.6)
          c.quadraticCurveTo(15.5, 24.6, 11.8, 22.5)
          c.bezierCurveTo(5.2, 19.6, 5.2, 13.8, 8, 8.5)
          c.quadraticCurveTo(10.5, 4.5, 18, 3.5)
          c.closePath()
        }

        if (body.isCasse) {
          c.save()
          casseBodyPath()

          // warm peachy skin across upper chest, bust & midriff
          var csk = c.createLinearGradient(8, 0, 40, 34)
          csk.addColorStop(0, "#f7d0bc")
          csk.addColorStop(0.55, "#f0be9f")
          csk.addColorStop(1, "#e2ad90")
          c.fillStyle = csk
          c.fill()
          c.clip()

          // collarbone & generous cleavage / bust-top shading
          c.strokeStyle = "rgba(155,95,75,0.45)"; c.lineWidth = 0.85
          c.beginPath()
          c.moveTo(14.5, 6.2); c.quadraticCurveTo(19, 7.2, 22.5, 5.5)
          c.moveTo(33.5, 6.2); c.quadraticCurveTo(29, 7.2, 25.5, 5.5)
          c.stroke()

          // fuller bust cleavage & rounded upper-breast curves above bra cups
          c.fillStyle = "rgba(185,112,88,0.22)"
          c.beginPath()
          c.ellipse(16.5, 14.2, 6.8, 4.8, -0.15, 0, Math.PI * 2)
          c.ellipse(31.5, 14.2, 6.8, 4.8, 0.15, 0, Math.PI * 2)
          c.fill()
          c.strokeStyle = "rgba(145,82,62,0.58)"; c.lineWidth = 1.0
          c.beginPath()
          c.moveTo(24, 13.0); c.lineTo(24, 19.8)
          c.moveTo(11.0, 14.2); c.quadraticCurveTo(18.5, 11.2, 23.6, 16.8)
          c.moveTo(37.0, 14.2); c.quadraticCurveTo(29.5, 11.2, 24.4, 16.8)
          c.stroke()

          // pendant chain & charm resting above cleavage
          c.strokeStyle = "rgba(70,58,52,0.75)"; c.lineWidth = 0.8
          c.beginPath(); c.moveTo(19.5, 2); c.quadraticCurveTo(24, 9.8, 28.5, 2); c.stroke()
          c.fillStyle = "#ece8e2"
          c.beginPath(); c.ellipse(23.2, 8.2, 1.5, 2.0); c.fill()

          // cute navel dot at waist
          c.fillStyle = "rgba(155,95,75,0.45)"
          c.beginPath(); c.ellipse(24, 27.6, 0.8, 1.0, 0, 0, Math.PI * 2); c.fill()

          // low-cut push-up plunge bra (rich burgundy/wine showing off her bust)
          c.strokeStyle = "#4d1425"; c.lineWidth = 1.4
          c.beginPath()
          c.moveTo(14.5, 4.0); c.lineTo(13.2, 14.0)
          c.moveTo(33.5, 4.0); c.lineTo(34.8, 14.0)
          c.stroke()

          var bg2 = c.createLinearGradient(8, 13, 40, 23)
          bg2.addColorStop(0, "#7c2540")
          bg2.addColorStop(0.55, "#59182c")
          bg2.addColorStop(1, "#3b0e1c")
          c.fillStyle = bg2
          // left plunge cup
          c.beginPath()
          c.moveTo(7.0, 15.2)
          c.quadraticCurveTo(13.0, 12.2, 18.8, 14.8)
          c.quadraticCurveTo(22.2, 17.2, 23.8, 20.6)
          c.quadraticCurveTo(16.0, 23.2, 8.0, 20.8)
          c.closePath()
          c.fill()
          // right plunge cup
          c.beginPath()
          c.moveTo(41.0, 15.2)
          c.quadraticCurveTo(35.0, 12.2, 29.2, 14.8)
          c.quadraticCurveTo(25.8, 17.2, 24.2, 20.6)
          c.quadraticCurveTo(32.0, 23.2, 40.0, 20.8)
          c.closePath()
          c.fill()

          // delicate rose-wine top lace trim & underwire contour
          c.strokeStyle = "#a64462"; c.lineWidth = 0.9
          c.beginPath()
          c.moveTo(7.4, 15.2); c.quadraticCurveTo(13.0, 12.4, 18.8, 14.8); c.quadraticCurveTo(22.0, 17.0, 23.6, 20.2)
          c.moveTo(40.6, 15.2); c.quadraticCurveTo(35.0, 12.4, 29.2, 14.8); c.quadraticCurveTo(26.0, 17.0, 24.4, 20.2)
          c.stroke()
          c.strokeStyle = "#2b0913"; c.lineWidth = 1.0
          c.beginPath()
          c.moveTo(8.2, 20.8); c.quadraticCurveTo(16.0, 23.2, 24.0, 20.8); c.quadraticCurveTo(32.0, 23.2, 39.8, 20.8)
          c.stroke()
          c.fillStyle = "#c95d7d"
          c.beginPath(); c.arc(24, 20.5, 1.1, 0, Math.PI * 2); c.fill()

          // sleek matte-black high-waisted yoga pants (sculpting wide hips & bigger ass)
          var yg = c.createLinearGradient(4, 29, 44, 45)
          yg.addColorStop(0, "#2d3036")
          yg.addColorStop(0.5, "#1d1f24")
          yg.addColorStop(1, "#121417")
          c.fillStyle = yg
          c.beginPath()
          c.moveTo(4, 28.8)
          c.quadraticCurveTo(24, 31.8, 44, 28.8)
          c.lineTo(46, 45)
          c.lineTo(2, 45)
          c.closePath()
          c.fill()

          // wide contoured yoga waistband & hip/glute curve highlights
          c.fillStyle = "#25282e"
          c.beginPath()
          c.moveTo(4, 28.8); c.quadraticCurveTo(24, 31.8, 44, 28.8)
          c.lineTo(44, 32.8); c.quadraticCurveTo(24, 35.8, 4, 32.8)
          c.closePath(); c.fill()

          c.strokeStyle = "rgba(255,255,255,0.10)"; c.lineWidth = 1.0
          c.beginPath()
          c.moveTo(7.5, 35.0); c.bezierCurveTo(6.2, 38.5, 7.8, 42.0, 12.0, 43.2)
          c.moveTo(40.5, 35.0); c.bezierCurveTo(41.8, 38.5, 40.2, 42.0, 36.0, 43.2)
          c.stroke()
          c.strokeStyle = "#0e1012"; c.lineWidth = 0.95
          c.beginPath()
          c.moveTo(4, 28.8); c.quadraticCurveTo(24, 31.8, 44, 28.8)
          c.moveTo(4, 32.8); c.quadraticCurveTo(24, 35.8, 44, 32.8)
          c.moveTo(24, 34.4); c.lineTo(24, 44.2)
          c.stroke()
          c.restore()

          casseBodyPath()
          c.strokeStyle = "#181a1c"; c.lineWidth = 1.0
          c.stroke()
        } else {
          var ch = body.character
          var skinPalette = {
            vesper: ["#f3ebf7", "#e6d8ee", "#d3bfe0", "rgba(110,85,125,0.44)"],
            momo:   ["#fce8e1", "#f3d4ca", "#e4b9ac", "rgba(145,88,78,0.42)"],
            sera:   ["#eaa87e", "#de9466", "#c67848", "rgba(128,65,35,0.45)"],
            roxy:   ["#f0dfd8", "#e3c8be", "#d1ada0", "rgba(115,82,76,0.42)"],
            lilith: ["#f5e6de", "#ead2c6", "#d8b7a8", "rgba(130,82,72,0.44)"],
            nyx:    ["#f4eee4", "#e9decb", "#d8c8b4", "rgba(115,98,84,0.42)"]
          }
          var sp = skinPalette[ch] || skinPalette.nyx

          c.save()
          c.translate(4, 0)
          c.save()
          hourglassPath()
          var sk = c.createLinearGradient(6, 0, 34, 44)
          sk.addColorStop(0, sp[0])
          sk.addColorStop(0.55, sp[1])
          sk.addColorStop(1, sp[2])
          c.fillStyle = sk
          c.fill()
          c.clip()

          // subtle collarbone, bustline & navel shading
          c.strokeStyle = sp[3]; c.lineWidth = 0.85
          c.beginPath()
          c.moveTo(10.5, 6.2); c.quadraticCurveTo(15, 7.2, 18.5, 5.5)
          c.moveTo(29.5, 6.2); c.quadraticCurveTo(25, 7.2, 21.5, 5.5)
          c.moveTo(20, 13.0); c.lineTo(20, 18.4)
          c.stroke()
          c.fillStyle = sp[3]
          c.beginPath(); c.ellipse(20, 29.2, 0.8, 1.1, 0, 0, Math.PI * 2); c.fill()

          if (ch === "vesper") {
            // Vesper: black strappy bralette + harness + violet-trimmed micro-skirt
            c.strokeStyle = "#181020"; c.lineWidth = 1.4
            c.beginPath()
            c.moveTo(15.5, 0.8); c.lineTo(13.0, 12.2)
            c.moveTo(24.5, 0.8); c.lineTo(27.0, 12.2)
            c.moveTo(13.0, 12.2); c.lineTo(20.0, 7.2); c.lineTo(27.0, 12.2)
            c.moveTo(20.0, 7.2); c.lineTo(20.0, 20.5)
            c.moveTo(9.0, 23.8); c.quadraticCurveTo(20.0, 25.5, 31.0, 23.8)
            c.stroke()
            c.fillStyle = "#c84bff"
            c.beginPath(); c.arc(20.0, 7.2, 1.4, 0, Math.PI * 2); c.fill()

            var vbg = c.createLinearGradient(8, 12, 32, 21)
            vbg.addColorStop(0, "#241432"); vbg.addColorStop(1, "#120a1a")
            c.fillStyle = vbg
            c.beginPath()
            c.moveTo(7.5, 19.6); c.quadraticCurveTo(10.5, 11.8, 14.5, 11.8)
            c.quadraticCurveTo(18.5, 14.5, 19.6, 19.8); c.closePath(); c.fill()
            c.beginPath()
            c.moveTo(32.5, 19.6); c.quadraticCurveTo(29.5, 11.8, 25.5, 11.8)
            c.quadraticCurveTo(21.5, 14.5, 20.4, 19.8); c.closePath(); c.fill()
            c.strokeStyle = "#c84bff"; c.lineWidth = 0.9
            c.beginPath()
            c.moveTo(8.0, 19.6); c.quadraticCurveTo(14.0, 21.0, 20.0, 19.8)
            c.quadraticCurveTo(26.0, 21.0, 32.0, 19.6); c.stroke()

            // black & violet-laced micro-skirt
            c.fillStyle = "#160e20"
            c.beginPath()
            c.moveTo(6.0, 31.8); c.quadraticCurveTo(20.0, 34.4, 34.0, 31.8)
            c.lineTo(36.0, 44.0); c.lineTo(4.0, 44.0); c.closePath(); c.fill()
            c.strokeStyle = "#c84bff"; c.lineWidth = 1.0
            c.beginPath()
            c.moveTo(6.0, 31.8); c.quadraticCurveTo(20.0, 34.4, 34.0, 31.8)
            c.moveTo(5.2, 41.2); c.quadraticCurveTo(20.0, 42.6, 34.8, 41.2); c.stroke()
            c.fillStyle = "#c84bff"
            c.fillRect(10.0, 39.5, 1.8, 3.8); c.fillRect(28.2, 39.5, 1.8, 3.8)
          } else if (ch === "momo") {
            // Momo: skimpy black bunny/maid bodysuit + tiny frilly white apron + hot-pink bow
            c.fillStyle = "#1d1a22"
            c.beginPath()
            c.moveTo(8.0, 12.6); c.quadraticCurveTo(14.0, 15.8, 20.0, 16.5)
            c.quadraticCurveTo(26.0, 15.8, 32.0, 12.6)
            c.lineTo(31.5, 29.0); c.lineTo(34.0, 42.5)
            c.quadraticCurveTo(20.0, 44.5, 6.0, 42.5)
            c.lineTo(8.5, 29.0); c.closePath(); c.fill()
            c.strokeStyle = "#ffffff"; c.lineWidth = 1.0
            c.beginPath()
            c.moveTo(8.5, 13.0); c.quadraticCurveTo(14.2, 16.0, 20.0, 16.6)
            c.quadraticCurveTo(25.8, 16.0, 31.5, 13.0); c.stroke()

            // tiny frilly white apron + pink bow
            c.fillStyle = "#ffffff"
            c.beginPath()
            c.moveTo(9.0, 29.5); c.quadraticCurveTo(20.0, 31.5, 31.0, 29.5)
            c.lineTo(33.2, 39.5); c.quadraticCurveTo(26.5, 42.0, 20.0, 40.5)
            c.quadraticCurveTo(13.5, 42.0, 6.8, 39.5); c.closePath(); c.fill()
            c.strokeStyle = "#ff5ca8"; c.lineWidth = 0.9; c.stroke()
            c.fillStyle = "#ff5ca8"
            c.fillRect(9.0, 28.6, 22.0, 2.2)
            c.beginPath()
            c.moveTo(20.0, 29.8); c.lineTo(15.2, 27.2); c.lineTo(15.2, 32.2); c.closePath()
            c.moveTo(20.0, 29.8); c.lineTo(24.8, 27.2); c.lineTo(24.8, 32.2); c.closePath()
            c.fill()
          } else if (ch === "sera") {
            // Sera: toned ab line + cropped electric-cyan & coral sports bra + cheeky micro-shorts
            c.strokeStyle = "rgba(128,65,35,0.34)"; c.lineWidth = 0.8
            c.beginPath()
            c.moveTo(16.8, 22.5); c.quadraticCurveTo(16.2, 27.0, 17.2, 31.0)
            c.moveTo(23.2, 22.5); c.quadraticCurveTo(23.8, 27.0, 22.8, 31.0); c.stroke()

            c.strokeStyle = "#38e8ff"; c.lineWidth = 2.0
            c.beginPath()
            c.moveTo(14.0, 1.0); c.lineTo(12.2, 11.8)
            c.moveTo(26.0, 1.0); c.lineTo(27.8, 11.8); c.stroke()

            var sbg = c.createLinearGradient(8, 11, 32, 21)
            sbg.addColorStop(0, "#1c2630"); sbg.addColorStop(1, "#121820")
            c.fillStyle = sbg
            c.beginPath()
            c.moveTo(8.0, 11.8); c.quadraticCurveTo(20.0, 14.5, 32.0, 11.8)
            c.lineTo(31.8, 20.0); c.quadraticCurveTo(20.0, 21.4, 8.2, 20.0)
            c.closePath(); c.fill()
            c.strokeStyle = "#38e8ff"; c.lineWidth = 1.2
            c.beginPath(); c.moveTo(8.2, 19.6); c.quadraticCurveTo(20.0, 21.0, 31.8, 19.6); c.stroke()
            c.strokeStyle = "#ff6b6b"; c.lineWidth = 1.0
            c.beginPath(); c.moveTo(8.2, 12.0); c.quadraticCurveTo(20.0, 14.6, 31.8, 12.0); c.stroke()

            // cheeky micro athletic shorts
            c.fillStyle = "#18212b"
            c.beginPath()
            c.moveTo(6.5, 32.4); c.quadraticCurveTo(20.0, 35.0, 33.5, 32.4)
            c.lineTo(34.5, 42.0); c.lineTo(20.5, 43.2); c.lineTo(20.0, 39.2)
            c.lineTo(19.5, 43.2); c.lineTo(5.5, 42.0); c.closePath(); c.fill()
            c.strokeStyle = "#38e8ff"; c.lineWidth = 1.1
            c.beginPath(); c.moveTo(6.5, 32.8); c.quadraticCurveTo(20.0, 35.4, 33.5, 32.8); c.stroke()
            c.strokeStyle = "#ff6b6b"; c.lineWidth = 1.0
            c.beginPath()
            c.moveTo(6.0, 41.2); c.lineTo(19.5, 42.4)
            c.moveTo(34.0, 41.2); c.lineTo(20.5, 42.4); c.stroke()
          } else if (ch === "roxy") {
            // Roxy: neon-magenta bandeau + cropped black mesh top + punk studded micro-shorts
            c.fillStyle = "#ff2ea6"
            c.beginPath()
            c.moveTo(8.5, 13.0); c.quadraticCurveTo(20.0, 15.5, 31.5, 13.0)
            c.lineTo(31.2, 19.8); c.quadraticCurveTo(20.0, 21.2, 8.8, 19.8)
            c.closePath(); c.fill()

            // cropped black fishnet mesh overlay over upper chest & ribcage
            c.strokeStyle = "rgba(18,16,24,0.82)"; c.lineWidth = 0.85
            c.beginPath()
            for (var mx = 6; mx <= 34; mx += 4.5) {
              c.moveTo(mx, 4); c.lineTo(mx + 12, 22)
              c.moveTo(mx + 12, 4); c.lineTo(mx, 22)
            }
            c.stroke()
            c.fillStyle = "#16141e"
            c.fillRect(6, 20.6, 28, 2.2)

            // distressed black micro-shorts with silver studded belt
            c.fillStyle = "#191722"
            c.beginPath()
            c.moveTo(6.5, 32.0); c.quadraticCurveTo(20.0, 34.4, 33.5, 32.0)
            c.lineTo(35.0, 43.2); c.lineTo(20.6, 43.6); c.lineTo(20.0, 39.2)
            c.lineTo(19.4, 43.6); c.lineTo(5.0, 43.2); c.closePath(); c.fill()
            c.fillStyle = "#ff2ea6"
            c.fillRect(6.5, 31.8, 27.0, 2.2)
            c.fillStyle = "#e2e6f0"
            for (var sx = 9; sx <= 31; sx += 4.4) {
              c.beginPath(); c.arc(sx, 32.9, 0.9, 0, Math.PI * 2); c.fill()
            }
          } else if (ch === "lilith") {
            // Lilith: crimson lace bra peeking inside deeply unbuttoned crisp white blouse + micro pencil skirt
            c.fillStyle = "#b81d3d"
            c.beginPath()
            c.moveTo(9.0, 14.2); c.quadraticCurveTo(14.5, 11.8, 19.5, 15.8)
            c.lineTo(19.6, 20.2); c.quadraticCurveTo(14.0, 21.6, 9.0, 19.6); c.closePath()
            c.moveTo(31.0, 14.2); c.quadraticCurveTo(25.5, 11.8, 20.5, 15.8)
            c.lineTo(20.4, 20.2); c.quadraticCurveTo(26.0, 21.6, 31.0, 19.6); c.closePath()
            c.fill()

            // crisp white unbuttoned secretary blouse lapels framing cleavage
            c.fillStyle = "#f4f1f4"
            c.beginPath()
            c.moveTo(6.0, 1.0); c.lineTo(15.0, 1.0); c.lineTo(19.5, 22.0); c.lineTo(17.5, 31.5)
            c.lineTo(6.0, 31.5); c.closePath()
            c.moveTo(34.0, 1.0); c.lineTo(25.0, 1.0); c.lineTo(20.5, 22.0); c.lineTo(22.5, 31.5)
            c.lineTo(34.0, 31.5); c.closePath()
            c.fill()
            c.strokeStyle = "#8a7a82"; c.lineWidth = 0.85; c.stroke()

            // tight high-waisted black pencil micro-skirt + crimson garter clasps
            c.fillStyle = "#18141c"
            c.beginPath()
            c.moveTo(6.5, 30.2); c.quadraticCurveTo(20.0, 32.6, 33.5, 30.2)
            c.lineTo(35.0, 44.0); c.lineTo(5.0, 44.0); c.closePath(); c.fill()
            c.strokeStyle = "#ff3b5c"; c.lineWidth = 1.0
            c.beginPath()
            c.moveTo(6.5, 30.5); c.quadraticCurveTo(20.0, 32.8, 33.5, 30.5); c.stroke()
            c.fillStyle = "#ff3b5c"
            c.fillRect(10.5, 40.5, 1.8, 3.6); c.fillRect(27.7, 40.5, 1.8, 3.6)
          } else {
            // Nyx: asymmetrical black & neon-green string bikini
            // bikini halter straps & under-bust band
            c.strokeStyle = "#141916"; c.lineWidth = 1.4
            c.beginPath()
            c.moveTo(16.2, 0.8); c.lineTo(13.5, 11.5)
            c.moveTo(23.8, 0.8); c.lineTo(26.5, 11.5)
            c.moveTo(7.5, 19.8); c.quadraticCurveTo(20, 21.2, 32.5, 19.8)
            c.stroke()
            c.strokeStyle = "#68e354"; c.lineWidth = 1.1
            c.beginPath()
            c.moveTo(16.2, 0.8); c.lineTo(13.5, 11.5)
            c.stroke()

            // left triangle cup (neon green)
            var bgg = c.createLinearGradient(8, 11, 20, 21)
            bgg.addColorStop(0, "#7ef068")
            bgg.addColorStop(1, "#4ab839")
            c.fillStyle = bgg
            c.beginPath()
            c.moveTo(13.5, 11.0)
            c.bezierCurveTo(16.5, 13.5, 18.8, 16.2, 19.4, 19.6)
            c.quadraticCurveTo(14.0, 21.2, 8.2, 19.4)
            c.bezierCurveTo(9.0, 16.0, 11.0, 13.2, 13.5, 11.0)
            c.closePath()
            c.fill()
            c.strokeStyle = "#0d110e"; c.lineWidth = 0.95; c.stroke()

            // right triangle cup (sleek black with neon-green accent)
            c.fillStyle = "#161b18"
            c.beginPath()
            c.moveTo(26.5, 11.0)
            c.bezierCurveTo(29.0, 13.2, 31.0, 16.0, 31.8, 19.4)
            c.quadraticCurveTo(26.0, 21.2, 20.6, 19.6)
            c.bezierCurveTo(21.2, 16.2, 23.5, 13.5, 26.5, 11.0)
            c.closePath()
            c.fill()
            c.strokeStyle = "#0d110e"; c.lineWidth = 0.95; c.stroke()

            // center bikini tie detail
            c.fillStyle = "#68e354"
            c.beginPath(); c.arc(20, 19.6, 1.2, 0, Math.PI * 2); c.fill()

            // string bikini bottom (cheeky V-cut, asymmetrical green & black)
            c.fillStyle = "#5ed64c"
            c.beginPath()
            c.moveTo(7.0, 33.2)
            c.quadraticCurveTo(14.0, 36.2, 20.0, 36.6)
            c.lineTo(20.0, 43.5)
            c.quadraticCurveTo(14.5, 42.5, 12.2, 39.2)
            c.quadraticCurveTo(9.8, 36.2, 7.0, 35.0)
            c.closePath()
            c.fill()

            c.fillStyle = "#151a17"
            c.beginPath()
            c.moveTo(20.0, 36.6)
            c.quadraticCurveTo(26.0, 36.2, 33.0, 33.2)
            c.lineTo(33.0, 35.0)
            c.quadraticCurveTo(30.2, 36.2, 27.8, 39.2)
            c.quadraticCurveTo(25.5, 42.5, 20.0, 43.5)
            c.closePath()
            c.fill()

            c.strokeStyle = "#0d110e"; c.lineWidth = 0.95
            c.beginPath()
            c.moveTo(7.0, 33.2); c.quadraticCurveTo(20.0, 37.0, 33.0, 33.2)
            c.moveTo(7.0, 35.0); c.quadraticCurveTo(11.5, 37.8, 13.2, 41.6)
            c.moveTo(33.0, 35.0); c.quadraticCurveTo(28.5, 37.8, 26.8, 41.6)
            c.stroke()

            // cute hip tie strings
            c.fillStyle = "#68e354"
            c.beginPath(); c.arc(8.2, 34.1, 1.15, 0, Math.PI * 2); c.fill()
            c.fillStyle = "#151a17"
            c.beginPath(); c.arc(31.8, 34.1, 1.15, 0, Math.PI * 2); c.fill()
          }

          c.restore()

          hourglassPath()
          c.strokeStyle = "rgba(55,48,42,0.75)"; c.lineWidth = 1.0
          c.stroke()
          c.restore()
        }
      }
    }

    // ---- broom (held in front when sweeping)
    Canvas {
      id: broom
      visible: body.pose === "sweep"
      x: 10; y: 66
      width: 44; height: 92
      transformOrigin: Item.Top
      rotation: Math.sin(body.t * 9) * 18
      onPaint: {
        var c = getContext("2d")
        c.reset()
        c.lineCap = "round"; c.lineJoin = "round"
        // wooden handle
        c.strokeStyle = "#8a5a36"
        c.lineWidth = 3.2
        c.beginPath()
        c.moveTo(22, 4)
        c.lineTo(22, 68)
        c.stroke()
        // ferrule band
        c.fillStyle = "#c84b3c"
        c.fillRect(16, 65, 12, 4)
        // flared golden straw bristles
        c.fillStyle = "#dfb45b"
        c.strokeStyle = "#7a5821"
        c.lineWidth = 1.1
        c.beginPath()
        c.moveTo(16, 69)
        c.lineTo(28, 69)
        c.lineTo(35, 86)
        c.lineTo(9, 86)
        c.closePath()
        c.fill(); c.stroke()
        c.beginPath()
        c.moveTo(15, 76); c.lineTo(13, 86)
        c.moveTo(22, 75); c.lineTo(22, 86)
        c.moveTo(29, 76); c.lineTo(31, 86)
        c.stroke()
      }
    }

    // ---- head (proportioned cleanly at 54x54 so she has sleek, comic-accurate body proportions)
    Item {
      x: 5; y: 4
      width: 54; height: 54
      transformOrigin: Item.Bottom
      rotation: body.a.tilt + body.gaze * body.facing * 4.5
      Face {
        anchors.fill: parent
        character: body.character
        mood: body.mood
        lid: body.lid
        gaze: body.gaze * body.facing
        detailed: true
        backdrop: false
        showShoulders: false
        showHeadExtras: body.character !== "momo"
      }
      Canvas {
        id: earsCanvas
        visible: body.character === "momo"
        x: 0; y: -12
        width: 54; height: 30
        transformOrigin: Item.Bottom
        rotation: body.character === "momo"
                  ? Math.pow(Math.max(0, Math.sin(body.t * 1.35)), 16) * 9.0 * Math.sin(body.t * 26)
                  : 0
        onPaint: {
          var c = getContext("2d")
          c.reset()
          if (body.character !== "momo") return
          var pts = [[15.5, 22, 10.5, 2.5, 21.5, 19.5, -0.18], [38.5, 22, 43.5, 2.5, 32.5, 19.5, 0.18]]
          for (var i = 0; i < pts.length; i++) {
            var p = pts[i]
            c.fillStyle = "#f9b4d0"
            c.beginPath()
            c.moveTo(p[0], p[1]); c.quadraticCurveTo(p[2] - p[6] * 14, p[3], p[2], p[3])
            c.quadraticCurveTo(p[4], p[3] + 8, p[4], p[5]); c.closePath(); c.fill()
            c.strokeStyle = "#8a4264"; c.lineWidth = 1.0; c.stroke()
            c.fillStyle = "#ff5ca8"
            c.beginPath()
            c.moveTo(p[0] + (p[6] < 0 ? 1.5 : -1.5), p[1] - 1)
            c.quadraticCurveTo(p[2], p[3] + 4, p[4] + (p[6] < 0 ? -1 : 1), p[5] - 1)
            c.closePath(); c.fill()
          }
        }
      }
    }
  }

  component Leg: Item {
    property real knee: 0
    property bool isLeft: true
    property bool isCasse: false
    property string character: "nyx"
    width: 12; height: 33
    transformOrigin: Item.Top
    onIsCasseChanged: { thighCanvas.requestPaint(); shinCanvas.requestPaint() }
    onCharacterChanged: { thighCanvas.requestPaint(); shinCanvas.requestPaint() }

    Canvas {
      id: thighCanvas
      x: parent.isCasse ? -3 : 0
      width: parent.isCasse ? 18 : 12
      height: 33
      onPaint: {
        var c = getContext("2d")
        c.reset()
        c.beginPath()
        if (parent.isCasse) {
          // fuller, curvier thighs for Casse in matte-black yoga pants
          if (parent.isLeft) {
            c.moveTo(2.5, 2)
            c.quadraticCurveTo(9, -0.5, 14.8, 2)
            c.lineTo(13.6, 29)
            c.quadraticCurveTo(9, 32, 4.6, 29)
            c.bezierCurveTo(1.2, 20, 0.2, 10, 2.5, 2)
          } else {
            c.moveTo(3.2, 2)
            c.quadraticCurveTo(9, -0.5, 15.5, 2)
            c.bezierCurveTo(17.8, 10, 16.8, 20, 13.4, 29)
            c.quadraticCurveTo(9, 32, 4.4, 29)
            c.lineTo(3.2, 2)
          }
          c.closePath()
          var ytg = c.createLinearGradient(0, 0, 18, 0)
          ytg.addColorStop(0, "#181a1e")
          ytg.addColorStop(0.5, "#32353c")
          ytg.addColorStop(1, "#181a1e")
          c.fillStyle = ytg
          c.fill()
          c.strokeStyle = "#0e1012"; c.lineWidth = 0.9
          c.stroke()
          return
        }
        if (parent.isLeft) {
          c.moveTo(1.0, 2)
          c.quadraticCurveTo(6, -0.5, 11.2, 2)
          c.lineTo(10.2, 29)
          c.quadraticCurveTo(6, 32, 2.5, 29)
          c.bezierCurveTo(0.8, 20, 0.2, 10, 1.0, 2)
        } else {
          c.moveTo(0.8, 2)
          c.quadraticCurveTo(6, -0.5, 11.0, 2)
          c.bezierCurveTo(11.8, 10, 11.2, 20, 9.5, 29)
          c.quadraticCurveTo(6, 32, 1.8, 29)
          c.lineTo(0.8, 2)
        }
        c.closePath()

        var ch = parent.character
        var legPalettes = {
          vesper: ["#f0e6f5", "#ddcde6", "rgba(75,56,88,0.62)"],
          momo:   ["#fbe4dc", "#edc8bc", "rgba(110,72,66,0.58)"],
          sera:   ["#e8a67c", "#d08456", "rgba(110,56,28,0.60)"],
          roxy:   ["#eedbd4", "#d6b8ae", "rgba(85,60,58,0.62)"],
          lilith: ["#f3e2da", "#dec0b4", "rgba(95,62,56,0.60)"],
          nyx:    ["#efe6d9", "#ddd0be", "rgba(65,56,48,0.65)"]
        }
        var lp = legPalettes[ch] || legPalettes.nyx
        var ntg = c.createLinearGradient(0, 0, 12, 33)
        ntg.addColorStop(0, lp[0])
        ntg.addColorStop(1, lp[1])
        c.fillStyle = ntg
        c.fill()
        c.save(); c.clip()

        if (ch === "vesper") {
          // black thigh-high stocking starting mid-thigh + violet lace band
          c.fillStyle = "#16101f"
          c.fillRect(0, 11.5, 12, 22)
          c.fillStyle = "#c84bff"
          c.fillRect(0, 10.5, 12, 2.0)
          c.strokeStyle = "#c84bff"; c.lineWidth = 0.9
          c.beginPath(); c.moveTo(6, 1); c.lineTo(6, 11); c.stroke()
        } else if (ch === "momo") {
          // white thigh-high stocking with pink top stripes
          c.fillStyle = "#ffffff"
          c.fillRect(0, 11.0, 12, 22)
          c.fillStyle = "#ff5ca8"
          c.fillRect(0, 11.5, 12, 1.8)
          c.fillRect(0, 15.0, 12, 1.2)
        } else if (ch === "roxy") {
          // fishnet diamond mesh over thighs
          c.strokeStyle = "rgba(18,16,24,0.65)"; c.lineWidth = 0.7
          c.beginPath()
          for (var fy = -4; fy <= 32; fy += 5) {
            c.moveTo(0, fy); c.lineTo(12, fy + 8)
            c.moveTo(12, fy); c.lineTo(0, fy + 8)
          }
          c.stroke()
        } else if (ch === "lilith") {
          // sheer dark stocking top + crimson garter strap
          c.fillStyle = "rgba(22,16,24,0.58)"
          c.fillRect(0, 11.5, 12, 22)
          c.fillStyle = "#ff3b5c"
          c.fillRect(0, 10.8, 12, 1.8)
          c.strokeStyle = "#ff3b5c"; c.lineWidth = 1.0
          c.beginPath(); c.moveTo(6, 0); c.lineTo(6, 11); c.stroke()
        }
        c.restore()

        c.strokeStyle = lp[2]; c.lineWidth = 0.9
        c.stroke()
      }
    }

    Item {
      id: shinItem
      x: 1; y: 28
      width: 10; height: 36
      transformOrigin: Item.Top
      rotation: parent.knee

      Canvas {
        id: shinCanvas
        x: -2; y: 0
        width: 16; height: 37
        onPaint: {
          var c = getContext("2d")
          c.reset()
          c.lineCap = "round"; c.lineJoin = "round"

          if (shinItem.parent.isCasse) {
            // bare ankle peeking beneath full-length yoga pants
            c.fillStyle = "#f2c5ae"
            c.beginPath()
            c.moveTo(4.2, 25)
            c.lineTo(9.8, 25)
            c.lineTo(9.4, 30)
            c.lineTo(13.8, 32.5)
            c.lineTo(3.8, 33.5)
            c.lineTo(4.4, 30)
            c.closePath()
            c.fill()

            // fitted matte-black yoga pants to the ankle
            var ycg = c.createLinearGradient(2, 0, 12, 0)
            ycg.addColorStop(0, "#181a1e")
            ycg.addColorStop(0.5, "#30333a")
            ycg.addColorStop(1, "#181a1e")
            c.fillStyle = ycg
            c.beginPath()
            c.moveTo(2.8, 1)
            c.lineTo(11.2, 1)
            c.bezierCurveTo(12.2, 9, 11.4, 18, 10.0, 27.2)
            c.lineTo(4.0, 27.2)
            c.bezierCurveTo(2.6, 18, 1.8, 9, 2.8, 1)
            c.closePath()
            c.fill()
            c.strokeStyle = "#0e1012"; c.lineWidth = 0.9
            c.stroke()

            // sleek burgundy/black sneakers matching her bra
            c.fillStyle = "#4d1829"
            c.beginPath()
            c.moveTo(3.5, 30.2)
            c.quadraticCurveTo(6.5, 32.0, 10.2, 30.6)
            c.quadraticCurveTo(14.8, 31.8, 15.0, 34.2)
            c.lineTo(3.2, 34.8)
            c.closePath()
            c.fill()
            c.strokeStyle = "#1a0a0f"; c.lineWidth = 0.9
            c.stroke()
            c.fillStyle = "#ece8e2"
            c.fillRect(3.2, 33.4, 11.6, 1.3)
          } else {
            var ch = shinItem.parent.character
            var calfTop = "#eee4d6", calfBot = "#dcccb8", calfStroke = "rgba(65,56,48,0.65)"
            var shoeFill = "#161b18", shoeStroke = "#0d110e", trimFill = "#68e354", trimY = 27.6
            if (ch === "vesper") {
              calfTop = "#1c1328"; calfBot = "#110a1a"; calfStroke = "#0a0610"
              shoeFill = "#140c1c"; shoeStroke = "#09040e"; trimFill = "#c84bff"; trimY = 18.0
            } else if (ch === "momo") {
              calfTop = "#ffffff"; calfBot = "#f4edf2"; calfStroke = "#b88aa4"
              shoeFill = "#1e161d"; shoeStroke = "#120c12"; trimFill = "#ff5ca8"; trimY = 28.6
            } else if (ch === "sera") {
              calfTop = "#e6a276"; calfBot = "#cd8052"; calfStroke = "rgba(110,56,28,0.60)"
              shoeFill = "#18212b"; shoeStroke = "#0f151d"; trimFill = "#38e8ff"; trimY = 28.8
            } else if (ch === "roxy") {
              calfTop = "#ebd6ce"; calfBot = "#d2b4aa"; calfStroke = "rgba(85,60,58,0.62)"
              shoeFill = "#181520"; shoeStroke = "#0b0910"; trimFill = "#ff2ea6"; trimY = 20.5
            } else if (ch === "lilith") {
              calfTop = "#4a3d48"; calfBot = "#30262f"; calfStroke = "#1a141c"
              shoeFill = "#181218"; shoeStroke = "#0a060a"; trimFill = "#ff3b5c"; trimY = 33.2
            }

            var ncg = c.createLinearGradient(2, 0, 12, 30)
            ncg.addColorStop(0, calfTop)
            ncg.addColorStop(1, calfBot)
            c.fillStyle = ncg
            c.beginPath()
            c.moveTo(3.2, 1)
            c.lineTo(10.8, 1)
            c.bezierCurveTo(11.8, 8, 11.0, 18, 9.6, 28)
            c.lineTo(13.8, 32.5)
            c.lineTo(3.6, 33.5)
            c.lineTo(4.2, 28)
            c.bezierCurveTo(2.8, 18, 2.2, 8, 3.2, 1)
            c.closePath()
            c.fill()
            if (ch === "roxy") {
              c.save(); c.clip()
              c.strokeStyle = "rgba(18,16,24,0.65)"; c.lineWidth = 0.7
              c.beginPath()
              for (var ry = -2; ry <= 24; ry += 5) {
                c.moveTo(2, ry); c.lineTo(12, ry + 7)
                c.moveTo(12, ry); c.lineTo(2, ry + 7)
              }
              c.stroke(); c.restore()
            }
            c.strokeStyle = calfStroke; c.lineWidth = 0.9
            c.stroke()

            // footwear per character (chunky boots for Roxy, thigh/ankle boots for Vesper, sneakers/heels for others)
            c.fillStyle = shoeFill
            c.beginPath()
            if (ch === "roxy" || ch === "vesper") {
              c.moveTo(3.2, trimY)
              c.lineTo(10.6, trimY)
              c.lineTo(10.2, 29.8)
              c.quadraticCurveTo(14.8, 31.2, 15.2, 34.4)
              c.lineTo(3.0, 34.8)
            } else {
              c.moveTo(3.5, 29.8)
              c.quadraticCurveTo(6.8, 31.6, 10.2, 30.2)
              c.quadraticCurveTo(14.6, 31.4, 15.2, 33.8)
              c.lineTo(3.0, 34.5)
            }
            c.closePath()
            c.fill()
            c.strokeStyle = shoeStroke; c.lineWidth = 0.9
            c.stroke()

            c.fillStyle = trimFill
            if (ch === "roxy") {
              c.fillRect(3.6, 22.0, 6.4, 1.5)
              c.fillRect(3.6, 26.2, 6.2, 1.5)
              c.fillRect(3.0, 33.6, 12.2, 1.4)
            } else if (ch === "sera") {
              c.fillRect(3.6, 28.4, 6.4, 1.6)
              c.fillStyle = "#ff6b6b"
              c.fillRect(3.0, 33.4, 12.2, 1.4)
            } else if (ch === "lilith") {
              c.fillRect(3.0, 33.4, 12.2, 1.4)
              c.fillRect(3.6, 29.6, 2.2, 4.6) // crimson stiletto heel
            } else {
              c.fillRect(3.8, 27.6, 6.2, 1.8)
              c.fillRect(3.0, 33.4, 12.2, 1.3)
            }
          }
        }
      }
    }
  }

  component Arm: Item {
    property real elbow: 0
    property bool isLeft: true
    property bool isCasse: false
    property string character: "nyx"
    property bool flame: false
    property real flameScale: 1.0
    property bool handFan: false
    width: 9; height: 22
    transformOrigin: Item.Top
    onIsCasseChanged: { upperArmCanvas.requestPaint(); forearmCanvas.requestPaint() }
    onCharacterChanged: { upperArmCanvas.requestPaint(); forearmCanvas.requestPaint() }

    Canvas {
      id: upperArmCanvas
      anchors.fill: parent
      onPaint: {
        var c = getContext("2d")
        c.reset()
        c.beginPath()
        c.moveTo(1.5, 1)
        c.quadraticCurveTo(4.5, -0.5, 7.5, 1)
        c.lineTo(7.2, 19)
        c.quadraticCurveTo(4.5, 21, 1.8, 19)
        c.closePath()

        var armSkin = {
          casse:  ["#f2c5ae", "rgba(125,78,60,0.45)"],
          vesper: ["#efe6f4", "rgba(75,56,88,0.58)"],
          momo:   ["#fce4dc", "rgba(110,72,66,0.52)"],
          sera:   ["#e6a276", "rgba(110,56,28,0.56)"],
          roxy:   ["#eedbd3", "rgba(85,60,58,0.58)"],
          lilith: ["#f4f1f4", "rgba(120,108,116,0.55)"], // crisp white blouse half-sleeve
          nyx:    ["#efe6d9", "rgba(65,56,48,0.60)"]
        }
        var as = armSkin[parent.character] || armSkin.nyx
        c.fillStyle = as[0]
        c.fill()
        c.strokeStyle = as[1]; c.lineWidth = 0.85
        c.stroke()
      }
    }

    Item {
      id: foreItem
      x: 0.5; y: 17.5
      width: 8; height: 21
      transformOrigin: Item.Top
      rotation: parent.elbow

      Canvas {
        id: forearmCanvas
        x: -2; y: 0
        width: 12; height: 23
        onPaint: {
          var c = getContext("2d")
          c.reset()
          c.lineCap = "round"; c.lineJoin = "round"

          var ch = foreItem.parent.character
          var foreSkin = {
            casse:  ["#f2c5ae", "rgba(125,78,60,0.45)"],
            vesper: ["#efe6f4", "rgba(75,56,88,0.58)"],
            momo:   ["#fce4dc", "rgba(110,72,66,0.52)"],
            sera:   ["#e6a276", "rgba(110,56,28,0.56)"],
            roxy:   ["#eedbd3", "rgba(85,60,58,0.58)"],
            lilith: ["#f3e2da", "rgba(95,62,56,0.58)"],
            nyx:    ["#efe6d9", "rgba(65,56,48,0.60)"]
          }
          var fs = foreSkin[ch] || foreSkin.nyx

          c.fillStyle = fs[0]
          c.beginPath()
          c.moveTo(3.2, 1)
          c.lineTo(8.8, 1)
          c.lineTo(8.0, 14)
          c.bezierCurveTo(9.2, 16, 9.0, 20, 6.8, 21.2)
          c.quadraticCurveTo(4.2, 21.5, 3.6, 18.5)
          c.lineTo(4.0, 14)
          c.closePath()
          c.fill()
          c.strokeStyle = fs[1]; c.lineWidth = 0.85
          c.stroke()

          if (ch === "casse") {
            if (foreItem.parent.isLeft) {
              c.fillStyle = "#2b2624"
              c.fillRect(3.6, 12.2, 4.8, 2.0)
            }
          } else if (ch === "vesper") {
            c.fillStyle = "#181022"
            c.fillRect(3.5, 11.4, 5.0, 2.4)
            c.fillStyle = "#c84bff"
            c.fillRect(3.5, 12.2, 5.0, 0.9)
          } else if (ch === "momo") {
            c.fillStyle = "#ffffff"
            c.fillRect(3.4, 11.6, 5.2, 2.4)
            c.fillStyle = "#ff5ca8"
            c.fillRect(3.4, 12.4, 5.2, 1.0)
          } else if (ch === "sera") {
            c.fillStyle = "#38e8ff"
            c.fillRect(3.5, 11.4, 5.0, 2.6)
            c.fillStyle = "#ff6b6b"
            c.fillRect(3.5, 12.2, 5.0, 0.9)
          } else if (ch === "roxy") {
            c.fillStyle = "#16141e"
            c.fillRect(3.5, 11.4, 5.0, 2.8)
            c.fillStyle = "#ff2ea6"
            c.fillRect(4.0, 12.2, 1.2, 1.2)
            c.fillRect(6.6, 12.2, 1.2, 1.2)
          } else if (ch === "lilith") {
            c.fillStyle = "#f4f1f4"
            c.fillRect(3.3, 1.0, 5.4, 2.4) // rolled white blouse cuff
            c.fillStyle = "#ff3b5c"
            c.fillRect(3.6, 12.0, 4.8, 1.4) // crimson watch/bracelet
          } else {
            // Nyx wrist band
            c.fillStyle = "#161b18"
            c.fillRect(3.6, 11.8, 4.8, 2.2)
            c.fillStyle = "#68e354"
            c.fillRect(3.6, 12.4, 4.8, 1.0)
          }
        }
      }

      Canvas {
        visible: foreItem.parent.flame
        x: -8; y: 2
        width: 24; height: 26
        scale: foreItem.parent.flameScale
        transformOrigin: Item.Bottom
        onPaint: {
          var c = getContext("2d")
          c.reset()
          var g = c.createLinearGradient(12, 2, 12, 24)
          g.addColorStop(0, "rgba(180,255,150,0.92)")
          g.addColorStop(0.55, "rgba(96,238,76,0.72)")
          g.addColorStop(1, "rgba(64,195,46,0.10)")
          c.fillStyle = g
          c.beginPath()
          c.moveTo(12, 24)
          c.bezierCurveTo(4, 23, 2, 16, 6, 10)
          c.bezierCurveTo(8, 7, 6, 4, 9, 2)
          c.bezierCurveTo(10, 6, 12, 7, 13, 3)
          c.bezierCurveTo(16, 6, 17, 10, 15, 13)
          c.bezierCurveTo(18, 11, 20, 8, 19, 5)
          c.bezierCurveTo(22, 10, 21, 19, 12, 24)
          c.closePath()
          c.fill()
        }
      }

      Canvas {
        visible: foreItem.parent.handFan
        x: -6; y: 8
        width: 20; height: 18
        onPaint: {
          var c = getContext("2d")
          c.reset()
          c.beginPath()
          c.moveTo(10, 16)
          c.arc(10, 16, 12, Math.PI * 1.15, Math.PI * 1.85)
          c.closePath()
          c.fillStyle = "#f29b82"
          c.fill()
          c.strokeStyle = "#8a4232"
          c.lineWidth = 0.9
          c.stroke()
        }
      }
    }
  }
}
