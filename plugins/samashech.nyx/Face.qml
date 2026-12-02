import QtQuick

// Draws one of the desktop pet characters on a 100x100 Canvas so it scales
// cleanly from a 24px bar icon to a 110px portrait card and full-body head.
Canvas {
  id: face
  property string character: "nyx" // nyx, casse, vesper, momo, sera, roxy, lilith
  property string mood: "smug"     // smug, vibing, sleeping, hot, bored, happy
  property real lid: 1             // 1 open .. 0 closed (blink)
  property real gaze: 0            // -1..1 horizontal iris offset
  property bool detailed: width >= 60
  property bool backdrop: detailed
  property bool showShoulders: true
  property bool showHeadExtras: true

  onCharacterChanged: requestPaint()
  onMoodChanged: requestPaint()
  onLidChanged: requestPaint()
  onGazeChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()
  onShowShouldersChanged: requestPaint()
  onShowHeadExtrasChanged: requestPaint()

  onPaint: {
    var c = getContext("2d")
    c.reset()
    var u = Math.min(width, height) / 100
    c.save()
    c.translate((width - 100 * u) / 2, (height - 100 * u) / 2)
    c.scale(u, u)
    c.lineCap = "round"; c.lineJoin = "round"

    if (character === "casse") paintCasse(c, detailed)
    else if (character === "vesper") paintVesper(c, detailed)
    else if (character === "momo") paintMomo(c, detailed)
    else if (character === "sera") paintSera(c, detailed)
    else if (character === "roxy") paintRoxy(c, detailed)
    else if (character === "lilith") paintLilith(c, detailed)
    else paintNyx(c, detailed)

    c.restore()
  }

  function path(c, pts) {
    c.beginPath(); c.moveTo(pts[0], pts[1])
    for (var i = 2; i < pts.length; i += 6) c.bezierCurveTo(pts[i], pts[i + 1], pts[i + 2], pts[i + 3], pts[i + 4], pts[i + 5])
    c.closePath()
  }
  function lin(c, x0, y0, x1, y1, stops) {
    var g = c.createLinearGradient(x0, y0, x1, y1)
    for (var i = 0; i < stops.length; i += 2) g.addColorStop(stops[i], stops[i + 1])
    return g
  }
  function rad(c, x, y, r, stops) {
    var g = c.createRadialGradient(x, y, 0, x, y, r)
    for (var i = 0; i < stops.length; i += 2) g.addColorStop(stops[i], stops[i + 1])
    return g
  }

  // =========================================================================
  // NYX (Drawing 1: thick wavy black hair with high left peak & lower hairline,
  // compact diamond/heart face, fierce V-brows, slanted emerald eyes, dark upper lip)
  // =========================================================================
  function paintNyx(c, D) {
    if (backdrop) {
      c.fillStyle = rad(c, 50, 48, 52, [0, "rgba(115,220,90,0.28)", 0.6, "rgba(75,175,55,0.10)", 1, "rgba(75,175,55,0)"])
      c.beginPath(); c.arc(50, 48, 52, 0, Math.PI * 2); c.fill()
    }

    // ---- back hair: massive sweeping S-wave silhouette with soft green pencil aura
    if (showShoulders) {
      var backPts = [
        25, 5,
        52, 2, 91, 11, 96, 39,
        99, 55, 83, 64, 79, 73,
        75, 81, 86, 89, 83, 100,
        64, 100, 36, 100, 13, 100,
        6, 86, 10, 68, 9, 48,
        8, 26, 14, 9, 25, 5
      ]
      c.strokeStyle = D ? "rgba(118,218,92,0.48)" : "rgba(118,225,92,0.72)"
      c.lineWidth = D ? 2.4 : 3.4
      c.beginPath()
      c.moveTo(13, 99)
      c.bezierCurveTo(6, 86, 10, 68, 9, 48)
      c.bezierCurveTo(8, 26, 14, 9, 25, 5)
      c.bezierCurveTo(52, 2, 91, 11, 96, 39)
      c.bezierCurveTo(99, 55, 83, 64, 79, 73)
      c.bezierCurveTo(75, 81, 86, 89, 83, 99)
      c.stroke()

      c.fillStyle = lin(c, 15, 4, 85, 98, [0, "#252b27", 0.4, "#151917", 1, "#0b0e0c"])
      path(c, backPts)
      c.fill()

      if (D) {
        c.strokeStyle = "rgba(115,215,88,0.35)"; c.lineWidth = 1.8
        c.beginPath()
        c.moveTo(74, 48); c.bezierCurveTo(64, 58, 65, 72, 75, 86)
        c.stroke()
      }
    } else {
      c.fillStyle = "#141816"
      path(c, [
        23, 12,
        52, 5, 85, 15, 90, 42,
        89, 60, 75, 74, 62, 81,
        50, 83, 38, 81, 22, 75,
        12, 64, 10, 34, 23, 12
      ])
      c.fill()
    }

    // ---- slender pale neck
    c.fillStyle = D ? lin(c, 43, 70, 57, 89, [0, "#e7dfd2", 1, "#cebfac"]) : "#e2d9cb"
    path(c, [44.5, 70,  44.5, 77, 43.5, 83, 41.5, 87,  46, 90, 54, 90, 58.5, 87,  56.5, 83, 55.5, 77, 55.5, 70,  52, 70, 48, 70, 44.5, 70])
    c.fill()
    if (D) {
      c.fillStyle = "rgba(22,26,23,0.32)"
      path(c, [44.5, 72,  47.5, 78.5, 52.5, 78.5, 55.5, 72,  53.5, 80.5, 46.5, 80.5, 44.5, 72]); c.fill()
    }

    // ---- bare shoulders, collarbone & asymmetrical black/neon-green bikini (portrait mode)
    if (showShoulders) {
      c.fillStyle = D ? lin(c, 50, 78, 50, 100, [0, "#eee6da", 0.55, "#e4d8c8", 1, "#d4c4b0"]) : "#e5d9c9"
      path(c, [16, 100,  18, 90, 30, 85, 42, 82.5,  50, 82.5, 50, 82.5, 58, 82.5,  70, 85, 82, 90, 84, 100,  60, 100, 40, 100, 16, 100])
      c.fill()

      if (D) {
        // collarbone & subtle cleavage shadow
        c.strokeStyle = "rgba(120,104,90,0.45)"; c.lineWidth = 1.0
        c.beginPath()
        c.moveTo(31, 87.5); c.quadraticCurveTo(40, 88.8, 46.5, 86.2)
        c.moveTo(69, 87.5); c.quadraticCurveTo(60, 88.8, 53.5, 86.2)
        c.stroke()
        c.strokeStyle = "rgba(110,92,80,0.52)"; c.lineWidth = 1.1
        c.beginPath()
        c.moveTo(50, 95.5); c.lineTo(50, 100)
        c.moveTo(46.5, 96.5); c.quadraticCurveTo(49.2, 97.8, 50, 95.8)
        c.moveTo(53.5, 96.5); c.quadraticCurveTo(50.8, 97.8, 50, 95.8)
        c.stroke()
      }

      // left halter strap & triangle cup edge (neon green)
      c.fillStyle = lin(c, 32, 82, 46, 100, [0, "#7ef068", 1, "#4ab839"])
      path(c, [41.2, 81.8,  43.5, 82.2, 44.0, 82.5, 38.2, 95.5,  44.5, 97.5, 48.5, 100, 48.5, 100,  34.0, 100, 29.0, 100, 29.0, 100,  32.5, 95.0, 38.5, 86.5, 41.2, 81.8])
      c.fill()

      // right halter strap & triangle cup edge (sleek black with green rim)
      c.fillStyle = "#161a18"
      path(c, [58.8, 81.8,  61.5, 86.5, 67.5, 95.0, 71.0, 100,  66.0, 100, 51.5, 100, 51.5, 100,  55.5, 97.5, 61.8, 95.5, 56.0, 82.5,  56.5, 82.2, 57.6, 82.0, 58.8, 81.8])
      c.fill()

      c.strokeStyle = "#0e1210"; c.lineWidth = D ? 1.1 : 1.5
      c.beginPath()
      c.moveTo(29.0, 100); c.quadraticCurveTo(34.0, 93.8, 38.2, 95.2); c.quadraticCurveTo(44.5, 96.8, 48.5, 100)
      c.moveTo(71.0, 100); c.quadraticCurveTo(66.0, 93.8, 61.8, 95.2); c.quadraticCurveTo(55.5, 96.8, 51.5, 100)
      c.stroke()
    }

    // ---- compact, sculpted heart/diamond face (forehead top at y=24, chin at y=76)
    var facePts = [
      50, 24,
      65, 24, 71, 35, 70, 48,
      69, 56, 64, 63, 58.5, 69,
      54, 73.5, 51.8, 76.2, 50, 76.6,
      48.2, 76.2, 46, 73.5, 41.5, 69,
      36, 63, 31, 56, 30, 48,
      29, 35, 35, 24, 50, 24
    ]
    c.fillStyle = D ? lin(c, 28, 24, 70, 76, [0, "#f7f3eb", 0.65, "#ece4d8", 1, "#dcd1c0"]) : "#efe8dc"
    path(c, facePts)
    c.fill()

    if (D) {
      c.fillStyle = "rgba(155,140,122,0.20)"
      path(c, [30, 49,  32, 58, 37, 66, 46, 73.5,  39, 66, 34, 58, 30, 49]); c.fill()
      c.strokeStyle = "rgba(45,52,48,0.50)"; c.lineWidth = 1.1
      c.beginPath()
      c.moveTo(35, 61)
      c.bezierCurveTo(40, 69, 46.5, 76.2, 50, 76.6)
      c.bezierCurveTo(53.5, 76.2, 60, 69, 65, 61)
      c.stroke()
    }

    // ---- flushed cheek blush (strongest when hot/happy, subtle sultry tint when smug/vibing)
    if (mood === "hot" || mood === "happy" || mood === "smug" || mood === "vibing") {
      var blushAlpha = (mood === "hot" || mood === "happy") ? 0.50 : 0.24
      c.fillStyle = rad(c, 35, 57, 8.5, [0, "rgba(235,96,126," + blushAlpha + ")", 1, "rgba(235,96,126,0)"])
      c.beginPath(); c.arc(35, 57, 8.5, 0, Math.PI * 2); c.fill()
      c.fillStyle = rad(c, 65, 57, 8.5, [0, "rgba(235,96,126," + blushAlpha + ")", 1, "rgba(235,96,126,0)"])
      c.beginPath(); c.arc(65, 57, 8.5, 0, Math.PI * 2); c.fill()
      if (D && (mood === "hot" || mood === "happy")) {
        c.fillStyle = rad(c, 50, 56, 5.5, [0, "rgba(235,96,126,0.28)", 1, "rgba(235,96,126,0)"])
        c.beginPath(); c.arc(50, 56, 5.5, 0, Math.PI * 2); c.fill()
        c.strokeStyle = "rgba(220,76,110,0.45)"; c.lineWidth = 0.9
        c.beginPath()
        c.moveTo(33.5, 55.2); c.lineTo(31.8, 57.6)
        c.moveTo(36.2, 55.5); c.lineTo(34.5, 57.9)
        c.moveTo(64.8, 55.5); c.lineTo(63.1, 57.9)
        c.moveTo(67.5, 55.2); c.lineTo(65.8, 57.6)
        c.stroke()
      }
    }

    // ---- eyes: fierce, sultry slanted emerald cat-eyes
    var eyeY = 47.5
    function drawNyxEye(cx, isLeft) {
      var s = isLeft ? -1 : 1
      if (mood === "sleeping" || lid < 0.25) {
        c.strokeStyle = "#101512"; c.lineWidth = D ? 2.1 : 3.2
        c.beginPath()
        c.moveTo(cx - 6.5 * s, eyeY + 2.5)
        c.quadraticCurveTo(cx, eyeY + 5.2, cx + 8.0 * s, eyeY + 0.5)
        c.stroke()
        c.beginPath()
        c.moveTo(cx + 6.2 * s, eyeY + 1.2)
        c.lineTo(cx + 9.6 * s, eyeY - 0.4)
        c.stroke()
        return
      }
      // flirty wink on right eye when happy/amused
      if (mood === "happy" && !isLeft) {
        c.strokeStyle = "#0b100d"; c.lineWidth = D ? 2.2 : 3.2
        c.beginPath()
        c.moveTo(cx - 6.8 * s, eyeY + 1.2)
        c.quadraticCurveTo(cx + 0.5 * s, eyeY - 3.6, cx + 8.4 * s, eyeY - 0.4)
        c.stroke()
        c.beginPath()
        c.moveTo(cx + 6.6 * s, eyeY - 0.8)
        c.lineTo(cx + 10.2 * s, eyeY - 2.6)
        c.stroke()
        return
      }

      var open = (mood === "bored" ? 0.60 : mood === "hot" ? 0.66 : mood === "smug" ? 0.72 : mood === "happy" ? 0.90 : 0.80) * lid
      var innerX = cx - 7.0 * s, innerY = eyeY + 2.0
      var outerX = cx + 8.6 * s, outerY = eyeY - 2.2
      var topH = 5.5 * open, botH = 3.9 * open

      c.save()
      c.beginPath()
      c.moveTo(innerX, innerY)
      c.bezierCurveTo(cx - 2.6 * s, eyeY - topH, cx + 2.8 * s, eyeY - topH - 1.4, outerX, outerY)
      c.bezierCurveTo(cx + 3.8 * s, eyeY + botH, cx - 2.0 * s, eyeY + botH + 1.0, innerX, innerY)
      c.closePath()
      c.fillStyle = D ? lin(c, 0, eyeY - topH, 0, eyeY + botH, [0, "#d2ddd4", 0.4, "#ffffff", 1, "#ffffff"]) : "#ffffff"
      c.fill()
      c.clip()

      var gx = Math.max(-1, Math.min(1, gaze)) * 2.0
      var ix = cx + (mood === "smug" || mood === "hot" ? 0.7 : 0.0) + gx, iy = eyeY - 0.2, ir = 4.9
      c.fillStyle = D ? rad(c, ix, iy + 0.8, ir, [0, "#95ff7d", 0.5, "#4ad43b", 0.85, "#1d7d16", 1, "#0d360a"]) : "#4ad43b"
      c.beginPath(); c.arc(ix, iy, ir, 0, Math.PI * 2); c.fill()

      c.fillStyle = "#0b100d"
      var pr = (mood === "hot" || mood === "happy") ? 2.45 : 2.0
      c.beginPath(); c.arc(ix + 0.1, iy, pr, 0, Math.PI * 2); c.fill()

      if (D) {
        c.fillStyle = "rgba(255,255,255,0.95)"
        c.beginPath(); c.arc(ix - 1.4, iy - 1.3, 1.35, 0, Math.PI * 2); c.fill()
        if (mood === "hot" || mood === "happy") {
          c.fillStyle = "rgba(255,210,225,0.85)"
          c.beginPath(); c.arc(ix + 1.5, iy + 1.2, 0.85, 0, Math.PI * 2); c.fill()
        }
      }
      c.restore()

      // thick, sharply angled cat-eye upper lash line
      c.fillStyle = "#0b100d"
      c.beginPath()
      c.moveTo(innerX - 0.4 * s, innerY + 0.4)
      c.bezierCurveTo(cx - 2.6 * s, eyeY - topH - 0.8, cx + 2.8 * s, eyeY - topH - 2.2, outerX + 0.8 * s, outerY - 0.5)
      c.lineTo(outerX + 3.0 * s, outerY - 2.8)
      c.bezierCurveTo(cx + 4.2 * s, eyeY - topH + 0.8, cx - 2.2 * s, eyeY - topH + 1.4, innerX - 0.4 * s, innerY + 0.4)
      c.closePath()
      c.fill()

      if (D) {
        c.strokeStyle = "rgba(18,24,20,0.80)"; c.lineWidth = 1.05
        c.beginPath()
        c.moveTo(outerX, outerY)
        c.quadraticCurveTo(cx + 2.5 * s, eyeY + botH + 0.6, cx - 2.0 * s, eyeY + botH + 0.4)
        c.stroke()
      }
    }

    drawNyxEye(39.2, true)
    drawNyxEye(60.8, false)

    // ---- fierce, high-arched black eyebrows (well-separated in sleeping mood!)
    function drawNyxBrow(cx, isLeft) {
      var s = isLeft ? -1 : 1
      if (mood === "sleeping") {
        c.strokeStyle = "#0d110f"; c.lineWidth = D ? 1.8 : 2.6
        c.beginPath()
        c.moveTo(cx - 6.0 * s, eyeY - 6.5)
        c.quadraticCurveTo(cx + 1.5 * s, eyeY - 9.5, cx + 8.5 * s, eyeY - 6.5)
        c.stroke()
        return
      }
      var innerDip = (mood === "hot" || mood === "smug") ? 2.2 : 1.2
      var archLift = (isLeft && mood === "smug") ? 2.0 : (mood === "happy" ? 1.4 : 0.6)
      var ix = cx - 6.6 * s, iy = eyeY - 5.2 + innerDip
      var px = cx + 2.0 * s, py = eyeY - 11.4 - archLift
      var ox = cx + 9.4 * s, oy = eyeY - 6.8

      c.fillStyle = "#0d110f"
      c.beginPath()
      c.moveTo(ix, iy)
      c.quadraticCurveTo(px - 1.2 * s, py - 1.6, px + 0.6 * s, py - 1.2)
      c.quadraticCurveTo(px + 4.5 * s, py + 0.8, ox, oy)
      c.quadraticCurveTo(px + 3.5 * s, py + 1.9, px, py + 1.2)
      c.quadraticCurveTo(px - 1.8 * s, py + 0.9, ix, iy + 2.0)
      c.closePath()
      c.fill()
    }
    drawNyxBrow(39.2, true)
    drawNyxBrow(60.8, false)

    // ---- yellow-green cat-eye sunglasses perched low on her nose in "vibing" mood
    if (mood === "vibing") {
      c.save()
      function lens(lx, isLeft) {
        var s = isLeft ? -1 : 1
        c.beginPath()
        c.moveTo(lx - 9.0 * s, 51.8)
        c.bezierCurveTo(lx - 3.2 * s, 50.0, lx + 5.2 * s, 48.2, lx + 11.8 * s, 47.4)
        c.bezierCurveTo(lx + 11.2 * s, 55.0, lx + 4.4 * s, 58.4, lx - 2.6 * s, 57.6)
        c.bezierCurveTo(lx - 7.8 * s, 56.8, lx - 9.4 * s, 54.2, lx - 9.0 * s, 51.8)
        c.closePath()
        c.fillStyle = lin(c, lx, 47, lx, 58, [0, "rgba(225,242,78,0.90)", 1, "rgba(168,204,38,0.90)"])
        c.fill()
        c.strokeStyle = "#141916"; c.lineWidth = D ? 1.9 : 2.6
        c.stroke()
        if (D) {
          c.strokeStyle = "rgba(255,255,255,0.65)"; c.lineWidth = 1.5
          c.beginPath(); c.moveTo(lx - 2.8 * s, 51.5); c.lineTo(lx + 1.8 * s, 55.8); c.stroke()
        }
      }
      c.strokeStyle = "#141916"; c.lineWidth = D ? 1.9 : 2.6
      c.beginPath(); c.moveTo(47.0, 52.4); c.quadraticCurveTo(50, 51.0, 53.0, 52.4); c.stroke()
      lens(38.2, true)
      lens(61.8, false)
      c.restore()
    }

    // ---- front & side hair: high left part (35,21), curved central bang lock to (49,40), and heavy right side-sweep right down over her right brow
    var frontPts = [
      35, 21,
      28, 26, 28, 40, 30, 55,
      29, 64, 24, 73, 16, 75,
      9, 64, 8, 46, 9, 28,
      10, 12, 16, 5, 25, 4,
      53, 1, 89, 11, 95, 37,
      98, 53, 83, 65, 72, 70,
      63, 62, 69, 53, 68, 44,
      65, 38, 57, 35, 50, 34,
      51, 37, 50, 39.5, 48, 41,
      44, 35, 40, 27, 35, 21
    ]
    c.fillStyle = lin(c, 12, 4, 88, 70, [0, "#272e29", 0.45, "#151917", 1, "#0b0e0c"])
    path(c, frontPts)
    c.fill()

    // subtle green pencil rim along the crown
    c.strokeStyle = D ? "rgba(118,218,92,0.48)" : "rgba(118,225,92,0.72)"
    c.lineWidth = D ? 1.8 : 2.8
    c.beginPath()
    c.moveTo(9, 44)
    c.bezierCurveTo(8, 30, 10, 12, 16, 5)
    c.bezierCurveTo(20, 4, 23, 4, 26, 4)
    c.bezierCurveTo(53, 1, 89, 11, 95, 37)
    c.bezierCurveTo(98, 50, 86, 62, 74, 69)
    c.stroke()

    if (D) {
      c.strokeStyle = "rgba(75,92,80,0.48)"; c.lineWidth = 1.15
      c.beginPath()
      c.moveTo(26, 11); c.bezierCurveTo(52, 8, 78, 18, 86, 44)
      c.moveTo(32, 17); c.bezierCurveTo(56, 15, 73, 27, 77, 52)
      c.moveTo(41, 20); c.bezierCurveTo(46, 25, 48, 32, 48, 39)
      c.stroke()
    }

    // ---- delicate comic nose tip
    if (D) {
      c.fillStyle = "rgba(135,120,104,0.35)"
      path(c, [49.5, 54.0,  47.5, 57.2, 48.6, 58.4, 51.4, 58.2,  50.2, 56.8, 49.8, 55.4, 49.5, 54.0])
      c.fill()
      c.strokeStyle = "#252b27"; c.lineWidth = 1.15
      c.beginPath()
      c.moveTo(48.8, 54.8); c.lineTo(47.8, 57.6); c.lineTo(50.8, 58.2)
      c.stroke()
    }

    // ---- signature lips: compact, darkly painted upper lip + soft lower lip cushion
    if (mood === "happy" || mood === "vibing") {
      c.fillStyle = "#221417"
      path(c, [43.5, 64.5,  47.5, 63.0, 52.5, 63.0, 56.5, 64.2,  54.8, 70.2, 45.5, 70.5, 43.5, 64.5])
      c.fill()
      if (mood === "happy") {
        c.fillStyle = "#dc6880"
        path(c, [47.0, 67.2,  49.0, 66.3, 51.4, 66.3, 53.2, 67.3,  52.0, 69.7, 48.0, 69.7, 47.0, 67.2])
        c.fill()
      }
      if (D) {
        c.fillStyle = "#f7f7f2"
        path(c, [45.0, 64.8,  47.5, 64.3, 52.5, 64.3, 55.0, 64.6,  54.0, 66.6, 46.0, 66.7, 45.0, 64.8])
        c.fill()
      }
      c.fillStyle = "#121614"
      path(c, [43.0, 64.8,  45.5, 62.0, 48.0, 61.7, 50, 62.8,  52.0, 61.6, 54.5, 61.9, 57.0, 64.3,
               54.0, 64.8, 46.5, 65.0, 43.0, 64.8])
      c.fill()
      c.strokeStyle = "#1a201c"; c.lineWidth = D ? 1.2 : 1.8
      c.beginPath(); c.moveTo(43.8, 65.4); c.bezierCurveTo(45.8, 71.0, 54.2, 70.8, 56.2, 64.8); c.stroke()
    } else if (mood === "hot") {
      // parted panting lips with cute pink tongue peek
      c.fillStyle = "#221417"
      path(c, [44.2, 65.8,  47.5, 64.4, 52.5, 64.4, 55.8, 65.8,  54.0, 70.2, 46.0, 70.2, 44.2, 65.8])
      c.fill()
      c.fillStyle = "#dc6880"
      path(c, [47.2, 67.3,  49.2, 66.4, 51.0, 66.4, 52.8, 67.3,  51.8, 69.8, 48.2, 69.8, 47.2, 67.3])
      c.fill()
      if (D) {
        c.fillStyle = "#f4f4ee"
        path(c, [46.0, 65.3,  48.5, 64.9, 51.5, 64.9, 54.0, 65.3,  53.2, 66.4, 46.8, 66.4, 46.0, 65.3])
        c.fill()
      }
      c.fillStyle = "#121614"
      path(c, [43.2, 66.2,  45.5, 62.8, 48.0, 62.4, 50, 63.4,  52.0, 62.4, 54.5, 62.8, 56.8, 66.2,
               53.5, 65.0, 46.5, 65.0, 43.2, 66.2])
      c.fill()
      c.strokeStyle = "#1a201c"; c.lineWidth = D ? 1.2 : 1.8
      c.beginPath(); c.moveTo(44.2, 66.2); c.bezierCurveTo(46.2, 70.8, 53.8, 70.8, 55.8, 66.2); c.stroke()
    } else {
      var rightCornerY = mood === "smug" ? 65.2 : 66.8
      c.fillStyle = "#121614"
      path(c, [
        43.5, 66.6,
        45.5, 63.4, 48.0, 62.8, 50, 63.9,
        52.0, 62.8, 54.5, 63.3, 56.8, rightCornerY,
        54.0, 66.4, 51.8, 66.1, 50, 66.2,
        48.2, 66.1, 45.8, 66.5, 43.5, 66.6
      ])
      c.fill()
      if (D) {
        c.fillStyle = "rgba(210,185,168,0.52)"
        path(c, [45.0, 66.4,  48.0, 66.2, 52.0, 66.2, 55.0, 66.1,  53.5, 68.6, 46.5, 68.6, 45.0, 66.4])
        c.fill()
        c.fillStyle = "rgba(255,255,255,0.55)"
        c.beginPath(); c.ellipse(50.2, 67.4, 1.8, 0.55, 0, 0, Math.PI * 2); c.fill()
        c.strokeStyle = "rgba(55,48,42,0.58)"; c.lineWidth = 1.15
        c.beginPath()
        c.moveTo(46.5, 68.4)
        c.quadraticCurveTo(50.0, 69.6, 53.8, 68.1)
        c.stroke()
      }
    }

    if (mood === "hot" && D && showShoulders) {
      c.fillStyle = lin(c, 10, 62, 24, 98, [0, "rgba(175,255,148,0.92)", 0.5, "rgba(98,232,76,0.72)", 1, "rgba(62,190,45,0)"])
      path(c, [
        18, 62,
        24, 70, 26, 80, 22, 92,
        18, 98, 11, 96, 9, 88,
        7, 78, 12, 72, 13, 66,
        15, 71, 18, 68, 18, 62
      ])
      c.fill()
    }
  }

  // =========================================================================
  // CASSE (Drawing 2: short tousled chestnut-auburn bob with flipped ends &
  // FULL side-swept bangs across her forehead, warm rosy cheeks, hazel-green
  // eyes, cute button nose, warm rosy smile, charcoal V/scoop tee & necklace)
  // =========================================================================
  function paintCasse(c, D) {
    if (backdrop) {
      c.fillStyle = rad(c, 50, 48, 52, [0, "rgba(245,175,135,0.30)", 0.6, "rgba(215,135,100,0.12)", 1, "rgba(215,135,100,0)"])
      c.beginPath(); c.arc(50, 48, 52, 0, Math.PI * 2); c.fill()
    }

    // ---- back & side hair: short, voluminous tousled chestnut bob with feathery outward-flipped ends
    var bobPts = [
      38, 6,
      62, 3, 86, 14, 91, 36,
      93, 46, 90, 52, 95, 55,
      89, 59, 88, 65, 92, 69,
      85, 72, 82, 76, 85, 80,
      75, 82, 66, 79, 60, 76,
      40, 76, 34, 79, 25, 82,
      15, 80, 18, 76, 14, 72,
      8, 69, 11, 65, 11, 59,
      5, 55, 10, 52, 9, 44,
      8, 24, 20, 8, 38, 6
    ]
    c.fillStyle = lin(c, 15, 5, 85, 82, [0, "#6e3b24", 0.45, "#4d2616", 1, "#2c140b"])
    path(c, bobPts)
    c.fill()

    // ---- warm neck, bare shoulders, generous bust cleavage & burgundy plunge bra + pendant necklace
    c.fillStyle = D ? lin(c, 40, 72, 60, 96, [0, "#f5c9b2", 1, "#e2b096"]) : "#eec0a8"
    if (showShoulders) {
      path(c, [14, 100,  16, 90, 25, 85, 42, 82,  42, 72, 58, 72, 58, 82,  75, 85, 84, 90, 86, 100,  60, 100, 40, 100, 14, 100])
      c.fill()

      if (D) {
        c.fillStyle = "rgba(165,105,85,0.28)"
        path(c, [42, 74,  46, 80, 54, 80, 58, 74,  55, 82, 45, 82, 42, 74]); c.fill()

        // collarbone & bust cleavage lines showing off her chest
        c.strokeStyle = "rgba(155,95,75,0.45)"; c.lineWidth = 1.0
        c.beginPath()
        c.moveTo(28, 87.5); c.quadraticCurveTo(38, 89.0, 46, 86.2)
        c.moveTo(72, 87.5); c.quadraticCurveTo(62, 89.0, 54, 86.2)
        c.stroke()
        c.strokeStyle = "rgba(145,82,62,0.58)"; c.lineWidth = 1.2
        c.beginPath()
        c.moveTo(50, 94.0); c.lineTo(50, 100)
        c.moveTo(39, 95.5); c.quadraticCurveTo(47, 92.5, 50, 96.5)
        c.moveTo(61, 95.5); c.quadraticCurveTo(53, 92.5, 50, 96.5)
        c.stroke()

        // pendant necklace resting above cleavage
        c.strokeStyle = "rgba(75,62,56,0.75)"; c.lineWidth = 1.0
        c.beginPath()
        c.moveTo(41, 82); c.quadraticCurveTo(50, 92.5, 59, 82)
        c.stroke()
        c.fillStyle = "#ece8e2"; c.strokeStyle = "#5a4d46"; c.lineWidth = 0.9
        c.beginPath(); c.ellipse(48.7, 90.2, 2.5, 3.4); c.fill(); c.stroke()
      }

      // burgundy push-up bra straps & top edge of cups peeking at bottom
      c.strokeStyle = "#59182c"; c.lineWidth = D ? 2.4 : 3.2
      c.beginPath()
      c.moveTo(36, 83.2); c.lineTo(31.5, 96.5)
      c.moveTo(64, 83.2); c.lineTo(68.5, 96.5)
      c.stroke()

      c.fillStyle = lin(c, 22, 93, 78, 100, [0, "#7c2540", 1, "#4a1324"])
      path(c, [22, 100,  26, 95, 36, 94.2, 46, 97.5,  48.5, 100, 35, 100, 22, 100])
      c.fill()
      path(c, [78, 100,  74, 95, 64, 94.2, 54, 97.5,  51.5, 100, 65, 100, 78, 100])
      c.fill()
      if (D) {
        c.strokeStyle = "#a64462"; c.lineWidth = 1.15
        c.beginPath()
        c.moveTo(22.5, 100); c.bezierCurveTo(28, 94.4, 38, 94.0, 48.2, 100)
        c.moveTo(77.5, 100); c.bezierCurveTo(72, 94.4, 62, 94.0, 51.8, 100)
        c.stroke()
      }
    } else {
      path(c, [43, 72,  43, 79, 42, 85, 40, 89,  46, 92, 54, 92, 60, 89,  58, 85, 57, 79, 57, 72,  52, 72, 48, 72, 43, 72])
      c.fill()
    }

    // ---- face: soft heart/oval with full warm apple cheeks and gentle rounded chin
    var casseFacePts = [
      50, 22,
      68, 22, 74, 35, 73, 49,
      73, 59, 68, 67, 61, 73,
      55.5, 77.5, 52.5, 79, 50, 79,
      47.5, 79, 44.5, 77.5, 39, 73,
      32, 67, 27, 59, 27, 49,
      26, 35, 32, 22, 50, 22
    ]
    c.fillStyle = D ? lin(c, 26, 22, 72, 79, [0, "#fde7d7", 0.55, "#f5cab2", 1, "#e5b59b"]) : "#f6cdb6"
    path(c, casseFacePts)
    c.fill()

    // ---- warm rosy coral-pink blush across her cheeks and nose bridge
    c.fillStyle = rad(c, 33, 57, 9.5, [0, mood === "hot" ? "rgba(240,100,90,0.48)" : "rgba(235,128,112,0.34)", 1, "rgba(235,128,112,0)"])
    c.beginPath(); c.arc(33, 57, 9.5, 0, Math.PI * 2); c.fill()
    c.fillStyle = rad(c, 67, 57, 9.5, [0, mood === "hot" ? "rgba(240,100,90,0.48)" : "rgba(235,128,112,0.34)", 1, "rgba(235,128,112,0)"])
    c.beginPath(); c.arc(67, 57, 9.5, 0, Math.PI * 2); c.fill()
    if (D) {
      c.fillStyle = rad(c, 50, 56, 6, [0, "rgba(235,132,115,0.22)", 1, "rgba(235,132,115,0)"])
      c.beginPath(); c.arc(50, 56, 6, 0, Math.PI * 2); c.fill()
      c.strokeStyle = "rgba(130,80,62,0.48)"; c.lineWidth = 1.2
      c.beginPath()
      c.moveTo(27.5, 52)
      c.bezierCurveTo(28.5, 63, 35, 72, 44, 77.5)
      c.quadraticCurveTo(50, 80.2, 56, 77.5)
      c.bezierCurveTo(65, 72, 71.5, 63, 72.5, 52)
      c.stroke()
    }

    // ---- big, warm, expressive hazel-green Disney-style eyes
    var eyeY = 48.5
    function drawCasseEye(cx, isLeft) {
      var s = isLeft ? -1 : 1
      if (mood === "sleeping" || lid < 0.25) {
        c.strokeStyle = "#2d170e"; c.lineWidth = D ? 2.0 : 3.2
        c.beginPath()
        c.arc(cx, eyeY - 1, 7.2, Math.PI * 0.14, Math.PI * 0.86)
        c.stroke()
        return
      }

      var open = (mood === "bored" ? 0.64 : mood === "happy" || mood === "vibing" ? 1.0 : 0.90) * lid
      var w = 8.6, topH = 7.2 * open, botH = 5.2 * open

      c.save()
      c.beginPath()
      c.moveTo(cx - w * s, eyeY + 1.2)
      c.bezierCurveTo(cx - 4.5 * s, eyeY - topH, cx + 3.5 * s, eyeY - topH - 0.8, cx + w * s, eyeY - 0.4)
      c.bezierCurveTo(cx + 4.5 * s, eyeY + botH, cx - 3.5 * s, eyeY + botH + 0.5, cx - w * s, eyeY + 1.2)
      c.closePath()
      c.fillStyle = D ? lin(c, 0, eyeY - topH, 0, eyeY + botH, [0, "#ece4df", 0.35, "#ffffff", 1, "#ffffff"]) : "#ffffff"
      c.fill()
      c.clip()

      var gx = Math.max(-1, Math.min(1, gaze)) * 2.1
      var ix = cx + (mood === "smug" ? 0.4 : 0.1) + gx, iy = eyeY + 0.2, ir = 5.6
      c.fillStyle = D ? rad(c, ix, iy + 1.0, ir, [0, "#a8c78a", 0.45, "#6b8f5c", 0.82, "#3f5936", 1, "#263820"]) : "#6b8f5c"
      c.beginPath(); c.arc(ix, iy, ir, 0, Math.PI * 2); c.fill()

      c.fillStyle = "#1c120d"
      c.beginPath(); c.arc(ix + 0.1, iy, 2.6, 0, Math.PI * 2); c.fill()

      if (D) {
        c.fillStyle = "rgba(255,255,255,0.96)"
        c.beginPath(); c.arc(ix - 1.7, iy - 1.8, 1.6, 0, Math.PI * 2); c.fill()
        c.fillStyle = "rgba(255,255,255,0.70)"
        c.beginPath(); c.arc(ix + 1.9, iy + 1.7, 0.8, 0, Math.PI * 2); c.fill()
      }
      c.restore()

      c.fillStyle = "#26130b"
      c.beginPath()
      c.moveTo(cx - w * s, eyeY + 1.4)
      c.bezierCurveTo(cx - 4.5 * s, eyeY - topH - 1.0, cx + 3.8 * s, eyeY - topH - 1.8, cx + (w + 0.8) * s, eyeY - 0.6)
      c.lineTo(cx + (w + 2.2) * s, eyeY - 2.0)
      c.bezierCurveTo(cx + 4.2 * s, eyeY - topH + 0.8, cx - 4.0 * s, eyeY - topH + 1.2, cx - w * s, eyeY + 1.4)
      c.closePath()
      c.fill()

      if (D) {
        c.strokeStyle = "rgba(95,55,40,0.55)"; c.lineWidth = 1.0
        c.beginPath()
        c.moveTo(cx + w * s, eyeY - 0.2)
        c.quadraticCurveTo(cx + 1.5 * s, eyeY + botH + 0.4, cx - 4.5 * s, eyeY + botH - 0.2)
        c.stroke()
      }
    }

    drawCasseEye(37.8, true)
    drawCasseEye(62.2, false)

    // ---- soft, warm dark-brown eyebrows (gently curved without spiky outer corners)
    function drawCasseBrow(cx, isLeft) {
      var s = isLeft ? -1 : 1
      var innerLift = mood === "sleeping" ? -0.5 : (mood === "happy" || mood === "vibing" || mood === "smug") ? 1.2 : 0.2
      var archLift = mood === "sleeping" ? -1.0 : (isLeft && mood === "smug") ? 1.4 : 0.6
      var ix = cx - 7.0 * s, iy = eyeY - 8.2 - innerLift
      var px = cx + 0.8 * s, py = eyeY - 11.4 - archLift
      var ox = cx + 9.2 * s, oy = eyeY - 7.6

      c.fillStyle = "#3b1d11"
      c.beginPath()
      c.moveTo(ix, iy)
      c.quadraticCurveTo(px, py - 1.4, ox, oy)
      c.quadraticCurveTo(px, py + 0.8, ix, iy + 2.0)
      c.closePath()
      c.fill()
    }
    drawCasseBrow(37.8, true)
    drawCasseBrow(62.2, false)

    // ---- FULL, thick side-swept chestnut bangs sweeping low across her forehead (matching Drawing 2!)
    var casseBangsPts = [
      36, 23,
      29, 29, 24, 38, 25, 50,
      23, 58, 18, 63, 12, 60,
      7, 52, 8, 36, 12, 22,
      18, 9, 28, 5, 42, 4,
      64, 3, 86, 14, 91, 36,
      93, 49, 86, 60, 77, 62,
      72, 54, 74, 46, 68, 41,
      57, 38, 45, 33, 36, 23
    ]
    c.fillStyle = lin(c, 15, 4, 86, 62, [0, "#7c442b", 0.5, "#542a18", 1, "#33170c"])
    path(c, casseBangsPts)
    c.fill()

    // feathery forehead bang layers dipping softly toward her brows
    c.fillStyle = "#562b19"
    path(c, [
      36, 20,
      43, 28, 54, 34, 66, 38,
      60, 39, 51, 36, 44, 31,
      43, 35, 39, 31, 35, 25,
      32, 31, 28, 36, 25, 39,
      26, 32, 30, 25, 36, 20
    ])
    c.fill()

    if (D) {
      // warm auburn/golden-chestnut glossy highlight ribbons in her hair
      c.strokeStyle = "rgba(188,118,84,0.62)"; c.lineWidth = 2.0
      c.beginPath()
      c.moveTo(40, 10); c.bezierCurveTo(60, 10, 78, 20, 84, 40)
      c.moveTo(20, 18); c.bezierCurveTo(14, 28, 13, 40, 15, 52)
      c.stroke()
      c.strokeStyle = "rgba(218,150,114,0.48)"; c.lineWidth = 1.4
      c.beginPath()
      c.moveTo(39, 17); c.bezierCurveTo(53, 22, 66, 29, 75, 42)
      c.stroke()
    }

    // ---- cute button nose with soft warm underside & creamy tip highlight
    if (D) {
      c.fillStyle = "rgba(180,115,92,0.36)"
      path(c, [46.5, 58.2,  48.5, 60.5, 51.5, 60.5, 53.5, 58.2,  51.5, 59.0, 48.5, 59.0, 46.5, 58.2])
      c.fill()
      c.strokeStyle = "rgba(135,78,60,0.65)"; c.lineWidth = 1.15
      c.beginPath()
      c.moveTo(47.2, 58.5); c.quadraticCurveTo(50, 60.4, 52.8, 58.5)
      c.stroke()
      c.fillStyle = "rgba(255,248,242,0.72)"
      c.beginPath(); c.arc(50, 56.8, 1.6, 0, Math.PI * 2); c.fill()
    }

    // ---- warm rosy-terracotta smiling lips
    if (mood === "happy" || mood === "vibing" || mood === "smug") {
      var openAmt = mood === "smug" ? 0.62 : 1.0
      c.fillStyle = "#542224"
      path(c, [41.5, 65.5,  46, 66.2, 54, 66.2, 58.5, 65.2,  56.5, 65.5 + 8.2 * openAmt, 43.5, 65.5 + 8.2 * openAmt, 41.5, 65.5])
      c.fill()
      if (D) {
        c.fillStyle = "#fbf9f6"
        path(c, [43.2, 66.0,  47, 66.5, 53, 66.5, 56.8, 65.8,  55.5, 66.0 + 3.0 * openAmt, 44.5, 66.0 + 3.0 * openAmt, 43.2, 66.0])
        c.fill()
        if (openAmt > 0.8) {
          c.fillStyle = "#d97570"
          path(c, [46, 71.2,  48.5, 70.0, 51.5, 70.0, 54, 71.2,  52, 73.2, 48, 73.2, 46, 71.2])
          c.fill()
        }
      }
      c.fillStyle = "#c46860"
      path(c, [41.0, 65.6,  44.5, 63.8, 47.8, 63.6, 50, 64.4,  52.2, 63.5, 55.5, 63.7, 59.0, 65.2,
               55.0, 66.4, 45.0, 66.4, 41.0, 65.6])
      c.fill()
      c.strokeStyle = "#cc7068"; c.lineWidth = D ? 1.8 : 2.4
      c.beginPath(); c.moveTo(41.8, 66.0); c.bezierCurveTo(44.5, 66.5 + 8.8 * openAmt, 55.5, 66.5 + 8.6 * openAmt, 58.2, 65.6); c.stroke()
      if (D) {
        c.strokeStyle = "rgba(150,85,70,0.50)"; c.lineWidth = 1.1
        c.beginPath()
        c.moveTo(40.2, 64.2); c.quadraticCurveTo(39.5, 65.8, 40.8, 67.0)
        c.moveTo(59.8, 63.8); c.quadraticCurveTo(60.5, 65.4, 59.2, 66.6)
        c.stroke()
      }
    } else if (mood === "hot") {
      c.fillStyle = "#6e2c2e"
      c.beginPath(); c.ellipse(46, 65.5, 8, 6.2); c.fill()
      c.strokeStyle = "#c46860"; c.lineWidth = 1.8
      c.stroke()
    } else {
      c.fillStyle = "#d67a72"
      path(c, [42.0, 66.8,  45.5, 64.8, 48.0, 64.5, 50, 65.2,  52.0, 64.4, 55.0, 64.6, 58.5, 66.2,
               55.5, 69.5, 45.0, 69.6, 42.0, 66.8])
      c.fill()
      c.strokeStyle = "#8f423c"; c.lineWidth = D ? 1.3 : 2.0
      c.beginPath(); c.moveTo(41.8, 66.6); c.quadraticCurveTo(50.2, 68.2, 58.6, 66.0); c.stroke()
    }
  }

  // =========================================================================
  // Shared renderer for Vesper, Momo, Sera, Roxy, Lilith
  // =========================================================================
  function paintGirl(c, D, cfg) {
    if (backdrop) {
      c.fillStyle = rad(c, 50, 48, 52, [0, cfg.glow0, 0.6, cfg.glow1, 1, "rgba(0,0,0,0)"])
      c.beginPath(); c.arc(50, 48, 52, 0, Math.PI * 2); c.fill()
    }

    // ---- back hair / buns / ponytail / twin-tails
    if (cfg.hairStyle === "twintails") {
      // Momo's fluffy pastel-pink twin-tails
      c.fillStyle = lin(c, 10, 12, 90, 96, [0, cfg.hair0, 0.5, cfg.hair1, 1, cfg.hair2])
      path(c, [24, 24,  10, 34, 4, 62, 7, 88,  16, 94, 24, 84, 24, 58,  26, 42, 26, 32, 24, 24])
      c.fill()
      path(c, [76, 24,  90, 34, 96, 62, 93, 88,  84, 94, 76, 84, 76, 58,  74, 42, 74, 32, 76, 24])
      c.fill()
      c.beginPath(); c.ellipse(50, 34, 34, 24, 0, 0, Math.PI * 2); c.fill()
    } else if (cfg.hairStyle === "ponytail") {
      // Sera's high wavy ponytail swept up & cascading to the right
      c.fillStyle = lin(c, 45, 2, 96, 86, [0, cfg.hair0, 0.5, cfg.hair1, 1, cfg.hair2])
      path(c, [54, 12,  74, 4, 94, 18, 95, 42,  92, 58, 97, 74, 86, 86,  78, 72, 76, 52, 70, 34,  64, 24, 58, 18, 54, 12])
      c.fill()
      c.beginPath(); c.ellipse(50, 34, 32, 24, 0, 0, Math.PI * 2); c.fill()
    } else if (cfg.hairStyle === "buns") {
      // Roxy's split-dye messy space buns + back hair
      c.fillStyle = cfg.hair0
      c.beginPath(); c.arc(22, 16, 13.5, 0, Math.PI * 2); c.fill()
      c.fillStyle = cfg.hair1
      c.beginPath(); c.arc(78, 16, 13.5, 0, Math.PI * 2); c.fill()
      c.fillStyle = cfg.hair0
      path(c, [50, 12,  32, 12, 14, 26, 12, 54,  10, 74, 18, 86, 28, 80,  32, 54, 42, 34, 50, 12])
      c.fill()
      c.fillStyle = cfg.hair1
      path(c, [50, 12,  68, 12, 86, 26, 88, 54,  90, 74, 82, 86, 72, 80,  68, 54, 58, 34, 50, 12])
      c.fill()
    } else if (cfg.hairStyle === "updo") {
      // Lilith's sleek dark-red high updo bun + sleek crown
      c.fillStyle = lin(c, 32, 2, 68, 32, [0, cfg.hair0, 1, cfg.hair2])
      c.beginPath(); c.ellipse(50, 12, 17, 11, 0, 0, Math.PI * 2); c.fill()
      c.strokeStyle = cfg.hair2; c.lineWidth = 1.4; c.stroke()
      c.fillStyle = lin(c, 18, 14, 82, 66, [0, cfg.hair0, 0.5, cfg.hair1, 1, cfg.hair2])
      c.beginPath(); c.ellipse(50, 37, 30, 24, 0, 0, Math.PI * 2); c.fill()
    } else {
      // Vesper's long sleek silver-white hair
      c.fillStyle = lin(c, 15, 6, 85, 98, [0, cfg.hair0, 0.5, cfg.hair1, 1, cfg.hair2])
      var backEnd = showShoulders ? 100 : 84
      path(c, [24, 8,  50, 2, 84, 10, 88, 40,  90, 62, 86, 82, 82, backEnd,  50, backEnd, 18, backEnd, 14, 82,  10, 62, 12, 40, 14, 18, 24, 8])
      c.fill()
      if (cfg.rimColor) {
        c.strokeStyle = cfg.rimColor; c.lineWidth = D ? 1.8 : 2.6; c.stroke()
      }
    }

    // ---- head extras behind bangs (horns / bunny-cat ears)
    if (showHeadExtras && cfg.horns) {
      c.fillStyle = "#22182b"; c.strokeStyle = "#c84bff"; c.lineWidth = D ? 1.1 : 1.5
      // left curved horn
      path(c, [27, 22,  16, 15, 14, 6, 22, 2,  20, 8, 25, 13, 33, 17,  31, 20, 29, 21, 27, 22])
      c.fill(); c.stroke()
      // right curved horn
      path(c, [73, 22,  84, 15, 86, 6, 78, 2,  80, 8, 75, 13, 67, 17,  69, 20, 71, 21, 73, 22])
      c.fill(); c.stroke()
    }
    if (showHeadExtras && cfg.ears) {
      function drawEar(side) {
        c.fillStyle = cfg.hair0; c.strokeStyle = cfg.hair2; c.lineWidth = D ? 1.2 : 1.6
        c.beginPath()
        c.moveTo(50 + side * 14, 20)
        c.bezierCurveTo(50 + side * 18, 4, 50 + side * 32, 0, 50 + side * 34, 14)
        c.bezierCurveTo(50 + side * 33, 22, 50 + side * 26, 26, 50 + side * 22, 24)
        c.closePath(); c.fill(); c.stroke()
        c.fillStyle = "#ff78b8"
        c.beginPath()
        c.moveTo(50 + side * 17, 19)
        c.bezierCurveTo(50 + side * 20, 8, 50 + side * 29, 6, 50 + side * 30, 14)
        c.bezierCurveTo(50 + side * 28, 19, 50 + side * 23, 21, 50 + side * 17, 19)
        c.closePath(); c.fill()
      }
      drawEar(-1); drawEar(1)
    }

    // ---- neck & portrait shoulders/outfits
    c.fillStyle = D ? lin(c, 42, 70, 58, 92, [0, cfg.skin0, 1, cfg.skin2]) : cfg.skin1
    if (showShoulders) {
      path(c, [14, 100,  16, 90, 26, 85, 42, 82,  42, 70, 58, 70, 58, 82,  74, 85, 84, 90, 86, 100,  60, 100, 40, 100, 14, 100])
      c.fill()
      if (D) {
        c.fillStyle = "rgba(80,45,45,0.16)"
        path(c, [42, 72,  46, 79, 54, 79, 58, 72,  55, 81, 45, 81, 42, 72]); c.fill()
        c.strokeStyle = cfg.shadowLine; c.lineWidth = 1.0
        c.beginPath()
        c.moveTo(30, 87.5); c.quadraticCurveTo(40, 89.0, 46, 86.2)
        c.moveTo(70, 87.5); c.quadraticCurveTo(60, 89.0, 54, 86.2)
        c.moveTo(50, 95); c.lineTo(50, 100)
        c.stroke()
      }
      if (cfg.portraitOutfit === "vesper") {
        // black choker with violet/silver O-ring + strappy lingerie
        c.fillStyle = "#16121b"
        c.fillRect(40, 79.5, 20, 4.2)
        c.strokeStyle = "#d8c8eb"; c.lineWidth = 1.3
        c.beginPath(); c.arc(50, 82.4, 2.3, 0, Math.PI * 2); c.stroke()
        c.strokeStyle = "#16121b"; c.lineWidth = D ? 2.2 : 3.0
        c.beginPath()
        c.moveTo(35, 83.5); c.lineTo(31, 100)
        c.moveTo(65, 83.5); c.lineTo(69, 100)
        c.moveTo(41, 83.5); c.lineTo(48, 97)
        c.moveTo(59, 83.5); c.lineTo(52, 97)
        c.stroke()
        c.fillStyle = "#1b1424"
        path(c, [24, 100,  31, 93, 47, 96, 48.5, 100,  36, 100, 24, 100]); c.fill()
        path(c, [76, 100,  69, 93, 53, 96, 51.5, 100,  64, 100, 76, 100]); c.fill()
      } else if (cfg.portraitOutfit === "momo") {
        // bell choker + frilly maid bodice
        c.fillStyle = "#1b161c"
        c.fillRect(40, 79.5, 20, 3.8)
        c.fillStyle = "#ffd34d"; c.strokeStyle = "#8a6216"; c.lineWidth = 0.8
        c.beginPath(); c.arc(50, 84.5, 2.7, 0, Math.PI * 2); c.fill(); c.stroke()
        c.fillStyle = "#ffffff"
        path(c, [24, 100,  32, 90, 42, 93, 50, 96,  58, 93, 68, 90, 76, 100,  58, 100, 42, 100, 24, 100]); c.fill()
        c.fillStyle = "#ff5ca8"
        path(c, [30, 100,  35, 93, 47, 96, 49, 100,  38, 100, 30, 100]); c.fill()
        path(c, [70, 100,  65, 93, 53, 96, 51, 100,  62, 100, 70, 100]); c.fill()
      } else if (cfg.portraitOutfit === "sera") {
        // cropped coral & cyan sports bra
        c.fillStyle = "#38e8ff"
        path(c, [25, 100,  32, 85, 38, 84, 44, 95,  50, 96, 56, 95, 62, 84,  68, 85, 75, 100,  58, 100, 42, 100, 25, 100]); c.fill()
        c.fillStyle = "#ff6b6b"
        path(c, [28, 100,  35, 91, 46, 95, 50, 96,  54, 95, 65, 91, 72, 100,  56, 100, 44, 100, 28, 100]); c.fill()
      } else if (cfg.portraitOutfit === "roxy") {
        // studded choker + black mesh over neon-pink bralette
        c.fillStyle = "#16131a"; c.fillRect(40, 79.5, 20, 4.0)
        c.fillStyle = "#e0dce8"
        for (var st = 42; st <= 58; st += 4) { c.beginPath(); c.arc(st, 81.5, 0.9, 0, Math.PI * 2); c.fill() }
        c.fillStyle = "#ff2ea6"
        path(c, [26, 100,  34, 93, 48, 96, 50, 98,  52, 96, 66, 93, 74, 100,  56, 100, 44, 100, 26, 100]); c.fill()
        c.strokeStyle = "rgba(22,18,26,0.72)"; c.lineWidth = 1.0
        c.beginPath()
        for (var mx = 22; mx <= 78; mx += 7) { c.moveTo(mx, 87); c.lineTo(mx - 8, 100); c.moveTo(mx - 8, 87); c.lineTo(mx, 100) }
        c.stroke()
      } else if (cfg.portraitOutfit === "lilith") {
        // unbuttoned crisp white blouse + crimson lace bra
        c.fillStyle = "#b0152e"
        path(c, [33, 100,  38, 93, 49, 97, 51, 97,  62, 93, 67, 100,  54, 100, 46, 100, 33, 100]); c.fill()
        c.fillStyle = "#f4f2f5"; c.strokeStyle = "#cfc8d4"; c.lineWidth = 1.0
        path(c, [14, 100,  16, 90, 28, 84, 38, 82,  45, 94, 48, 100, 30, 100,  22, 100, 18, 100, 14, 100]); c.fill(); c.stroke()
        path(c, [86, 100,  84, 90, 72, 84, 62, 82,  55, 94, 52, 100, 70, 100,  78, 100, 82, 100, 86, 100]); c.fill(); c.stroke()
      }
    } else {
      path(c, [43, 70,  43, 78, 42, 85, 40, 89,  46, 92, 54, 92, 60, 89,  58, 85, 57, 78, 57, 70,  52, 70, 48, 70, 43, 70])
      c.fill()
    }

    // ---- face silhouette
    c.fillStyle = D ? lin(c, 28, 24, 70, 78, [0, cfg.skin0, 0.6, cfg.skin1, 1, cfg.skin2]) : cfg.skin1
    path(c, [50, 23,  66, 23, 72, 35, 71, 49,  70, 58, 65, 65, 59, 71,  54.5, 75.5, 51.8, 77.5, 50, 77.8,
             48.2, 77.5, 45.5, 75.5, 41, 71,  35, 65, 30, 58, 29, 49,  28, 35, 34, 23, 50, 23])
    c.fill()
    if (D) {
      c.strokeStyle = cfg.jawStroke; c.lineWidth = 1.1
      c.beginPath()
      c.moveTo(33, 60); c.bezierCurveTo(38, 69, 46, 77.4, 50, 77.8); c.bezierCurveTo(54, 77.4, 62, 69, 67, 60)
      c.stroke()
    }

    // ---- cheek blush
    var ba = (mood === "hot" || mood === "happy") ? 0.52 : (cfg.baseBlush || 0.28)
    c.fillStyle = rad(c, 34.5, 57, 9.0, [0, "rgba(" + cfg.blushRgb + "," + ba + ")", 1, "rgba(" + cfg.blushRgb + ",0)"])
    c.beginPath(); c.arc(34.5, 57, 9.0, 0, Math.PI * 2); c.fill()
    c.fillStyle = rad(c, 65.5, 57, 9.0, [0, "rgba(" + cfg.blushRgb + "," + ba + ")", 1, "rgba(" + cfg.blushRgb + ",0)"])
    c.beginPath(); c.arc(65.5, 57, 9.0, 0, Math.PI * 2); c.fill()

    // ---- eyes
    var eyeY = 48.0
    function drawGirlEye(cx, isLeft) {
      var s = isLeft ? -1 : 1
      if (mood === "sleeping" || lid < 0.25) {
        c.strokeStyle = cfg.lashColor; c.lineWidth = D ? 2.0 : 3.0
        c.beginPath()
        c.moveTo(cx - 6.6 * s, eyeY + 1.8)
        c.quadraticCurveTo(cx, eyeY + 4.8, cx + 8.0 * s, eyeY + 0.4)
        c.stroke()
        return
      }
      if (mood === "happy" && !isLeft && cfg.winkHappy) {
        c.strokeStyle = cfg.lashColor; c.lineWidth = D ? 2.1 : 3.0
        c.beginPath()
        c.moveTo(cx - 6.6 * s, eyeY + 1.0)
        c.quadraticCurveTo(cx + 0.4 * s, eyeY - 3.6, cx + 8.2 * s, eyeY - 0.4)
        c.stroke()
        return
      }
      var open = (mood === "bored" ? 0.62 : mood === "hot" ? 0.68 : mood === "smug" ? 0.78 : 0.94) * (cfg.roundEyes ? 1.12 : 1.0) * lid
      var w = cfg.roundEyes ? 8.2 : 8.0
      var topH = 5.8 * open, botH = 4.2 * open

      c.save()
      c.beginPath()
      c.moveTo(cx - w * s, eyeY + 1.4)
      c.bezierCurveTo(cx - 3.4 * s, eyeY - topH, cx + 3.0 * s, eyeY - topH - 1.0, cx + (w + 0.4) * s, eyeY - 1.2)
      c.bezierCurveTo(cx + 4.0 * s, eyeY + botH, cx - 2.6 * s, eyeY + botH + 0.8, cx - w * s, eyeY + 1.4)
      c.closePath()
      c.fillStyle = "#ffffff"; c.fill(); c.clip()

      var gx = Math.max(-1, Math.min(1, gaze)) * 2.0
      var ix = cx + gx, iy = eyeY - 0.1, ir = cfg.roundEyes ? 5.3 : 4.8
      c.fillStyle = D ? rad(c, ix, iy + 0.6, ir, [0, cfg.eye0, 0.55, cfg.eye1, 1, cfg.eye2]) : cfg.eye1
      c.beginPath(); c.arc(ix, iy, ir, 0, Math.PI * 2); c.fill()
      c.fillStyle = "#0e0c12"
      c.beginPath(); c.arc(ix, iy, (mood === "hot" || mood === "happy") ? 2.4 : 2.0, 0, Math.PI * 2); c.fill()
      if (D) {
        c.fillStyle = "rgba(255,255,255,0.95)"
        c.beginPath(); c.arc(ix - 1.5, iy - 1.4, cfg.roundEyes ? 1.65 : 1.35, 0, Math.PI * 2); c.fill()
        c.fillStyle = "rgba(255,255,255,0.70)"
        c.beginPath(); c.arc(ix + 1.6, iy + 1.4, 0.8, 0, Math.PI * 2); c.fill()
      }
      c.restore()

      // upper lash
      c.fillStyle = cfg.lashColor
      c.beginPath()
      c.moveTo(cx - (w + 0.4) * s, eyeY + 1.4)
      c.bezierCurveTo(cx - 3.4 * s, eyeY - topH - 1.0, cx + 3.2 * s, eyeY - topH - 2.0, cx + (w + 1.0) * s, eyeY - 1.2)
      c.lineTo(cx + (w + 2.8) * s, eyeY - 2.8)
      c.bezierCurveTo(cx + 4.2 * s, eyeY - topH + 0.8, cx - 3.0 * s, eyeY - topH + 1.2, cx - (w + 0.4) * s, eyeY + 1.4)
      c.closePath(); c.fill()
    }
    drawGirlEye(38.6, true)
    drawGirlEye(61.4, false)

    // ---- eyebrows
    function drawGirlBrow(cx, isLeft) {
      var s = isLeft ? -1 : 1
      var arch = (isLeft && mood === "smug" ? 1.8 : mood === "happy" ? 1.2 : 0.4)
      c.strokeStyle = cfg.browColor; c.lineWidth = D ? 1.8 : 2.5
      c.beginPath()
      c.moveTo(cx - 6.6 * s, eyeY - (cfg.roundEyes ? 7.2 : 5.6))
      c.quadraticCurveTo(cx + 1.0 * s, eyeY - 10.6 - arch, cx + 8.8 * s, eyeY - 6.8)
      c.stroke()
    }
    drawGirlBrow(38.6, true)
    drawGirlBrow(61.4, false)

    // ---- glasses (Lilith's low-perched secretary frames, or Roxy's heart shades in vibing)
    if (cfg.glasses) {
      var gy = (mood === "smug" || mood === "hot") ? 51.0 : 48.8
      c.strokeStyle = "#1b141c"; c.lineWidth = D ? 1.5 : 2.2
      c.fillStyle = "rgba(255,245,250,0.16)"
      c.beginPath()
      c.roundedRect(28.5, gy - 4.5, 18.5, 9.2, 2.0, 2.0)
      c.roundedRect(53.0, gy - 4.5, 18.5, 9.2, 2.0, 2.0)
      c.fill(); c.stroke()
      c.beginPath(); c.moveTo(47.0, gy - 1.5); c.quadraticCurveTo(50, gy - 3.0, 53.0, gy - 1.5); c.stroke()
    }
    if (cfg.heartShades && mood === "vibing") {
      function heartLens(cx) {
        c.fillStyle = "rgba(255,46,166,0.78)"; c.strokeStyle = "#16131a"; c.lineWidth = D ? 1.5 : 2.2
        c.beginPath()
        c.moveTo(cx, 57.5)
        c.bezierCurveTo(cx - 10, 51.5, cx - 10, 44.5, cx - 4.5, 44.5)
        c.bezierCurveTo(cx - 1.5, 44.5, cx, 46.8, cx, 48.0)
        c.bezierCurveTo(cx, 46.8, cx + 1.5, 44.5, cx + 4.5, 44.5)
        c.bezierCurveTo(cx + 10, 44.5, cx + 10, 51.5, cx, 57.5)
        c.closePath(); c.fill(); c.stroke()
      }
      c.strokeStyle = "#16131a"; c.lineWidth = 2.0
      c.beginPath(); c.moveTo(46, 49); c.lineTo(54, 49); c.stroke()
      heartLens(38.0); heartLens(62.0)
    }

    // ---- front bangs / framing strands
    if (cfg.bangStyle === "sharp") {
      c.fillStyle = lin(c, 16, 4, 84, 62, [0, cfg.hair0, 0.55, cfg.hair1, 1, cfg.hair2])
      path(c, [50, 6,  72, 6, 86, 20, 88, 44,  86, 60, 78, 70, 72, 62,  73, 44, 66, 30, 58, 40,
               54, 28, 49, 43, 45, 29, 38, 40,  32, 30, 27, 46, 28, 62,  22, 70, 14, 60, 12, 44,  14, 20, 28, 6, 50, 6])
      c.fill()
    } else if (cfg.bangStyle === "split") {
      // Roxy's split-dye pink/black choppy bangs
      c.fillStyle = cfg.hair0
      path(c, [50, 7,  30, 7, 14, 20, 12, 44,  14, 64, 22, 70, 28, 60,  28, 42, 34, 30, 40, 40,  46, 32, 50, 40, 50, 7])
      c.fill()
      c.fillStyle = cfg.hair1
      path(c, [50, 7,  70, 7, 86, 20, 88, 44,  86, 64, 78, 70, 72, 60,  72, 42, 66, 30, 60, 40,  54, 32, 50, 40, 50, 7])
      c.fill()
    } else if (cfg.bangStyle === "updo") {
      // Lilith's swept dark-red bangs + loose cheek-framing curls
      c.fillStyle = lin(c, 18, 12, 82, 68, [0, cfg.hair0, 1, cfg.hair2])
      path(c, [50, 15,  72, 15, 84, 28, 82, 46,  78, 66, 72, 72, 71, 56,  71, 38, 62, 28, 50, 26,
               38, 28, 29, 38, 29, 56,  28, 72, 22, 66, 18, 46,  16, 28, 28, 15, 50, 15])
      c.fill()
    } else if (cfg.bangStyle === "sport") {
      // Sera's swept-back sporty bangs with loose front wisps
      c.fillStyle = lin(c, 20, 10, 80, 52, [0, cfg.hair0, 1, cfg.hair2])
      path(c, [50, 13,  74, 14, 83, 30, 78, 52,  72, 48, 71, 32, 58, 26,  49, 35, 44, 27, 30, 32,  28, 48, 22, 52, 17, 30,  26, 14, 50, 13])
      c.fill()
    } else {
      // Momo's soft straight/feathered bangs
      c.fillStyle = lin(c, 16, 10, 84, 62, [0, cfg.hair0, 0.6, cfg.hair1, 1, cfg.hair2])
      path(c, [50, 12,  74, 13, 84, 28, 82, 54,  76, 66, 70, 56, 71, 38,  60, 35, 52, 38, 46, 35,  36, 38, 29, 38, 30, 56,  24, 66, 18, 54, 16, 28,  26, 13, 50, 12])
      c.fill()
    }

    // ---- delicate nose
    if (D) {
      c.strokeStyle = cfg.jawStroke; c.lineWidth = 1.1
      c.beginPath(); c.moveTo(49.0, 55.2); c.lineTo(48.0, 58.0); c.lineTo(51.0, 58.6); c.stroke()
    }

    // ---- lips
    if (mood === "happy" || mood === "vibing") {
      c.fillStyle = "#2b1218"
      path(c, [42.8, 64.8,  47.5, 63.6, 52.5, 63.6, 57.2, 64.8,  55.0, 70.6, 45.0, 70.6, 42.8, 64.8])
      c.fill()
      if (D) {
        c.fillStyle = "#f9f7f5"
        path(c, [44.8, 65.0,  47.5, 64.5, 52.5, 64.5, 55.2, 65.0,  54.0, 66.8, 46.0, 66.8, 44.8, 65.0])
        c.fill()
      }
      c.fillStyle = cfg.lipColor
      path(c, [42.4, 65.0,  46.0, 62.5, 50, 63.3, 54.0, 62.5,  57.6, 65.0, 53.5, 65.2, 46.5, 65.2, 42.4, 65.0])
      c.fill()
      c.strokeStyle = cfg.lipColor; c.lineWidth = D ? 1.4 : 2.0
      c.beginPath(); c.moveTo(43.2, 65.4); c.bezierCurveTo(45.5, 71.2, 54.5, 71.2, 56.8, 65.4); c.stroke()
    } else if (mood === "hot") {
      c.fillStyle = "#2b1218"
      path(c, [44.5, 66.0,  47.5, 64.5, 52.5, 64.5, 55.5, 66.0,  53.8, 70.0, 46.2, 70.0, 44.5, 66.0])
      c.fill()
      c.fillStyle = "#e06c86"
      path(c, [47.5, 67.6,  49.5, 66.8, 50.5, 66.8, 52.5, 67.6,  51.6, 69.6, 48.4, 69.6, 47.5, 67.6])
      c.fill()
      c.strokeStyle = cfg.lipColor; c.lineWidth = D ? 1.4 : 2.0
      c.beginPath(); c.moveTo(44.2, 66.2); c.quadraticCurveTo(50, 63.6, 55.8, 66.2); c.quadraticCurveTo(50, 71.2, 44.2, 66.2); c.stroke()
    } else {
      var lift = mood === "smug" ? 1.4 : 0.0
      c.fillStyle = cfg.lipColor
      path(c, [43.5, 66.8,  46.0, 64.2, 50, 64.8, 54.0, 64.2,  56.8, 66.6 - lift, 53.5, 69.0, 46.5, 69.0, 43.5, 66.8])
      c.fill()
      c.strokeStyle = "rgba(35,14,22,0.55)"; c.lineWidth = D ? 1.0 : 1.5
      c.beginPath(); c.moveTo(43.4, 66.6); c.quadraticCurveTo(50, 67.6, 56.8, 66.4 - lift); c.stroke()
    }
  }

  function paintVesper(c, D) {
    paintGirl(c, D, {
      glow0: "rgba(200,75,255,0.28)", glow1: "rgba(130,40,210,0.10)",
      hairStyle: "long", bangStyle: "sharp", horns: true, winkHappy: true,
      hair0: "#f0f2f8", hair1: "#c6cad9", hair2: "#8a90a6", rimColor: "rgba(200,75,255,0.45)",
      skin0: "#f7f2fa", skin1: "#ede4f2", skin2: "#dbd0e3",
      jawStroke: "rgba(65,45,80,0.45)", shadowLine: "rgba(95,70,115,0.45)",
      blushRgb: "195,90,220", baseBlush: 0.20,
      eye0: "#ebaeff", eye1: "#a638eb", eye2: "#4b0e75",
      lashColor: "#140d1a", browColor: "#4b3e57", lipColor: "#2d1133",
      portraitOutfit: "vesper"
    })
  }

  function paintMomo(c, D) {
    paintGirl(c, D, {
      glow0: "rgba(255,92,168,0.28)", glow1: "rgba(220,60,140,0.10)",
      hairStyle: "twintails", bangStyle: "soft", ears: true, roundEyes: true,
      hair0: "#ffc2e2", hair1: "#ff7ec0", hair2: "#d94b96",
      skin0: "#fff3ee", skin1: "#fce4dc", skin2: "#f0ccc2",
      jawStroke: "rgba(155,95,105,0.40)", shadowLine: "rgba(165,105,115,0.42)",
      blushRgb: "255,92,168", baseBlush: 0.42,
      eye0: "#ffb3d9", eye1: "#e64292", eye2: "#85184f",
      lashColor: "#2b1220", browColor: "#b84d82", lipColor: "#e65a96",
      portraitOutfit: "momo"
    })
  }

  function paintSera(c, D) {
    paintGirl(c, D, {
      glow0: "rgba(56,232,255,0.26)", glow1: "rgba(255,107,107,0.10)",
      hairStyle: "ponytail", bangStyle: "sport", winkHappy: true,
      hair0: "#dca058", hair1: "#b57432", hair2: "#7d4816",
      skin0: "#f0be96", skin1: "#dfa275", skin2: "#c78354",
      jawStroke: "rgba(120,68,38,0.45)", shadowLine: "rgba(125,70,40,0.45)",
      blushRgb: "240,105,95", baseBlush: 0.30,
      eye0: "#85f4ff", eye1: "#18b8d4", eye2: "#0a5f70",
      lashColor: "#241710", browColor: "#6e421c", lipColor: "#d4665c",
      portraitOutfit: "sera"
    })
  }

  function paintRoxy(c, D) {
    paintGirl(c, D, {
      glow0: "rgba(255,46,166,0.28)", glow1: "rgba(120,30,180,0.10)",
      hairStyle: "buns", bangStyle: "split", heartShades: true, winkHappy: true,
      hair0: "#ff2ea6", hair1: "#1a171f", hair2: "#110f14",
      skin0: "#f8ede8", skin1: "#eedbd3", skin2: "#ddc3b8",
      jawStroke: "rgba(75,52,65,0.45)", shadowLine: "rgba(95,65,80,0.45)",
      blushRgb: "255,60,155", baseBlush: 0.28,
      eye0: "#ff85cc", eye1: "#d41e88", eye2: "#541046",
      lashColor: "#141017", browColor: "#1a171f", lipColor: "#b81a6d",
      portraitOutfit: "roxy"
    })
  }

  function paintLilith(c, D) {
    paintGirl(c, D, {
      glow0: "rgba(255,59,92,0.28)", glow1: "rgba(180,25,55,0.10)",
      hairStyle: "updo", bangStyle: "updo", glasses: true, winkHappy: true,
      hair0: "#94192d", hair1: "#5e0c1a", hair2: "#33050d",
      skin0: "#faf0ec", skin1: "#f0dfd8", skin2: "#dec6bc",
      jawStroke: "rgba(90,52,55,0.45)", shadowLine: "rgba(110,65,68,0.45)",
      blushRgb: "235,75,100", baseBlush: 0.26,
      eye0: "#f5c864", eye1: "#b87c24", eye2: "#5c390a",
      lashColor: "#1a0c10", browColor: "#4a0b15", lipColor: "#910e24",
      portraitOutfit: "lilith"
    })
  }
}
