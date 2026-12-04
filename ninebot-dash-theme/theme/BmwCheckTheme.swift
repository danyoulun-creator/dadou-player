// Copyright (c) 2026 danyoulun-creator
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

// @ninebot-theme
// id: bmwcheck
// swiftCase: bmwCheck
// kotlinCase: BMW_CHECK
// tier: community
// order: 1090
// name: 宝马自检
// shortTag: 开机自检 · 圆弧表
// subtitle: 宝马风圆弧仪表 · 开机自检扫表 · 模式/功率/音乐多页
// description: 宝马风格深色座舱：左侧大圆弧时速表配蓝白圆标，投屏开始时完整播放一遍开机自检动画（圆标淡入、光弧扫表、故障灯全亮后逐个熄灭、READY 亮起、数据依次浮现）；模式徽标由真实功率等级/氮气/车速推导并带换色过渡，高功率自动切功率页，驻车静止自动切音乐演示页，导航时自动让位。
// author: @danyoulun-creator
// authorUrl: https://github.com/danyoulun-creator
// appearance: dark
// brands: all
// screens: all
// tags: minimal, racing
// entry: drawBmwCheckTheme
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true

// MARK: - Community Theme: BMW Check 宝马自检 (pure vector, Spec v3.2 reactive source)
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// Boot self-check: the theme anchors its timeline to the first frame after a
// ReactiveThemeState snap (stream start / theme switch / >2 s gap), then plays
// the ~2.3 s power-on self-test once: roundel fade-in -> fly to corner badge ->
// gauge sweep to full scale and back -> telltale band lights up and extinguishes
// one by one -> green READY -> data column staggers in -> live main page.
//
// Mode badge (P / C / A / F / X1 / X2) is DERIVED from real signals only:
// TelemetrySnapshot exposes no gear or riding-mode field, so the letter is
// mapped from the live power level (eco/sport/boost/max), the nitro boost
// state and the vehicle speed. GPS-only sessions can only reach P / A.
//
// Pages are state-driven (the theme API has no key/gesture events):
// main (default) -> power page while load output is high -> music demo page
// after 6 s parked. The music page is a visual demo: the API exposes no media
// session data, and the page labels its placeholder content as such.

// MARK: - Cross-frame state (boot anchor, mode & page machines)

public final class BmwCheckState {
    public var startStamp: Double = -1.0
    public var modeCode: Int = -1
    public var prevModeColor: DashColor = DashColor(r: 196.0, g: 204.0, b: 216.0, a: 1.0)
    public var modeChangeStamp: Double = 0.0
    public var page: Int = 0
    public var prevPage: Int = 0
    public var pageChangeStamp: Double = 0.0
    public var parkedSince: Double = -1.0

    public init() {}
}

public let bmwCheckState = BmwCheckState()

// MARK: - Palette & constants

private func makeBmwPalette() -> DashThemePalette {
    return DashThemePalette(
        isDark: true,
        bgPrimary: rgba(0.0, 0.0, 0.0),
        surfaceFill: rgba(16.0, 22.0, 32.0),
        surfaceStroke: rgba(255.0, 255.0, 255.0, 0.12),
        trackFill: rgba(38.0, 44.0, 56.0),
        textPrimary: rgba(240.0, 244.0, 248.0),
        textSecondary: rgba(170.0, 180.0, 196.0),
        textMuted: rgba(120.0, 130.0, 148.0),
        accentPrimary: rgba(90.0, 175.0, 255.0),
        accentSecondary: rgba(30.0, 110.0, 200.0),
        accentWarn: rgba(255.0, 172.0, 0.0),
        accentDanger: rgba(228.0, 34.0, 44.0),
        accentRegen: rgba(42.0, 205.0, 112.0)
    )
}

private let BMW_BLUE = DashColor(r: 38.0, g: 105.0, b: 185.0, a: 1.0)
private let BMW_LBLUE = DashColor(r: 90.0, g: 175.0, b: 255.0, a: 1.0)
private let BMW_MID_BLUE = DashColor(r: 40.0, g: 88.0, b: 186.0, a: 1.0)
private let BMW_STRIPE_SKY = DashColor(r: 86.0, g: 172.0, b: 228.0, a: 1.0)

// MARK: - Mode machine (derived from real telemetry only)

private func bmwModeCode(ctx: DashThemeContext) -> Int {
    let s = ctx.s
    let spd = s.speedKmh
    if s.nitro.isActive {
        return 5
    }
    if ctx.signals.hasPower {
        let lv = ctx.power.level
        if lv == PowerLevel.max {
            return 5
        }
        if lv == PowerLevel.boost {
            return 4
        }
        if lv == PowerLevel.sport {
            return 3
        }
        if lv == PowerLevel.eco {
            return 1
        }
        if lv == PowerLevel.idle {
            return spd < 1.0 ? 0 : 2
        }
        return spd < 1.0 ? 0 : 2
    }
    if spd < 1.0 && s.maxSpeedKmh < 1.0 {
        return 0
    }
    return spd < 1.0 ? 0 : 2
}

private func bmwModeLetter(_ code: Int) -> String {
    if code == 0 {
        return "P"
    }
    if code == 1 {
        return "C"
    }
    if code == 3 {
        return "F"
    }
    if code == 4 {
        return "X1"
    }
    if code == 5 {
        return "X2"
    }
    return "A"
}

private func bmwModeName(_ code: Int) -> String {
    if code == 0 {
        return "PARK"
    }
    if code == 1 {
        return "COMFORT"
    }
    if code == 3 {
        return "SPORT"
    }
    if code == 4 {
        return "BOOST"
    }
    if code == 5 {
        return "MAX"
    }
    return "AUTO"
}

private func bmwModeColor(_ code: Int) -> DashColor {
    if code == 0 {
        return DashColor(r: 196.0, g: 204.0, b: 216.0, a: 1.0)
    }
    if code == 1 {
        return DashColor(r: 64.0, g: 140.0, b: 230.0, a: 1.0)
    }
    if code == 3 {
        return DashColor(r: 255.0, g: 150.0, b: 40.0, a: 1.0)
    }
    if code == 4 {
        return DashColor(r: 255.0, g: 96.0, b: 56.0, a: 1.0)
    }
    if code == 5 {
        return DashColor(r: 236.0, g: 44.0, b: 64.0, a: 1.0)
    }
    return DashColor(r: 120.0, g: 190.0, b: 255.0, a: 1.0)
}

// MARK: - Small vector helpers

private func drawBmwRoundel(canvas: DashCanvas, m: DashScaleMetrics, cx: Double, cy: Double, r: Double, alpha: Double) {
    if alpha <= 0.01 || r < 2.0 {
        return
    }
    canvas.fillCircle(cx: cx, cy: cy, radius: r, color: rgba(14.0, 16.0, 22.0, alpha))
    let ri = r * 0.70
    let blue = DashColor(r: BMW_BLUE.r, g: BMW_BLUE.g, b: BMW_BLUE.b, a: alpha)
    let white = DashColor(r: 225.0, g: 232.0, b: 240.0, a: alpha)
    // Quartered disc via clipRect quadrants (exact circles, no bitmap).
    canvas.save()
    canvas.clipRect(rect: DashRect(x: cx - ri, y: cy - ri, width: ri, height: ri))
    canvas.fillCircle(cx: cx, cy: cy, radius: ri, color: blue)
    canvas.restore()
    canvas.save()
    canvas.clipRect(rect: DashRect(x: cx, y: cy - ri, width: ri, height: ri))
    canvas.fillCircle(cx: cx, cy: cy, radius: ri, color: white)
    canvas.restore()
    canvas.save()
    canvas.clipRect(rect: DashRect(x: cx - ri, y: cy, width: ri, height: ri))
    canvas.fillCircle(cx: cx, cy: cy, radius: ri, color: white)
    canvas.restore()
    canvas.save()
    canvas.clipRect(rect: DashRect(x: cx, y: cy, width: ri, height: ri))
    canvas.fillCircle(cx: cx, cy: cy, radius: ri, color: blue)
    canvas.restore()
    canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 0.0, endDeg: 360.0, color: rgba(130.0, 140.0, 155.0, alpha), lineWidth: mLine(m, 2.0), cap: DashLineCap.butt)
    canvas.drawArc(cx: cx, cy: cy, radius: ri, startDeg: 0.0, endDeg: 360.0, color: rgba(10.0, 12.0, 16.0, alpha), lineWidth: mLine(m, 2.0), cap: DashLineCap.butt)
}

private func drawBmwChip(canvas: DashCanvas, m: DashScaleMetrics, cx: Double, cy: Double, w: Double, label: String, color: DashColor, alpha: Double) {
    if alpha <= 0.01 {
        return
    }
    let h = mHy(m, 34.0)
    let path = DashPath()
    path.addRoundedRect(DashRect(x: cx - w * 0.5, y: cy - h * 0.5, width: w, height: h), mPx(m, 7.0))
    canvas.fillPath(path: path, color: withAlpha(color, alpha * 0.22))
    canvas.drawText(
        text: label, x: cx, y: cy,
        size: mSp(m, 14.0), weight: DashFontWeight.bold, color: withAlpha(color, alpha), align: DashTextAlign.center
    )
}

private func drawBmwTurnChip(canvas: DashCanvas, m: DashScaleMetrics, cx: Double, cy: Double, dirSign: Double, color: DashColor, alpha: Double) {
    if alpha <= 0.01 {
        return
    }
    let w = mWx(m, 46.0)
    let h = mHy(m, 34.0)
    let path = DashPath()
    path.addRoundedRect(DashRect(x: cx - w * 0.5, y: cy - h * 0.5, width: w, height: h), mPx(m, 7.0))
    canvas.fillPath(path: path, color: withAlpha(color, alpha * 0.22))
    let s = mPx(m, 8.0)
    let tri = DashPath()
    tri.moveTo(cx + dirSign * s, cy)
    tri.lineTo(cx - dirSign * s, cy - s)
    tri.lineTo(cx - dirSign * s, cy + s)
    tri.close()
    canvas.fillPath(path: tri, color: withAlpha(color, alpha))
}

// MARK: - Gauge (150deg -> 390deg, 240deg sweep, screen-polar convention)

private func drawBmwGauge(
    canvas: DashCanvas, m: DashScaleMetrics, pal: DashThemePalette,
    cx: Double, cy: Double, r: Double,
    frac: Double, numberText: String, gaugeMax: Double,
    alpha: Double, arcColor: DashColor
) {
    if alpha <= 0.01 {
        return
    }
    let startDeg = 150.0
    let sweepDeg = 240.0
    let lw = mLine(m, 10.0)
    canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: startDeg, endDeg: startDeg + sweepDeg, color: withAlpha(pal.trackFill, alpha), lineWidth: lw, cap: DashLineCap.butt)
    canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: startDeg + sweepDeg * 0.8, endDeg: startDeg + sweepDeg, color: withAlpha(pal.accentDanger, alpha * 0.55), lineWidth: lw, cap: DashLineCap.butt)
    // Ticks every 10 units, majors every 20 with labels.
    var v = 0.0
    while v <= gaugeMax + 0.001 {
        let fr = v / gaugeMax
        let th = (startDeg + sweepDeg * fr) * DASH_PI / 180.0
        let isMajor = dRem(v, 20.0) < 0.001
        let inner = isMajor ? r - mPx(m, 18.0) : r - mPx(m, 13.0)
        let tickColor = v >= gaugeMax * 0.8 ? pal.accentDanger : pal.textPrimary
        canvas.drawLine(
            x1: cx + inner * dCos(th), y1: cy + inner * dSin(th),
            x2: cx + r * dCos(th), y2: cy + r * dSin(th),
            color: withAlpha(tickColor, alpha * (isMajor ? 0.95 : 0.55)),
            width: mLine(m, isMajor ? 3.0 : 2.0), cap: DashLineCap.butt
        )
        if isMajor {
            let lx = cx + (r - mPx(m, 42.0)) * dCos(th)
            let ly = cy + (r - mPx(m, 42.0)) * dSin(th)
            canvas.drawText(
                text: fmt0(v), x: lx, y: ly,
                size: mSp(m, 16.0), weight: DashFontWeight.bold, color: withAlpha(pal.textMuted, alpha), align: DashTextAlign.center, monoDigits: true
            )
        }
        v += 10.0
    }
    let f = dClamp(frac, 0.0, 1.0)
    if f > 0.002 {
        let endDeg = startDeg + sweepDeg * f
        canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: startDeg, endDeg: endDeg, color: withAlpha(arcColor, alpha * 0.30), lineWidth: mLine(m, 20.0), cap: DashLineCap.butt)
        canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: startDeg, endDeg: endDeg, color: withAlpha(arcColor, alpha), lineWidth: lw, cap: DashLineCap.butt)
        let th = endDeg * DASH_PI / 180.0
        canvas.fillCircle(cx: cx + r * dCos(th), cy: cy + r * dSin(th), radius: mPx(m, 8.0), color: withAlpha(pal.textPrimary, alpha))
    }
    let numSize = dMin(mSp(m, 112.0), r * 0.68)
    canvas.drawText(
        text: numberText, x: cx, y: cy - r * 0.14,
        size: numSize, weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, alpha), align: DashTextAlign.center, monoDigits: true
    )
    canvas.drawText(
        text: "km/h", x: cx, y: cy + r * 0.26,
        size: mSp(m, 21.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha), align: DashTextAlign.center
    )
}

// MARK: - Main page (boot self-check + settled live cluster)

private func drawBmwMainPage(
    canvas: DashCanvas, ctx: DashThemeContext, stage: ResponsiveStage, pal: DashThemePalette,
    bootT: Double, modeCode: Int, modeColor: DashColor, modePulse: Double, pageAlpha: Double
) {
    let m = ctx.metrics
    let sp = ctx.screen
    let s = ctx.s
    let workY = sp.topInset
    let navEase = stage.navMixEase
    let booting = bootT < 2.3

    // Background ambience inside the work area (outer canvas stays pure black).
    let wr = stage.workRect
    canvas.fillLinearGradient(
        rect: wr, x1: wr.minX, y1: wr.minY, x2: wr.minX, y2: wr.maxY,
        colors: [rgba(10.0, 13.0, 20.0, 1.0), rgba(6.0, 7.0, 11.0, 1.0)]
    )

    // Gauge geometry (shrinks toward the hero slot when navigation mounts).
    let gx = dLerp(mWx(m, 283.0), stage.upperHeroSlot.rect.midX, navEase)
    let gy = dLerp(mHy(m, 258.0), stage.upperHeroSlot.rect.midY, navEase)
    let gr = dLerp(mPx(m, 172.0), dMin(stage.upperHeroSlot.rect.width, stage.upperHeroSlot.rect.height) * 0.44, navEase)
    canvas.drawRadialGlow(cx: gx, cy: gy, radius: gr * 1.55, innerColor: withAlpha(modeColor, 0.10 * pageAlpha), outerColor: rgba(0.0, 0.0, 0.0, 0.0))

    // Gauge value: boot sweep overrides, then live speed.
    let gaugeMax = dMax(60.0, ceilDouble(dMax(40.0, s.maxScaleKmh) / 20.0) * 20.0)
    var gaugeAlpha = pageAlpha
    var gaugeFrac = dClamp(s.speedKmh / gaugeMax, 0.0, 1.0)
    var gaugeNumber = "\(iMax(0, roundInt(s.speedKmh)))"
    if booting {
        gaugeAlpha = pageAlpha * dClamp((bootT - 0.25) / 0.2, 0.0, 1.0)
        var sweep = 0.0
        if bootT < 0.35 {
            sweep = 0.0
        } else if bootT < 0.85 {
            sweep = smoothstep((bootT - 0.35) / 0.5)
        } else if bootT < 0.9 {
            sweep = 1.0
        } else if bootT < 1.25 {
            sweep = 1.0 - smoothstep((bootT - 0.9) / 0.35)
        } else {
            sweep = 0.0
        }
        if bootT < 1.25 {
            gaugeFrac = sweep
            gaugeNumber = "\(roundInt(sweep * gaugeMax))"
        }
    }
    let arcCol = mixColor(BMW_LBLUE, modeColor, 0.45)
    let hotCol = mixColor(arcCol, pal.accentDanger, dClamp((gaugeFrac - 0.78) / 0.22, 0.0, 1.0))
    drawBmwGauge(
        canvas: canvas, m: m, pal: pal, cx: gx, cy: gy, r: gr,
        frac: gaugeFrac, numberText: gaugeNumber, gaugeMax: gaugeMax,
        alpha: gaugeAlpha, arcColor: hotCol
    )

    // Roundel: boot intro at screen centre, flies to the top-left badge.
    let badgeX = mWx(m, 46.0)
    let badgeY = workY + mHy(m, 22.0)
    let badgeA = pageAlpha * (1.0 - navEase)
    if booting && bootT < 0.35 {
        let k = smoothstep(dClamp(bootT / 0.35, 0.0, 1.0))
        let rr = dLerp(mPx(m, 43.0), mPx(m, 62.0), k)
        drawBmwRoundel(canvas: canvas, m: m, cx: sp.width * 0.5, cy: sp.height * 0.5, r: rr, alpha: pageAlpha * dClamp(bootT / 0.2, 0.0, 1.0))
        let ta = dClamp((bootT - 0.17) / 0.13, 0.0, 1.0)
        if ta > 0.01 {
            canvas.drawText(
                text: "SELF CHECK", x: sp.width * 0.5, y: sp.height * 0.5 + mHy(m, 108.0),
                size: mSp(m, 17.0), weight: DashFontWeight.bold, color: withAlpha(pal.textMuted, ta * pageAlpha), align: DashTextAlign.center
            )
        }
    } else if booting && bootT < 0.6 {
        let k = smoothstep((bootT - 0.35) / 0.25)
        let cxp = dLerp(sp.width * 0.5, badgeX, k)
        let cyp = dLerp(sp.height * 0.5, badgeY, k)
        let rr = dLerp(mPx(m, 62.0), mPx(m, 16.0), k)
        drawBmwRoundel(canvas: canvas, m: m, cx: cxp, cy: cyp, r: rr, alpha: pageAlpha)
    } else {
        drawBmwRoundel(canvas: canvas, m: m, cx: badgeX, cy: badgeY, r: mPx(m, 16.0), alpha: badgeA)
        if badgeA > 0.01 {
            canvas.drawText(
                text: "M5 · 100", x: badgeX + mWx(m, 24.0), y: badgeY,
                size: mSp(m, 16.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, badgeA), align: DashTextAlign.left
            )
        }
    }

    // Telltale band: boot lights everything, then extinguishes chip by chip.
    let chipY = workY + mHy(m, 22.0)
    let chipA = pageAlpha * (1.0 - navEase)
    if booting {
        let allIn = dClamp((bootT - 0.45) / 0.1, 0.0, 1.0)
        // Extinguish order: ENG, BAT, TCS, ABS, BEAM, turnL, turnR from t=1.05, 0.05 apart.
        let offs: [Double] = [1.05, 1.10, 1.15, 1.20, 1.25, 1.30, 1.35]
        var alphas: [Double] = []
        var oi = 0
        while oi < 7 {
            var a = allIn
            if bootT >= offs[oi] {
                a = allIn * dClamp(1.0 - (bootT - offs[oi]) / 0.06, 0.0, 1.0)
            }
            alphas.append(a * chipA)
            oi += 1
        }
        drawBmwChip(canvas: canvas, m: m, cx: mWx(m, 356.0), cy: chipY, w: mWx(m, 54.0), label: "ENG", color: pal.accentDanger, alpha: alphas[0])
        drawBmwChip(canvas: canvas, m: m, cx: mWx(m, 296.0), cy: chipY, w: mWx(m, 54.0), label: "BAT", color: pal.accentDanger, alpha: alphas[1])
        drawBmwChip(canvas: canvas, m: m, cx: mWx(m, 416.0), cy: chipY, w: mWx(m, 54.0), label: "TCS", color: pal.accentWarn, alpha: alphas[2])
        drawBmwChip(canvas: canvas, m: m, cx: mWx(m, 476.0), cy: chipY, w: mWx(m, 54.0), label: "ABS", color: pal.accentWarn, alpha: alphas[3])
        drawBmwChip(canvas: canvas, m: m, cx: mWx(m, 545.0), cy: chipY, w: mWx(m, 62.0), label: "BEAM", color: pal.accentPrimary, alpha: alphas[4])
        drawBmwTurnChip(canvas: canvas, m: m, cx: mWx(m, 180.0), cy: chipY, dirSign: -1.0, color: pal.accentRegen, alpha: alphas[5])
        drawBmwTurnChip(canvas: canvas, m: m, cx: mWx(m, 605.0), cy: chipY, dirSign: 1.0, color: pal.accentRegen, alpha: alphas[6])
    }
    // READY once the self-check clears and the vehicle is parked.
    var readyA = 0.0
    if booting {
        readyA = bootT >= 1.25 ? dClamp((bootT - 1.25) / 0.15, 0.0, 1.0) : 0.0
    } else {
        readyA = modeCode == 0 ? 1.0 : 0.0
    }
    if readyA > 0.01 {
        canvas.drawText(
            text: "READY", x: mWx(m, 610.0), y: chipY,
            size: mSp(m, 18.0), weight: DashFontWeight.bold, color: withAlpha(pal.accentRegen, readyA * chipA), align: DashTextAlign.right
        )
    }

    // Right data column (below the native floating card zone), staggered in after boot.
    let colX = mWx(m, 478.0)
    let colR = mWx(m, 828.0)
    var aMode = pageAlpha
    var aBat = pageAlpha
    var aRange = pageAlpha
    var aTrip = pageAlpha
    var aClock = pageAlpha
    if booting {
        aMode = pageAlpha * dClamp((bootT - 1.25) / 0.12, 0.0, 1.0)
        aBat = pageAlpha * dClamp((bootT - 1.38) / 0.12, 0.0, 1.0)
        aRange = pageAlpha * dClamp((bootT - 1.46) / 0.12, 0.0, 1.0)
        aTrip = pageAlpha * dClamp((bootT - 1.54) / 0.12, 0.0, 1.0)
        aClock = pageAlpha * dClamp((bootT - 1.62) / 0.12, 0.0, 1.0)
    }
    var rowY = mHy(m, 284.0)
    let rowStep = mHy(m, 38.0)
    // Mode row (letter pulses & recolours on change).
    if aMode > 0.01 {
        canvas.drawText(
            text: "模式 MODE", x: colX, y: rowY,
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, aMode), align: DashTextAlign.left
        )
        let letterSize = mSp(m, 27.0) * (1.0 + 0.30 * (1.0 - modePulse))
        canvas.drawText(
            text: bmwModeLetter(modeCode), x: colR - mWx(m, 118.0), y: rowY,
            size: letterSize, weight: DashFontWeight.heavy, color: withAlpha(modeColor, aMode), align: DashTextAlign.right
        )
        canvas.drawText(
            text: bmwModeName(modeCode), x: colR, y: rowY,
            size: mSp(m, 19.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, aMode), align: DashTextAlign.right
        )
    }
    rowY += rowStep
    // Battery row (real vehicle battery only; hidden when no data).
    let bat = ctx.battery
    if bat.hasData && aBat > 0.01 {
        canvas.drawText(
            text: "电量 BATTERY", x: colX, y: rowY,
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, aBat), align: DashTextAlign.left
        )
        let bx = mWx(m, 596.0)
        let bw = mWx(m, 104.0)
        let bh = mHy(m, 24.0)
        let barPath = DashPath()
        barPath.addRoundedRect(DashRect(x: bx, y: rowY - bh * 0.5, width: bw, height: bh), mPx(m, 5.0))
        canvas.strokePath(path: barPath, color: withAlpha(pal.textMuted, aBat), lineWidth: mLine(m, 2.0), cap: DashLineCap.butt, join: DashLineJoin.miter, dash: nil)
        canvas.fillRect(rect: DashRect(x: bx + bw + mWx(m, 3.0), y: rowY - bh * 0.25, width: mWx(m, 5.0), height: bh * 0.5), color: withAlpha(pal.textMuted, aBat))
        var batCol = pal.accentRegen
        if let p = bat.percent {
            if p < 20 {
                batCol = pal.accentDanger
            } else if p < 50 {
                batCol = pal.accentWarn
            }
        }
        let fillW = (bw - mPx(m, 6.0)) * dClamp(ctx.fx.batFrac, 0.0, 1.0)
        if fillW > 1.0 {
            let fillPath = DashPath()
            fillPath.addRoundedRect(DashRect(x: bx + mPx(m, 3.0), y: rowY - bh * 0.5 + mPx(m, 3.0), width: fillW, height: bh - mPx(m, 6.0)), mPx(m, 3.0))
            canvas.fillPath(path: fillPath, color: withAlpha(batCol, aBat))
        }
        var batText = ""
        if let p = bat.percent {
            batText = "\(p)%"
        }
        if let vt = bat.voltageText {
            batText = batText.isEmpty ? vt : "\(batText) · \(vt)"
        }
        canvas.drawText(
            text: batText, x: colR, y: rowY,
            size: mSp(m, 21.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, aBat), align: DashTextAlign.right, monoDigits: true
        )
        rowY += rowStep
    }
    // Range row (only when the vehicle reports range).
    if let rng = s.vehicleRangeKm {
        if aRange > 0.01 {
            canvas.drawText(
                text: "续航 RANGE", x: colX, y: rowY,
                size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, aRange), align: DashTextAlign.left
            )
            canvas.drawText(
                text: "\(fmt0(rng)) km", x: colR, y: rowY,
                size: mSp(m, 21.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, aRange), align: DashTextAlign.right, monoDigits: true
            )
        }
        rowY += rowStep
    }
    // Trip row.
    if aTrip > 0.01 {
        canvas.drawText(
            text: "小计 TRIP", x: colX, y: rowY,
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, aTrip), align: DashTextAlign.left
        )
        canvas.drawText(
            text: "\(fmt1(s.displayedTripDistanceKm)) km", x: colR, y: rowY,
            size: mSp(m, 21.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, aTrip), align: DashTextAlign.right, monoDigits: true
        )
    }
    rowY += rowStep
    // Clock row (+ real temperature when the weather feed has one).
    if aClock > 0.01 {
        canvas.drawText(
            text: "时间 TIME", x: colX, y: rowY,
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, aClock), align: DashTextAlign.left
        )
        var clockText = snapshotClockText(s)
        if let tc = s.weather.temperatureC {
            clockText = "\(clockText)  \(fmt0(tc))°C"
        }
        canvas.drawText(
            text: clockText, x: colR, y: rowY,
            size: mSp(m, 21.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, aClock), align: DashTextAlign.right, monoDigits: true
        )
    }

    // Compact frameless tire pressure (only when the vehicle reports TPMS).
    if hasPriorityTirePressure(ctx) {
        let tpRect = DashRect(x: mWx(m, 300.0), y: mHy(m, 450.0), width: mWx(m, 248.0), height: mHy(m, 22.0))
        drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
    }

    // M tricolour stripes, bottom-left.
    var aM = pageAlpha
    if booting {
        aM = pageAlpha * dClamp((bootT - 1.67) / 0.12, 0.0, 1.0)
    }
    if aM > 0.01 {
        let stripeCols: [DashColor] = [BMW_STRIPE_SKY, BMW_MID_BLUE, pal.accentDanger]
        var i = 0
        while i < 3 {
            let xx = mWx(m, 36.0 + toDouble(i) * 16.0)
            let poly = DashPath()
            poly.moveTo(xx, mHy(m, 452.0))
            poly.lineTo(xx + mWx(m, 10.0), mHy(m, 452.0))
            poly.lineTo(xx + mWx(m, 22.0), mHy(m, 424.0))
            poly.lineTo(xx + mWx(m, 12.0), mHy(m, 424.0))
            poly.close()
            canvas.fillPath(path: poly, color: withAlpha(stripeCols[i], aM))
            i += 1
        }
        canvas.drawText(
            text: "M PERFORMANCE STYLE", x: mWx(m, 100.0), y: mHy(m, 438.0),
            size: mSp(m, 12.0), weight: DashFontWeight.bold, color: withAlpha(pal.textMuted, aM), align: DashTextAlign.left
        )
    }

    // Pluggable frameless navigation viewport (zero pixels when not navigating).
    drawNavViewportWidget(
        canvas: canvas,
        slot: stage.navSlot,
        slideOffsetX: stage.navSlideOffsetX,
        ctx: ctx,
        pal: pal,
        frameStyle: NavFrameStyle.seamlessVignette
    )
}

// MARK: - Power page (real watts over BLE, longitudinal G over GPS)

private func drawBmwPowerPage(
    canvas: DashCanvas, ctx: DashThemeContext, pal: DashThemePalette,
    modeColor: DashColor, pageAlpha: Double
) {
    let m = ctx.metrics
    let s = ctx.s
    let wr = ctx.screen
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: wr.topInset, width: wr.width, height: wr.height - wr.topInset),
        x1: 0.0, y1: wr.topInset, x2: 0.0, y2: wr.height,
        colors: [rgba(10.0, 13.0, 20.0, 1.0), rgba(6.0, 7.0, 11.0, 1.0)]
    )
    canvas.drawText(
        text: "功率 POWER", x: mWx(m, 36.0), y: wr.topInset + mHy(m, 26.0),
        size: mSp(m, 16.0), weight: DashFontWeight.bold, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left
    )
    let cx = mWx(m, 300.0)
    let cy = mHy(m, 252.0)
    let r = mPx(m, 148.0)
    canvas.drawRadialGlow(cx: cx, cy: cy, radius: r * 1.5, innerColor: withAlpha(modeColor, 0.10 * pageAlpha), outerColor: rgba(0.0, 0.0, 0.0, 0.0))
    canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 150.0, endDeg: 390.0, color: withAlpha(pal.trackFill, pageAlpha), lineWidth: mLine(m, 10.0), cap: DashLineCap.butt)

    let rx = mWx(m, 540.0)
    let rr2 = mWx(m, 828.0)
    if ctx.signals.hasPower {
        let watts = ctx.power.watts ?? ctx.fx.lastValidPowerWatts
        let outF = dClamp(ctx.fx.loadOutFrac, 0.0, 1.0)
        let regF = dClamp(ctx.fx.loadRegenFrac, 0.0, 1.0)
        if outF > 0.002 {
            canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 150.0, endDeg: 150.0 + 240.0 * outF, color: withAlpha(mixColor(BMW_LBLUE, pal.accentDanger, dClamp((outF - 0.74) / 0.26, 0.0, 1.0)), pageAlpha), lineWidth: mLine(m, 12.0), cap: DashLineCap.butt)
        }
        if regF > 0.002 {
            canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 150.0 - 240.0 * regF, endDeg: 150.0, color: withAlpha(pal.accentRegen, pageAlpha), lineWidth: mLine(m, 12.0), cap: DashLineCap.butt)
        }
        canvas.drawText(
            text: fmt0(watts), x: cx, y: cy - mHy(m, 16.0),
            size: mSp(m, 92.0), weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, pageAlpha), align: DashTextAlign.center, monoDigits: true
        )
        canvas.drawText(
            text: "W · 实时功率", x: cx, y: cy + mHy(m, 52.0),
            size: mSp(m, 17.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.center
        )
        canvas.drawText(
            text: "峰值 PEAK", x: rx, y: mHy(m, 190.0),
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left
        )
        canvas.drawText(
            text: "\(fmt0(s.peakPowerWatts)) W", x: rr2, y: mHy(m, 190.0),
            size: mSp(m, 23.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, pageAlpha), align: DashTextAlign.right, monoDigits: true
        )
        canvas.drawText(
            text: "回收峰值 REGEN", x: rx, y: mHy(m, 240.0),
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left
        )
        canvas.drawText(
            text: "\(fmt0(s.peakRegenWatts)) W", x: rr2, y: mHy(m, 240.0),
            size: mSp(m, 23.0), weight: DashFontWeight.bold, color: withAlpha(pal.accentRegen, pageAlpha), align: DashTextAlign.right, monoDigits: true
        )
    } else {
        // GPS-only fallback (project convention): longitudinal G instead of watts.
        let g = s.longitudinalG
        let gDead = 0.03
        let gSpan = 0.55
        let gPos = g > gDead ? dClamp((g - gDead) / gSpan, 0.0, 1.0) : 0.0
        let gNeg = g < -gDead ? dClamp((-g - gDead) / gSpan, 0.0, 1.0) : 0.0
        if gPos > 0.002 {
            canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 150.0, endDeg: 150.0 + 240.0 * gPos, color: withAlpha(BMW_LBLUE, pageAlpha), lineWidth: mLine(m, 12.0), cap: DashLineCap.butt)
        }
        if gNeg > 0.002 {
            canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 150.0 - 240.0 * gNeg, endDeg: 150.0, color: withAlpha(pal.accentRegen, pageAlpha), lineWidth: mLine(m, 12.0), cap: DashLineCap.butt)
        }
        canvas.drawText(
            text: fmtSigned2(g), x: cx, y: cy - mHy(m, 16.0),
            size: mSp(m, 84.0), weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, pageAlpha), align: DashTextAlign.center, monoDigits: true
        )
        canvas.drawText(
            text: "G · 纵向加速度（GPS 模式）", x: cx, y: cy + mHy(m, 52.0),
            size: mSp(m, 16.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.center
        )
        canvas.drawText(
            text: "峰值 PEAK G", x: rx, y: mHy(m, 190.0),
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left
        )
        canvas.drawText(
            text: fmt2(ctx.fx.gPeak), x: rr2, y: mHy(m, 190.0),
            size: mSp(m, 23.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, pageAlpha), align: DashTextAlign.right, monoDigits: true
        )
        canvas.drawText(
            text: "蓝牙连接后显示整瓦功率", x: rx, y: mHy(m, 240.0),
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left
        )
    }
    // Shared bottom strip: clock + voltage when present.
    canvas.drawText(
        text: snapshotClockText(s), x: mWx(m, 36.0), y: mHy(m, 448.0),
        size: mSp(m, 19.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, pageAlpha), align: DashTextAlign.left, monoDigits: true
    )
    if let vt = ctx.battery.voltageText {
        canvas.drawText(
            text: vt, x: rr2, y: mHy(m, 448.0),
            size: mSp(m, 19.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, pageAlpha), align: DashTextAlign.right, monoDigits: true
        )
    }
}

// MARK: - Music page (visual demo — the theme API exposes no media source)

private func drawBmwMusicPage(
    canvas: DashCanvas, ctx: DashThemeContext, pal: DashThemePalette,
    modeColor: DashColor, pageAlpha: Double
) {
    let m = ctx.metrics
    let sp = ctx.screen
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: sp.topInset, width: sp.width, height: sp.height - sp.topInset),
        x1: 0.0, y1: sp.topInset, x2: 0.0, y2: sp.height,
        colors: [rgba(10.0, 13.0, 20.0, 1.0), rgba(6.0, 7.0, 11.0, 1.0)]
    )
    canvas.drawText(
        text: "音乐 MEDIA", x: mWx(m, 36.0), y: sp.topInset + mHy(m, 26.0),
        size: mSp(m, 16.0), weight: DashFontWeight.bold, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left
    )
    let cx = mWx(m, 268.0)
    let cy = mHy(m, 252.0)
    canvas.drawRadialGlow(cx: cx, cy: cy, radius: mPx(m, 150.0), innerColor: withAlpha(modeColor, 0.08 * pageAlpha), outerColor: rgba(0.0, 0.0, 0.0, 0.0))
    drawBmwRoundel(canvas: canvas, m: m, cx: cx, cy: cy, r: mPx(m, 56.0), alpha: pageAlpha)
    canvas.drawArc(cx: cx, cy: cy, radius: mPx(m, 74.0), startDeg: 0.0, endDeg: 360.0, color: withAlpha(pal.textMuted, pageAlpha * 0.5), lineWidth: mLine(m, 1.5), cap: DashLineCap.butt)

    let tx = mWx(m, 440.0)
    canvas.drawText(
        text: "正在播放 · 演示", x: tx, y: mHy(m, 148.0),
        size: mSp(m, 14.0), weight: DashFontWeight.bold, color: withAlpha(pal.accentWarn, pageAlpha), align: DashTextAlign.left
    )
    canvas.drawText(
        text: "演示曲目 Demo Track", x: tx, y: mHy(m, 192.0),
        size: mSp(m, 31.0), weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, pageAlpha), align: DashTextAlign.left
    )
    canvas.drawText(
        text: "占位演示数据 · 主题 API 无媒体数据源", x: tx, y: mHy(m, 228.0),
        size: mSp(m, 15.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left
    )
    // Demo progress (loops on the wall clock; clearly labelled as a demo above).
    let dur = 214.0
    let cur = dRem(ctx.now, dur)
    let bx = tx
    let bw = mWx(m, 360.0)
    let by = mHy(m, 292.0)
    canvas.drawLine(x1: bx, y1: by, x2: bx + bw, y2: by, color: withAlpha(pal.trackFill, pageAlpha), width: mLine(m, 4.0), cap: DashLineCap.round)
    canvas.drawLine(x1: bx, y1: by, x2: bx + bw * (cur / dur), y2: by, color: withAlpha(pal.textPrimary, pageAlpha), width: mLine(m, 4.0), cap: DashLineCap.round)
    let curMin = floorInt(cur / 60.0)
    let curSec = floorInt(cur - toDouble(curMin) * 60.0)
    canvas.drawText(
        text: "\(curMin):\(fmtInt2(curSec))", x: bx, y: by + mHy(m, 24.0),
        size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left, monoDigits: true
    )
    canvas.drawText(
        text: "3:34", x: bx + bw, y: by + mHy(m, 24.0),
        size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.right, monoDigits: true
    )
    // Transport controls (vector): prev / play / next.
    let ctlY = mHy(m, 372.0)
    let playX = mWx(m, 620.0)
    canvas.drawArc(cx: playX, cy: ctlY, radius: mPx(m, 27.0), startDeg: 0.0, endDeg: 360.0, color: withAlpha(pal.textPrimary, pageAlpha * 0.8), lineWidth: mLine(m, 2.0), cap: DashLineCap.butt)
    let tri = DashPath()
    tri.moveTo(playX - mPx(m, 8.0), ctlY - mPx(m, 11.0))
    tri.lineTo(playX + mPx(m, 12.0), ctlY)
    tri.lineTo(playX - mPx(m, 8.0), ctlY + mPx(m, 11.0))
    tri.close()
    canvas.fillPath(path: tri, color: withAlpha(pal.textPrimary, pageAlpha))
    var side = 0
    while side < 2 {
        let dirS = side == 0 ? -1.0 : 1.0
        let ccx = playX + dirS * mWx(m, 84.0)
        canvas.drawLine(x1: ccx - dirS * mPx(m, 9.0), y1: ctlY - mPx(m, 10.0), x2: ccx + dirS * mPx(m, 7.0), y2: ctlY, color: withAlpha(pal.textPrimary, pageAlpha * 0.85), width: mLine(m, 3.0), cap: DashLineCap.round)
        canvas.drawLine(x1: ccx + dirS * mPx(m, 7.0), y1: ctlY, x2: ccx - dirS * mPx(m, 9.0), y2: ctlY + mPx(m, 10.0), color: withAlpha(pal.textPrimary, pageAlpha * 0.85), width: mLine(m, 3.0), cap: DashLineCap.round)
        canvas.drawLine(x1: ccx + dirS * mPx(m, 13.0), y1: ctlY - mPx(m, 10.0), x2: ccx + dirS * mPx(m, 13.0), y2: ctlY + mPx(m, 10.0), color: withAlpha(pal.textPrimary, pageAlpha * 0.85), width: mLine(m, 3.0), cap: DashLineCap.round)
        side += 1
    }
    canvas.drawText(
        text: "驻车静止 6 秒自动进入本页 · 骑行即返回主页", x: sp.width * 0.5, y: mHy(m, 452.0),
        size: mSp(m, 13.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.center
    )
}

// MARK: - Entry

public func drawBmwCheckTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let ctx = beginReactiveThemeFrame(
        themeKey: "bmwcheck",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    let pal = makeBmwPalette()
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.expandHeroWhenNoNav)
    let sp = ctx.screen
    let now = ctx.now
    let st = bmwCheckState

    // Boot anchor: (re)start the self-check on every renderer snap
    // (stream start, theme/screen switch, or a > 2 s frame gap).
    if ctx.fx.didSnap || st.startStamp < 0.0 {
        st.startStamp = now
        st.page = 0
        st.prevPage = 0
        st.pageChangeStamp = now
        st.parkedSince = -1.0
        st.modeCode = -1
    }
    let bootT = now - st.startStamp

    // Mode machine with colour/pulse transition.
    let code = bmwModeCode(ctx: ctx)
    if st.modeCode < 0 {
        st.modeCode = code
        st.prevModeColor = bmwModeColor(code)
        st.modeChangeStamp = now
    } else if code != st.modeCode {
        let oldP = smoothstep(dClamp((now - st.modeChangeStamp) / 0.6, 0.0, 1.0))
        st.prevModeColor = mixColor(st.prevModeColor, bmwModeColor(st.modeCode), oldP)
        st.modeCode = code
        st.modeChangeStamp = now
    }
    let modePulse = smoothstep(dClamp((now - st.modeChangeStamp) / 0.6, 0.0, 1.0))
    let modeColor = mixColor(st.prevModeColor, bmwModeColor(st.modeCode), modePulse)

    // Parked tracking for the music page trigger.
    if s.speedKmh < 1.0 {
        if st.parkedSince < 0.0 {
            st.parkedSince = now
        }
    } else {
        st.parkedSince = -1.0
    }

    // State-driven page machine (no key/gesture events exist in the theme API).
    var want = 0
    if bootT < 2.3 {
        want = 0
    } else if ctx.signals.isNavActive {
        want = 0
    } else if ctx.fx.loadOutFrac >= 0.60 {
        want = 1
    } else if st.page == 1 && ctx.fx.loadOutFrac >= 0.35 {
        want = 1
    } else if st.parkedSince > 0.0 && now - st.parkedSince >= 6.0 {
        want = 2
    }
    if want != st.page {
        st.prevPage = st.page
        st.page = want
        st.pageChangeStamp = now
    }
    let pageP = smoothstep(dClamp((now - st.pageChangeStamp) / 0.45, 0.0, 1.0))

    // Pure black outer canvas: every native keep-out zone stays R+G+B == 0.
    canvas.fillRect(rect: DashRect(x: 0.0, y: 0.0, width: sp.width, height: sp.height), color: pal.bgPrimary)
    canvas.save()
    canvas.clipOutKeepouts()

    let dirS = st.page > st.prevPage ? 1.0 : -1.0
    if pageP < 1.0 && st.prevPage != st.page {
        canvas.save()
        canvas.translate(dx: -30.0 * pageP * dirS * ctx.metrics.widthScale, dy: 0.0)
        if st.prevPage == 1 {
            drawBmwPowerPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: 1.0 - pageP)
        } else if st.prevPage == 2 {
            drawBmwMusicPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: 1.0 - pageP)
        } else {
            drawBmwMainPage(canvas: canvas, ctx: ctx, stage: stage, pal: pal, bootT: 99.0, modeCode: st.modeCode, modeColor: modeColor, modePulse: modePulse, pageAlpha: 1.0 - pageP)
        }
        canvas.restore()
        canvas.save()
        canvas.translate(dx: 30.0 * (1.0 - pageP) * dirS * ctx.metrics.widthScale, dy: 0.0)
        if st.page == 1 {
            drawBmwPowerPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: pageP)
        } else if st.page == 2 {
            drawBmwMusicPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: pageP)
        } else {
            drawBmwMainPage(canvas: canvas, ctx: ctx, stage: stage, pal: pal, bootT: bootT, modeCode: st.modeCode, modeColor: modeColor, modePulse: modePulse, pageAlpha: pageP)
        }
        canvas.restore()
    } else {
        if st.page == 1 {
            drawBmwPowerPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: 1.0)
        } else if st.page == 2 {
            drawBmwMusicPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: 1.0)
        } else {
            drawBmwMainPage(canvas: canvas, ctx: ctx, stage: stage, pal: pal, bootT: bootT, modeCode: st.modeCode, modeColor: modeColor, modePulse: modePulse, pageAlpha: 1.0)
        }
    }

    canvas.restore()
}
