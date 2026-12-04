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
// shortTag: 开机自检 · 半圆表
// subtitle: 宝马风半圆仪表 · 开机自检扫表 · 模式/功率/P档多页
// description: 宝马风深色座舱（手绘定稿布局）：0-120 半圆表、功率框、表下音乐格（真实曲目 + LRCLIB 校验歌词）、底部带（三色杠/里程/胎压/电量/续航）；开机自检、隧道背景随速与模式变色、功率页、驻车 P 档页（矢量电摩 + 粒子）。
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
// Layout (848x480 design space, fixed by the owner's hand-drawn sketch):
// left power box, centre 0-120 semicircle speed gauge, a music strip
// directly under the gauge (real phone track title + LRCLIB-verified
// synced lyric line), and a bottom info band (M tricolour stripes +
// M5100, trip, tyre-pressure box, battery, range). There is NO top
// status bar: the owner removed the whole clock / signal / bluetooth /
// READY / headlight / TCS / ABS / temperature row in round 7 — it was
// the main source of crowding and overlap. The top-right zone stays
// pure black for the native floating card.
//
// Data honesty: power, speed, trip, tyres, battery and range are real
// telemetry. There is no odometer field in the API, so the last
// bottom-band cell shows real RANGE, never a fake total mileage.
//
// Boot self-check (~2.2 s, anchored on the renderer snap): the three M
// stripes assemble at the gauge centre, fly down to the bottom-band logo
// slot, the semicircle sweeps 0 -> 120 -> 0, then power box, music
// strip and bottom band stagger in.
//
// Mode badge (P / C / A / F / X1 / X2) is DERIVED from real signals only:
// TelemetrySnapshot exposes no gear or riding-mode field, so the letter is
// mapped from the live power level (eco/sport/boost/max), the nitro boost
// state and the vehicle speed. GPS-only sessions can only reach P / A.
//
// Pages are state-driven (the theme API has no key/gesture events):
// main (default) -> power page while load output is high -> P page after
// 6 s parked (riding again returns to main immediately). The P page shows
// a vector-traced scooter silhouette over calm horizontal particles plus
// the phone's real media session (`s.media`, filled on Android from
// MediaSessionManager once the user grants notification access); when no
// session is available it falls back to a clearly labelled placeholder.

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
    public var bgSpeedFrac: Double = 0.0
    public var bgPhase: Double = 0.0
    public var bgLastStamp: Double = -1.0
    public var bgModeTint: DashColor = DashColor(r: 62.0, g: 74.0, b: 92.0, a: 1.0)
    public var bgTintStamp: Double = -1.0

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
private let BMW_DEEP = DashColor(r: 0.0, g: 102.0, b: 204.0, a: 1.0)
private let BMW_STRIPE_SKY = DashColor(r: 81.0, g: 167.0, b: 213.0, a: 1.0)
private let BMW_STRIPE_NAVY = DashColor(r: 28.0, g: 52.0, b: 120.0, a: 1.0)
private let BMW_STRIPE_RED = DashColor(r: 224.0, g: 40.0, b: 48.0, a: 1.0)
private let BMW_GOLD = DashColor(r: 255.0, g: 205.0, b: 90.0, a: 1.0)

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

// M tricolour stripes logo (///M): three slanted bars in sky blue / navy /
// red. p0/p1/p2 are per-bar assembly progress (boot intro): each bar
// slides in from the left while fading in; settled state passes all 1.
private func drawBmwMStripes(
    canvas: DashCanvas, m: DashScaleMetrics,
    cx: Double, cy: Double, w: Double, h: Double,
    alpha: Double, p0: Double, p1: Double, p2: Double
) {
    if alpha <= 0.01 {
        return
    }
    let cols: [DashColor] = [BMW_STRIPE_SKY, BMW_STRIPE_NAVY, BMW_STRIPE_RED]
    let progs: [Double] = [p0, p1, p2]
    let gap = w * 0.08
    let bw = (w - 2.0 * gap) / 3.0
    let slant = h * 0.26
    let x0 = cx - w * 0.5
    var i = 0
    while i < 3 {
        let p = dClamp(progs[i], 0.0, 1.0)
        if p > 0.01 {
            let bx = x0 + toDouble(i) * (bw + gap) - (1.0 - smoothstep(p)) * mWx(m, 46.0)
            let poly = DashPath()
            poly.moveTo(bx, cy + h * 0.5)
            poly.lineTo(bx + slant, cy - h * 0.5)
            poly.lineTo(bx + slant + bw, cy - h * 0.5)
            poly.lineTo(bx + bw, cy + h * 0.5)
            poly.close()
            canvas.fillPath(path: poly, color: withAlpha(cols[i], alpha * smoothstep(p)))
        }
        i += 1
    }
}

// Battery icon with level fill (design-space rect + terminal nub). Colour
// follows the shared low-charge logic at the call site.
private func drawBmwBatteryIcon(
    canvas: DashCanvas, m: DashScaleMetrics,
    x: Double, y: Double, w: Double, h: Double,
    frac: Double, color: DashColor, alpha: Double
) {
    if alpha <= 0.01 {
        return
    }
    let body = DashPath()
    body.addRoundedRect(DashRect(x: x, y: y, width: w, height: h), mPx(m, 3.0))
    canvas.strokePath(path: body, color: withAlpha(DashColor(r: 200.0, g: 210.0, b: 220.0, a: 1.0), alpha), lineWidth: mLine(m, 2.0), cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
    canvas.fillRect(rect: DashRect(x: x + w + mPx(m, 2.0), y: y + h * 0.28, width: mPx(m, 4.0), height: h * 0.44), color: withAlpha(DashColor(r: 200.0, g: 210.0, b: 220.0, a: 1.0), alpha))
    let fw = (w - mPx(m, 6.0)) * dClamp(frac, 0.0, 1.0)
    if fw > 1.0 {
        canvas.fillRect(rect: DashRect(x: x + mPx(m, 3.0), y: y + mPx(m, 3.0), width: fw, height: h - mPx(m, 6.0)), color: withAlpha(color, alpha))
    }
}

// MARK: - Speed-reactive backdrop (main & power pages)
//
// Forward-flight "light tunnel" field, restraint first (Spec v3.2): the
// layer stays near-black and every element is a thin streak, seam, ring or
// small light behind all foreground content, so digits, ticks and the data
// column keep full contrast. The vanishing point is passed in design
// coordinates by each page (new main semicircle centre (420, 315), power
// dial (300, 252)). Three layers build the tunnel: faint seam rays
// converge on the vanishing point; expanding rings read as tunnel
// cross-sections rushing past; and streak elements are born tiny and dim
// at the vanishing point and rush toward the viewer — a cubic-eased depth
// curve makes them accelerate as they approach, growing, brightening and
// stretching into motion streaks before they exit the frame. Most streaks
// fly the full radial field; the rest are corridor lights — ceiling bars,
// side-wall bars and roadside lights — sweeping past along the tunnel
// walls like the lamps of a real tunnel.
//
// Intensity is banded by real speed on smooth curves (no steps): around
// 20 km/h only a sparse, slow shimmer; 40 clearly moving; 60 denser,
// longer, faster; 80 the tunnel fully forms; 100 is full warp — densest,
// longest, fastest. Colour is two-layered: the derived riding mode sets
// the base tone (see bmwModeBackdropColor) and crossfades over ~0.5-1 s
// when the mode changes, while speed drives intensity, brightness and
// density on top of that tone, brightens blue-family tones toward cyan
// near 60% of scale, and past ~72% turns a growing share of elements
// amber/orange (cool and warm lamps coexisting, as in a lit tunnel), the
// warm share strongest at full scale. Parked: the phase nearly stops and
// alpha collapses to a faint shimmer over a slowly breathing glow. Cost
// is bounded: one radial glow + 12 seams + 5 rings + at most 26 streaks,
// all pure functions of (hash, accumulated phase) — no particle state.

// Backdrop base tone per derived mode (background-only tints; the mode
// badge keeps its own colours). P is the darkest blue-grey standby tone,
// C a calm cyan-blue, A BMW blue, F a bright violet-blue, X1 orange and
// X2 red-orange.
private func bmwModeBackdropColor(_ code: Int) -> DashColor {
    if code == 0 {
        return DashColor(r: 62.0, g: 74.0, b: 92.0, a: 1.0)
    }
    if code == 1 {
        return DashColor(r: 62.0, g: 178.0, b: 208.0, a: 1.0)
    }
    if code == 3 {
        return DashColor(r: 140.0, g: 134.0, b: 255.0, a: 1.0)
    }
    if code == 4 {
        return DashColor(r: 255.0, g: 148.0, b: 54.0, a: 1.0)
    }
    if code == 5 {
        return DashColor(r: 255.0, g: 88.0, b: 44.0, a: 1.0)
    }
    return BMW_LBLUE
}

// Speed colour ramp for the ambient glow: cold deep blue when slow, BMW
// blue, bright cyan-blue near 60% of scale, amber past 80%, strongest
// orange at full scale.
private func bmwSpeedRampColor(_ sf: Double) -> DashColor {
    let xs: [Double] = [0.0, 0.35, 0.62, 0.82, 1.0]
    let cs: [DashColor] = [
        DashColor(r: 46.0, g: 96.0, b: 178.0, a: 1.0),
        DashColor(r: 90.0, g: 175.0, b: 255.0, a: 1.0),
        DashColor(r: 96.0, g: 216.0, b: 255.0, a: 1.0),
        DashColor(r: 255.0, g: 186.0, b: 110.0, a: 1.0),
        DashColor(r: 255.0, g: 138.0, b: 64.0, a: 1.0)
    ]
    var i = 0
    while i < 4 {
        if sf <= xs[i + 1] {
            let t = dClamp((sf - xs[i]) / (xs[i + 1] - xs[i]), 0.0, 1.0)
            return mixColor(cs[i], cs[i + 1], t)
        }
        i += 1
    }
    return cs[4]
}

private func drawBmwSpeedBackdrop(
    canvas: DashCanvas, ctx: DashThemeContext, pal: DashThemePalette,
    rect: DashRect, alpha: Double, vpDesignX: Double, vpDesignY: Double
) {
    if alpha <= 0.01 {
        return
    }
    let m = ctx.metrics
    let st = bmwCheckState
    let sf = dClamp(st.bgSpeedFrac, 0.0, 1.0)
    let curMode = bmwModeCode(ctx: ctx)
    // Mode base tone with its own ~0.3 s time-constant smoothing, so a
    // mode change crossfades over roughly 0.5-1 s instead of snapping.
    if st.bgTintStamp < 0.0 {
        st.bgModeTint = bmwModeBackdropColor(curMode)
        st.bgTintStamp = ctx.now
    } else {
        let dtT = dClamp(ctx.now - st.bgTintStamp, 0.0, 0.25)
        st.bgTintStamp = ctx.now
        let aT = 1.0 - dExp(-dtT / 0.30)
        st.bgModeTint = mixColor(st.bgModeTint, bmwModeBackdropColor(curMode), aT)
    }
    let modeCol = st.bgModeTint
    let blueFamily = curMode <= 3
    // Speed warmth: nothing below ~72% of scale, full at the top.
    let heat = smoothstep(dClamp((sf - 0.72) / 0.28, 0.0, 1.0))
    // Ambient glow tint: mode tone blended toward the speed ramp, then
    // warmed further at the top end.
    var glowCol = mixColor(modeCol, bmwSpeedRampColor(sf), 0.40)
    glowCol = mixColor(glowCol, DashColor(r: 255.0, g: 150.0, b: 66.0, a: 1.0), heat * 0.30)
    // Vanishing point on the calling page's hero centre (design coords).
    let vpX = mWx(m, vpDesignX)
    let vpY = mHy(m, vpDesignY)
    // Breathing base glow anchored on the vanishing point: gentle pulse
    // while parked, steadier and stronger at speed.
    let breath = 0.5 + 0.5 * dSin(ctx.now * 0.9)
    let glowA = alpha * (0.045 + 0.045 * breath * (1.0 - sf) + 0.10 * sf)
    canvas.drawRadialGlow(cx: vpX, cy: vpY, radius: rect.width * 0.62, innerColor: withAlpha(glowCol, glowA), outerColor: rgba(0.0, 0.0, 0.0, 0.0))
    // Travel distance: far enough that rays exit through every edge.
    let rMax = rect.width * 0.72
    // Band shaping (smooth curves, no steps): live-element density
    // saturates by ~55% of scale; the alpha scale separates the
    // 20 / 40 / 60 / 80 / 100 bands.
    let density = 0.34 + 0.66 * smoothstep(dClamp(sf / 0.55, 0.0, 1.0))
    let alphaScale = 0.16 + 0.52 * sf * (0.40 + 0.60 * sf)
    // Tunnel seams: static rays converging on the vanishing point.
    var si = 0
    while si < 12 {
        let th = (toDouble(si) / 12.0) * 2.0 * DASH_PI + 0.13
        let sx = dCos(th)
        let sy = dSin(th)
        canvas.drawLine(
            x1: vpX + sx * rMax * 0.10, y1: vpY + sy * rMax * 0.10,
            x2: vpX + sx * rMax * 1.04, y2: vpY + sy * rMax * 1.04,
            color: withAlpha(glowCol, alpha * (0.05 + 0.06 * sf)), width: mLine(m, 1.1), cap: DashLineCap.butt
        )
        si += 1
    }
    // Tunnel rings: expanding cross-sections on the same depth curve.
    var gi = 0
    while gi < 5 {
        let w = dRem(hashUnit(gi, 71) + st.bgPhase * 0.9, 1.0)
        let rr = rMax * w * w * (0.30 + 0.70 * w)
        let ringFade = 1.0 - 0.35 * smoothstep(dClamp((w - 0.90) / 0.10, 0.0, 1.0))
        let ringA = alpha * (0.05 + 0.30 * sf) * (0.35 + 0.65 * w) * ringFade * 0.55
        if ringA > 0.004 && rr > mPx(m, 6.0) {
            canvas.drawArc(cx: vpX, cy: vpY, radius: rr, startDeg: 0.0, endDeg: 360.0, color: withAlpha(glowCol, ringA), lineWidth: mLine(m, 1.0 + 2.2 * w * w), cap: DashLineCap.butt)
        }
        gi += 1
    }
    // Warp streaks and corridor lights.
    let warmFrac = heat * 0.55
    let mid = dClamp(1.0 - dAbs(sf - 0.58) / 0.30, 0.0, 1.0)
    var i = 0
    while i < 26 {
        let hAng = hashUnit(i, 31)
        let hOff = hashUnit(i, 41)
        let hRate = hashUnit(i, 47)
        let hVar = hashUnit(i, 59)
        let live = hVar <= density || sf <= 0.02
        if live {
            // Corridor assignment: ceiling bars, roadside lights and
            // side-wall bars sweep past along the tunnel walls; the rest
            // fly the full radial field.
            var theta = hAng * 2.0 * DASH_PI
            var isLight = false
            if i % 6 == 5 {
                isLight = true
                let rightSide = hashUnit(i, 67) < 0.5
                let corridor = rightSide ? -0.85 : (DASH_PI + 0.85)
                theta = corridor + (hAng - 0.5) * 0.20
            } else if i % 5 == 4 {
                isLight = true
                let rightSide = hashUnit(i, 67) < 0.5
                let corridor = rightSide ? 0.73 : (DASH_PI - 0.73)
                theta = corridor + (hAng - 0.5) * 0.22
            } else if i % 7 == 3 {
                isLight = true
                let rightSide = hashUnit(i, 67) < 0.5
                let corridor = rightSide ? 0.0 : DASH_PI
                theta = corridor + (hAng - 0.5) * 0.16
            }
            let dirX = dCos(theta)
            let dirY = dSin(theta)
            // Depth cycle: pure function of (hash offset, accumulated phase).
            let z = dRem(hOff + st.bgPhase * (0.72 + 0.55 * hRate), 1.0)
            // Cubic-eased radius: slow birth at the vanishing point, fast exit.
            let r = rMax * z * z * (0.30 + 0.70 * z)
            // Motion stretch grows with speed and proximity.
            let stretch = (0.06 + 0.55 * sf) * (0.30 + 0.70 * z)
            let tailR = dMax(0.0, r * (1.0 - stretch))
            // Alpha: fade in at birth, brightest on approach, slight exit fade.
            let birth = smoothstep(dClamp(z / 0.12, 0.0, 1.0))
            let exitFade = 1.0 - 0.40 * smoothstep(dClamp((z - 0.92) / 0.08, 0.0, 1.0))
            var a = alpha * birth * exitFade * alphaScale * (0.55 + 0.45 * hVar)
            if isLight {
                a *= 1.25
            }
            // Per-element colour: the mode tone is the base; blue-family
            // tones brighten toward cyan near 60% of scale; past ~72% a
            // growing share of elements burns amber/orange instead, so
            // cool and warm lamps coexist at the top end.
            var col = modeCol
            if hVar < warmFrac {
                col = mixColor(DashColor(r: 255.0, g: 178.0, b: 104.0, a: 1.0), DashColor(r: 255.0, g: 128.0, b: 54.0, a: 1.0), heat)
                a *= 1.15
            } else if blueFamily {
                col = mixColor(modeCol, DashColor(r: 120.0, g: 226.0, b: 255.0, a: 1.0), mid * 0.40)
            }
            if a > 0.004 && r > mPx(m, 3.0) {
                let hx = vpX + dirX * r
                let hy = vpY + dirY * r
                canvas.drawLine(
                    x1: vpX + dirX * tailR, y1: vpY + dirY * tailR,
                    x2: hx, y2: hy,
                    color: withAlpha(col, a), width: mLine(m, 1.3 + 3.2 * z * z), cap: DashLineCap.round
                )
                if isLight {
                    canvas.fillCircle(cx: hx, cy: hy, radius: mPx(m, 1.2 + 3.4 * z), color: withAlpha(col, a * 0.9))
                }
            }
        }
        i += 1
    }
}

// MARK: - Bottom info band (shared by main & P pages)
//
// Sketch layout over a hairline at y=410: M tricolour stripes + "M5100",
// trip ("本次里程"), tyre-pressure box (F/R bar, temps when sampled),
// battery percent + icon ("电量"), range ("续航", real vehicle range —
// the API has no odometer, so this cell never shows a fake total).
// During boot the four data cells stagger in (1.80 + 0.08k); the logo is
// drawn by the band only when drawLogo is true (the main page flies it
// in separately during the first 0.95 s of the self-check).

private func drawBmwBottomBand(
    canvas: DashCanvas, ctx: DashThemeContext, pal: DashThemePalette,
    alpha: Double, bootT: Double, drawLogo: Bool
) {
    if alpha <= 0.01 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let booting = bootT >= 0.0
    func cellA(_ k: Double) -> Double {
        if !booting {
            return 1.0
        }
        return dClamp((bootT - (1.80 + 0.08 * k)) / 0.12, 0.0, 1.0)
    }
    let hairA = booting ? dClamp((bootT - 1.65) / 0.2, 0.0, 1.0) : 1.0
    if hairA > 0.01 {
        canvas.drawLine(x1: mWx(m, 24.0), y1: mHy(m, 410.0), x2: mWx(m, 824.0), y2: mHy(m, 410.0), color: withAlpha(DashColor(r: 40.0, g: 46.0, b: 56.0, a: 1.0), alpha * hairA), width: mLine(m, 1.0), cap: DashLineCap.butt)
    }
    // Logo + model tag.
    if drawLogo {
        let logoA = 1.0
        if logoA > 0.01 {
            drawBmwMStripes(canvas: canvas, m: m, cx: mWx(m, 58.0), cy: mHy(m, 440.0), w: mWx(m, 52.0), h: mHy(m, 32.0), alpha: alpha * logoA, p0: 1.0, p1: 1.0, p2: 1.0)
            canvas.drawText(
                text: "M5100", x: mWx(m, 92.0), y: mHy(m, 440.0),
                size: mSp(m, 24.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, alpha * logoA), align: DashTextAlign.left
            )
        }
    }
    // Trip (real displayed trip distance).
    let aTrip = cellA(0.0)
    if aTrip > 0.01 {
        canvas.drawText(
            text: "\(fmt1(s.displayedTripDistanceKm)) km", x: mWx(m, 212.0), y: mHy(m, 430.0),
            size: mSp(m, 23.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, alpha * aTrip), align: DashTextAlign.left, monoDigits: true
        )
        canvas.drawText(
            text: "本次里程", x: mWx(m, 212.0), y: mHy(m, 458.0),
            size: mSp(m, 12.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha * aTrip), align: DashTextAlign.left
        )
    }
    // Tyre-pressure box (real TPMS samples; "--" when the vehicle has none).
    let aTire = cellA(1.0)
    if aTire > 0.01 {
        let box = DashPath()
        box.addRoundedRect(DashRect(x: mWx(m, 330.0), y: mHy(m, 418.0), width: mWx(m, 178.0), height: mHy(m, 50.0)), mPx(m, 8.0))
        canvas.fillPath(path: box, color: withAlpha(DashColor(r: 10.0, g: 16.0, b: 26.0, a: 1.0), alpha * aTire * 0.85))
        canvas.strokePath(path: box, color: withAlpha(pal.surfaceStroke, alpha * aTire), lineWidth: mLine(m, 1.5), cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
        let tires = ctx.effectiveTires
        var frontText = "F  -- bar"
        var rearText = "R  -- bar"
        var frontCol = pal.textMuted
        var rearCol = pal.textMuted
        if tires.hasSamples {
            if let fp = tires.frontPressureBar {
                frontText = "F  \(fmt1(fp)) bar"
                if let ft = tires.frontTemperatureC {
                    frontText = "\(frontText) · \(fmt0(ft))°"
                }
                frontCol = pal.textPrimary
            }
            if let rp = tires.rearPressureBar {
                rearText = "R  \(fmt1(rp)) bar"
                if let rt = tires.rearTemperatureC {
                    rearText = "\(rearText) · \(fmt0(rt))°"
                }
                rearCol = pal.textPrimary
            }
        }
        canvas.drawText(
            text: frontText, x: mWx(m, 346.0), y: mHy(m, 433.0),
            size: mSp(m, 16.0), weight: DashFontWeight.bold, color: withAlpha(frontCol, alpha * aTire), align: DashTextAlign.left, monoDigits: true
        )
        canvas.drawText(
            text: rearText, x: mWx(m, 346.0), y: mHy(m, 455.0),
            size: mSp(m, 16.0), weight: DashFontWeight.bold, color: withAlpha(rearCol, alpha * aTire), align: DashTextAlign.left, monoDigits: true
        )
        canvas.drawText(
            text: "胎压", x: mWx(m, 494.0), y: mHy(m, 443.0),
            size: mSp(m, 13.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha * aTire), align: DashTextAlign.right
        )
    }
    // Battery (real percent + icon; low-charge colour logic).
    let aBat = cellA(2.0)
    if aBat > 0.01 {
        let bat = ctx.battery
        var batCol = pal.accentRegen
        var pctText = "--%"
        if bat.hasData {
            if let p = bat.percent {
                pctText = "\(p)%"
                if p < 20 {
                    batCol = pal.accentDanger
                } else if p < 50 {
                    batCol = pal.accentWarn
                }
            }
        }
        canvas.drawText(
            text: pctText, x: mWx(m, 540.0), y: mHy(m, 430.0),
            size: mSp(m, 23.0), weight: DashFontWeight.bold, color: withAlpha(bat.hasData ? pal.textPrimary : pal.textMuted, alpha * aBat), align: DashTextAlign.left, monoDigits: true
        )
        canvas.drawText(
            text: "电量", x: mWx(m, 540.0), y: mHy(m, 458.0),
            size: mSp(m, 12.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha * aBat), align: DashTextAlign.left
        )
        drawBmwBatteryIcon(
            canvas: canvas, m: m,
            x: mWx(m, 610.0), y: mHy(m, 428.0), w: mWx(m, 34.0), h: mHy(m, 18.0),
            frac: bat.hasData ? ctx.fx.batFrac : 0.0, color: batCol, alpha: alpha * aBat
        )
    }
    // Range (real vehicle range; "-- km" when the vehicle reports none).
    let aRange = cellA(3.0)
    if aRange > 0.01 {
        var rangeText = "-- km"
        if let rng = s.vehicleRangeKm {
            rangeText = "\(fmt0(rng)) km"
        }
        canvas.drawText(
            text: rangeText, x: mWx(m, 824.0), y: mHy(m, 430.0),
            size: mSp(m, 23.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, alpha * aRange), align: DashTextAlign.right, monoDigits: true
        )
        canvas.drawText(
            text: "续航", x: mWx(m, 824.0), y: mHy(m, 458.0),
            size: mSp(m, 12.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha * aRange), align: DashTextAlign.right
        )
    }
}

// MARK: - Semicircle gauge (180deg -> 360deg, 0-120, screen-polar convention)

private func drawBmwSemiGauge(
    canvas: DashCanvas, m: DashScaleMetrics, pal: DashThemePalette,
    cx: Double, cy: Double, r: Double,
    valueKmh: Double, numberText: String,
    alpha: Double, arcColor: DashColor
) {
    if alpha <= 0.01 {
        return
    }
    let v = dClamp(valueKmh, 0.0, 120.0)
    let lw = mLine(m, 7.0)
    canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 180.0, endDeg: 360.0, color: withAlpha(pal.trackFill, alpha), lineWidth: lw, cap: DashLineCap.butt)
    canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 330.0, endDeg: 360.0, color: withAlpha(pal.accentDanger, alpha * 0.85), lineWidth: lw, cap: DashLineCap.butt)
    if v > 0.2 {
        let endDeg = 180.0 + v * 1.5
        canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 180.0, endDeg: endDeg, color: withAlpha(arcColor, alpha * 0.28), lineWidth: mLine(m, 14.0), cap: DashLineCap.butt)
        canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 180.0, endDeg: endDeg, color: withAlpha(arcColor, alpha), lineWidth: lw, cap: DashLineCap.butt)
    }
    // Ticks every 10, majors every 20 with labels; red from 100.
    var tv = 0.0
    while tv <= 120.001 {
        let isMajor = dRem(tv, 20.0) < 0.001
        let th = (180.0 + tv * 1.5) * DASH_PI / 180.0
        let outer = r - mPx(m, 4.0)
        let inner = outer - mPx(m, isMajor ? 16.0 : 10.0)
        let tickCol = tv >= 100.0 ? pal.accentDanger : pal.textPrimary
        canvas.drawLine(
            x1: cx + inner * dCos(th), y1: cy + inner * dSin(th),
            x2: cx + outer * dCos(th), y2: cy + outer * dSin(th),
            color: withAlpha(tickCol, alpha * (isMajor ? 0.95 : 0.55)),
            width: mLine(m, isMajor ? 3.0 : 2.0), cap: DashLineCap.butt
        )
        if isMajor {
            let lx = cx + (r - mPx(m, 40.0)) * dCos(th)
            let ly = cy + (r - mPx(m, 40.0)) * dSin(th)
            canvas.drawText(
                text: fmt0(tv), x: lx, y: ly,
                size: mSp(m, 20.0), weight: DashFontWeight.bold, color: withAlpha(tickCol, alpha * 0.9), align: DashTextAlign.center, monoDigits: true
            )
        }
        tv += 10.0
    }
    // Needle + hub.
    let nth = (180.0 + v * 1.5) * DASH_PI / 180.0
    canvas.drawLine(
        x1: cx, y1: cy,
        x2: cx + (r - mPx(m, 26.0)) * dCos(nth), y2: cy + (r - mPx(m, 26.0)) * dSin(nth),
        color: withAlpha(BMW_LBLUE, alpha), width: mLine(m, 4.0), cap: DashLineCap.round
    )
    canvas.fillCircle(cx: cx, cy: cy, radius: mPx(m, 7.0), color: withAlpha(DashColor(r: 20.0, g: 26.0, b: 34.0, a: 1.0), alpha))
    canvas.drawArc(cx: cx, cy: cy, radius: mPx(m, 7.0), startDeg: 0.0, endDeg: 360.0, color: withAlpha(BMW_LBLUE, alpha), lineWidth: mLine(m, 2.0), cap: DashLineCap.butt)
    // Centre digits.
    canvas.drawText(
        text: numberText, x: cx, y: cy - mPx(m, 79.0),
        size: mSp(m, 84.0), weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, alpha), align: DashTextAlign.center, monoDigits: true
    )
    canvas.drawText(
        text: "km/h", x: cx, y: cy - mPx(m, 22.0),
        size: mSp(m, 20.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha), align: DashTextAlign.center
    )
}

// MARK: - Power box (left of the gauge; real kW, G fallback per project convention)

private func drawBmwPowerBox(
    canvas: DashCanvas, ctx: DashThemeContext, pal: DashThemePalette, alpha: Double
) {
    if alpha <= 0.01 {
        return
    }
    let m = ctx.metrics
    let box = DashPath()
    box.addRoundedRect(DashRect(x: mWx(m, 36.0), y: mHy(m, 72.0), width: mWx(m, 160.0), height: mHy(m, 116.0)), mPx(m, 10.0))
    canvas.fillPath(path: box, color: withAlpha(pal.surfaceFill, alpha * 0.5))
    canvas.strokePath(path: box, color: withAlpha(pal.surfaceStroke, alpha), lineWidth: mLine(m, 1.5), cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
    canvas.drawText(
        text: "功率 POWER", x: mWx(m, 116.0), y: mHy(m, 91.0),
        size: mSp(m, 13.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha), align: DashTextAlign.center
    )
    if ctx.signals.hasPower {
        let watts = ctx.power.watts ?? ctx.fx.lastValidPowerWatts
        canvas.drawText(
            text: fmt1(watts / 1000.0), x: mWx(m, 136.0), y: mHy(m, 140.0),
            size: mSp(m, 44.0), weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, alpha), align: DashTextAlign.right, monoDigits: true
        )
        canvas.drawText(
            text: "KW", x: mWx(m, 144.0), y: mHy(m, 148.0),
            size: mSp(m, 18.0), weight: DashFontWeight.bold, color: withAlpha(BMW_LBLUE, alpha), align: DashTextAlign.left
        )
    } else {
        // GPS-only fallback (project convention): longitudinal G, labelled.
        canvas.drawText(
            text: fmtSigned2(ctx.s.longitudinalG), x: mWx(m, 116.0), y: mHy(m, 134.0),
            size: mSp(m, 32.0), weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, alpha), align: DashTextAlign.center, monoDigits: true
        )
        canvas.drawText(
            text: "G · 纵向加速度", x: mWx(m, 116.0), y: mHy(m, 164.0),
            size: mSp(m, 12.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha), align: DashTextAlign.center
        )
    }
}

// MARK: - Music strip (under the gauge; real media session + verified lyrics)
//
// Line 1: "title · artist" from the phone media session. Line 2: the
// current LRCLIB-verified synced lyric line when `media.lyricsLine` is
// non-empty; otherwise a thin real progress bar with elapsed/total times.
// No session: a single factual muted note — never fake track data.

private func drawBmwMusicStrip(
    canvas: DashCanvas, ctx: DashThemeContext, pal: DashThemePalette, alpha: Double
) {
    if alpha <= 0.01 {
        return
    }
    let m = ctx.metrics
    let media = ctx.s.media
    let cx = mWx(m, 420.0)
    if !media.hasData {
        canvas.drawText(
            text: "手机音乐未接入", x: cx, y: mHy(m, 337.0),
            size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha * 0.8), align: DashTextAlign.center
        )
        return
    }
    var titleLine = media.title
    if !media.artist.isEmpty {
        titleLine = "\(media.title) · \(media.artist)"
    }
    canvas.drawText(
        text: titleLine, x: cx, y: mHy(m, 335.0),
        size: mSp(m, 19.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, alpha), align: DashTextAlign.center
    )
    if !media.lyricsLine.isEmpty {
        canvas.drawText(
            text: media.lyricsLine, x: cx, y: mHy(m, 365.0),
            size: mSp(m, 15.0), weight: DashFontWeight.medium, color: withAlpha(DashColor(r: 125.0, g: 196.0, b: 255.0, a: 1.0), alpha), align: DashTextAlign.center
        )
        return
    }
    // No verified lyrics: real progress instead.
    let cur = dMax(0.0, media.positionSec)
    let dur = media.durationSec
    let bx = mWx(m, 320.0)
    let bw = mWx(m, 200.0)
    let by = mHy(m, 365.0)
    canvas.drawLine(x1: bx, y1: by, x2: bx + bw, y2: by, color: withAlpha(pal.trackFill, alpha), width: mLine(m, 3.0), cap: DashLineCap.round)
    if dur > 0.0 {
        canvas.drawLine(x1: bx, y1: by, x2: bx + bw * dClamp(cur / dur, 0.0, 1.0), y2: by, color: withAlpha(pal.textPrimary, alpha), width: mLine(m, 3.0), cap: DashLineCap.round)
    }
    let curMin = floorInt(cur / 60.0)
    let curSec = floorInt(cur - toDouble(curMin) * 60.0)
    canvas.drawText(
        text: "\(curMin):\(fmtInt2(curSec))", x: mWx(m, 312.0), y: by,
        size: mSp(m, 12.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha), align: DashTextAlign.right, monoDigits: true
    )
    if dur > 0.0 {
        let durMin = floorInt(dur / 60.0)
        let durSec = floorInt(dur - toDouble(durMin) * 60.0)
        canvas.drawText(
            text: "\(durMin):\(fmtInt2(durSec))", x: mWx(m, 528.0), y: by,
            size: mSp(m, 12.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, alpha), align: DashTextAlign.left, monoDigits: true
        )
    }
}

// MARK: - Main page (boot self-check + settled live cluster, sketch layout)

private func drawBmwMainPage(
    canvas: DashCanvas, ctx: DashThemeContext, stage: ResponsiveStage, pal: DashThemePalette,
    bootT: Double, modeCode: Int, modeColor: DashColor, modePulse: Double, pageAlpha: Double
) {
    let m = ctx.metrics
    let s = ctx.s
    let booting = bootT < 2.2

    // Background ambience inside the work area (outer canvas stays pure black).
    let wr = stage.workRect
    canvas.fillLinearGradient(
        rect: wr, x1: wr.minX, y1: wr.minY, x2: wr.minX, y2: wr.maxY,
        colors: [rgba(10.0, 13.0, 20.0, 1.0), rgba(6.0, 7.0, 11.0, 1.0)]
    )
    drawBmwSpeedBackdrop(canvas: canvas, ctx: ctx, pal: pal, rect: wr, alpha: pageAlpha, vpDesignX: 420.0, vpDesignY: 300.0)

    // Semicircle gauge (fixed sketch geometry; centred slightly higher
    // since the top status bar was removed by user request).
    let gx = mWx(m, 420.0)
    let gy = mHy(m, 300.0)
    let gr = mPx(m, 185.0)
    canvas.drawRadialGlow(cx: gx, cy: gy, radius: gr * 1.5, innerColor: withAlpha(modeColor, 0.10 * pageAlpha), outerColor: rgba(0.0, 0.0, 0.0, 0.0))
    var gaugeAlpha = pageAlpha
    var dispVal = s.speedKmh
    if booting {
        gaugeAlpha = pageAlpha * dClamp((bootT - 0.7) / 0.15, 0.0, 1.0)
        if bootT < 0.7 {
            dispVal = 0.0
        } else if bootT < 1.125 {
            dispVal = 120.0 * smoothstep((bootT - 0.7) / 0.425)
        } else if bootT < 1.55 {
            dispVal = 120.0 * (1.0 - smoothstep((bootT - 1.125) / 0.425))
        } else if bootT < 1.75 {
            dispVal = 0.0
        }
    }
    let arcBase = mixColor(BMW_LBLUE, modeColor, 0.35)
    let arcCol = mixColor(arcBase, pal.accentDanger, dClamp((dispVal - 94.0) / 26.0, 0.0, 1.0))
    drawBmwSemiGauge(
        canvas: canvas, m: m, pal: pal, cx: gx, cy: gy, r: gr,
        valueKmh: dispVal, numberText: "\(iMax(0, roundInt(dispVal)))",
        alpha: gaugeAlpha, arcColor: arcCol
    )

    // M stripes: assemble at the gauge centre, then fly to the band slot.
    if booting && bootT < 0.95 {
        if bootT < 0.5 {
            drawBmwMStripes(
                canvas: canvas, m: m, cx: mWx(m, 420.0), cy: mHy(m, 207.0), w: mWx(m, 118.0), h: mHy(m, 76.0),
                alpha: pageAlpha,
                p0: dClamp(bootT / 0.24, 0.0, 1.0),
                p1: dClamp((bootT - 0.13) / 0.24, 0.0, 1.0),
                p2: dClamp((bootT - 0.26) / 0.24, 0.0, 1.0)
            )
        } else {
            let p = smoothstep((bootT - 0.5) / 0.45)
            drawBmwMStripes(
                canvas: canvas, m: m,
                cx: mWx(m, dLerp(420.0, 58.0, p)), cy: mHy(m, dLerp(207.0, 440.0, p)),
                w: mWx(m, dLerp(118.0, 52.0, p)), h: mHy(m, dLerp(76.0, 32.0, p)),
                alpha: pageAlpha, p0: 1.0, p1: 1.0, p2: 1.0
            )
            if p > 0.01 {
                canvas.drawText(
                    text: "M5100", x: mWx(m, 92.0), y: mHy(m, 440.0),
                    size: mSp(m, 24.0), weight: DashFontWeight.bold, color: withAlpha(pal.textPrimary, pageAlpha * p), align: DashTextAlign.left
                )
            }
        }
    }

    // Power box, music strip, bottom band stagger in after the sweep.
    let powerA = booting ? dClamp((bootT - 1.55) / 0.25, 0.0, 1.0) : 1.0
    drawBmwPowerBox(canvas: canvas, ctx: ctx, pal: pal, alpha: pageAlpha * powerA)
    let musicA = booting ? dClamp((bootT - 1.75) / 0.25, 0.0, 1.0) : 1.0
    drawBmwMusicStrip(canvas: canvas, ctx: ctx, pal: pal, alpha: pageAlpha * musicA)
    drawBmwBottomBand(
        canvas: canvas, ctx: ctx, pal: pal, alpha: pageAlpha,
        bootT: booting ? bootT : -1.0, drawLogo: !(booting && bootT < 0.95)
    )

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
    drawBmwSpeedBackdrop(
        canvas: canvas, ctx: ctx, pal: pal,
        rect: DashRect(x: 0.0, y: wr.topInset, width: wr.width, height: wr.height - wr.topInset),
        alpha: pageAlpha, vpDesignX: 300.0, vpDesignY: 252.0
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

// MARK: - P page backdrop (calm horizontal particles)
//
// Parked counterpart to the tunnel backdrop: ~30 faint blue dots and
// short streaks drift horizontally at 7-26 design px/s across the frame
// (pure functions of hash + wall clock, no state). The native floating
// card zone (design x 584-768, y 48-216) is kept completely clear —
// particles that would enter it are skipped, on top of the renderer's
// own keepout clipping.

private func drawBmwParkBackdrop(
    canvas: DashCanvas, ctx: DashThemeContext, alpha: Double
) {
    if alpha <= 0.01 {
        return
    }
    let m = ctx.metrics
    canvas.drawRadialGlow(cx: mWx(m, 424.0), cy: mHy(m, 250.0), radius: mPx(m, 330.0), innerColor: rgba(16.0, 42.0, 78.0, 0.13 * alpha), outerColor: rgba(0.0, 0.0, 0.0, 0.0))
    let cols: [DashColor] = [
        DashColor(r: 96.0, g: 158.0, b: 255.0, a: 1.0),
        DashColor(r: 110.0, g: 190.0, b: 255.0, a: 1.0),
        DashColor(r: 80.0, g: 130.0, b: 220.0, a: 1.0),
        DashColor(r: 140.0, g: 200.0, b: 255.0, a: 1.0)
    ]
    var i = 0
    while i < 30 {
        let h1 = hashUnit(i, 911)
        let h2 = hashUnit(i, 913)
        let h3 = hashUnit(i, 917)
        let h4 = hashUnit(i, 919)
        let h5 = hashUnit(i, 923)
        let y = 58.0 + h2 * 344.0
        let speed = 7.0 + 19.0 * h3
        let x = dRem(h4 * 908.0 + speed * ctx.now, 908.0) - 30.0
        var len = 34.0
        if h5 < 0.40 {
            len = 0.0
        } else if h5 < 0.55 {
            len = 8.0
        } else if h5 < 0.70 {
            len = 14.0
        } else if h5 < 0.85 {
            len = 22.0
        }
        // Native floating-card keepout (with a small pad): skip.
        let inKeep = x + len > 578.0 && x < 774.0 && y > 42.0 && y < 222.0
        if !inKeep {
            let a = alpha * (0.12 + 0.24 * h1)
            let col = cols[i % 4]
            if len <= 0.0 {
                canvas.fillCircle(cx: mWx(m, x), cy: mHy(m, y), radius: mPx(m, 1.0 + 1.1 * h1), color: withAlpha(col, a))
            } else {
                canvas.drawLine(x1: mWx(m, x), y1: mHy(m, y), x2: mWx(m, x + len), y2: mHy(m, y), color: withAlpha(col, a), width: mLine(m, 1.4), cap: DashLineCap.round)
            }
        }
        i += 1
    }
}

// MARK: - Scooter silhouette (pure vector tracing of the reference artwork)
//
// Community themes are pure-vector (the sync validator forbids drawImage),
// so the generated M5-style artwork is traced here as a dark filled side
// profile with blue rim light: windscreen edge, front crease, seat line,
// rear panel, floorboard edge and wheel-arch arcs. It is a stylised line
// tracing of the reference composition (side profile facing left), not
// the bitmap itself.
//
// Round 7: the tracing is pre-scaled by 0.80 (transform baked into the
// constants — the sync transpiler has no local functions) so the whole
// bike sits in the P page's mid-lower zone
// (design x 199-547, y 179-395): windscreen tip well below the music
// block, ground shadow clear of the bottom band. The old full-size
// placement (y 124-412) let the windscreen line slash through the music
// title/progress rows. The mirror stalk/dot is dropped — at this size it
// read as stray clutter crossing the text zone.

private func drawBmwScooterSilhouette(
    canvas: DashCanvas, m: DashScaleMetrics, alpha: Double
) {
    if alpha <= 0.01 {
        return
    }
    // Ground glow + shadow.
    canvas.drawRadialGlow(cx: mWx(m, 375.0), cy: mHy(m, 377.0), radius: mPx(m, 168.0), innerColor: rgba(38.0, 105.0, 185.0, 0.10 * alpha), outerColor: rgba(0.0, 0.0, 0.0, 0.0))
    let shadow = DashPath()
    shadow.moveTo(mWx(m, 207.0), mHy(m, 383.4))
    shadow.quadTo(mWx(m, 375.0), mHy(m, 372.2), mWx(m, 543.0), mHy(m, 383.4))
    shadow.quadTo(mWx(m, 375.0), mHy(m, 394.6), mWx(m, 207.0), mHy(m, 383.4))
    shadow.close()
    canvas.fillPath(path: shadow, color: rgba(0.0, 0.0, 0.0, 0.35 * alpha))
    // Body blob (side profile, facing left; wheels are drawn over it).
    let body = DashPath()
    body.moveTo(mWx(m, 231.8), mHy(m, 181.8))
    body.quadTo(mWx(m, 217.4), mHy(m, 209.0), mWx(m, 209.4), mHy(m, 236.2))
    body.quadTo(mWx(m, 199.8), mHy(m, 260.2), mWx(m, 204.6), mHy(m, 282.6))
    body.quadTo(mWx(m, 211.0), mHy(m, 314.6), mWx(m, 241.4), mHy(m, 332.2))
    body.lineTo(mWx(m, 303.8), mHy(m, 340.2))
    body.lineTo(mWx(m, 423.8), mHy(m, 340.2))
    body.quadTo(mWx(m, 467.0), mHy(m, 335.4), mWx(m, 487.8), mHy(m, 309.8))
    body.quadTo(mWx(m, 511.8), mHy(m, 282.6), mWx(m, 518.2), mHy(m, 257.0))
    body.quadTo(mWx(m, 483.0), mHy(m, 244.2), mWx(m, 433.4), mHy(m, 250.6))
    body.quadTo(mWx(m, 379.0), mHy(m, 255.4), mWx(m, 348.6), mHy(m, 261.8))
    body.quadTo(mWx(m, 319.8), mHy(m, 266.6), mWx(m, 310.2), mHy(m, 249.0))
    body.quadTo(mWx(m, 299.0), mHy(m, 220.2), mWx(m, 292.6), mHy(m, 199.4))
    body.quadTo(mWx(m, 275.0), mHy(m, 183.4), mWx(m, 252.6), mHy(m, 180.2))
    body.quadTo(mWx(m, 239.8), mHy(m, 178.6), mWx(m, 231.8), mHy(m, 181.8))
    body.close()
    canvas.fillPath(path: body, color: rgba(17.0, 24.0, 36.0, 0.94 * alpha))
    // Handlebar (dark, over the body top; mirror stalk dropped in round 7).
    canvas.drawLine(x1: mWx(m, 275.0), y1: mHy(m, 189.8), x2: mWx(m, 300.6), y2: mHy(m, 183.4), color: rgba(17.0, 24.0, 36.0, alpha), width: mLine(m, 4.0), cap: DashLineCap.round)
    // Wheels: tyre ring, rim ring, spokes, hub.
    var wi = 0
    while wi < 2 {
        let wcx = wi == 0 ? mWx(m, 249.4) : mWx(m, 492.6)
        let wcy = mHy(m, 346.6)
        canvas.drawArc(cx: wcx, cy: wcy, radius: mPx(m, 31.2), startDeg: 0.0, endDeg: 360.0, color: rgba(8.0, 10.0, 14.0, 0.95 * alpha), lineWidth: mLine(m, 10.4), cap: DashLineCap.butt)
        canvas.drawArc(cx: wcx, cy: wcy, radius: mPx(m, 21.6), startDeg: 0.0, endDeg: 360.0, color: rgba(120.0, 140.0, 165.0, 0.55 * alpha), lineWidth: mLine(m, 1.6), cap: DashLineCap.butt)
        var sk = 0
        while sk < 5 {
            let th = (20.0 + toDouble(sk) * 72.0) * DASH_PI / 180.0
            canvas.drawLine(
                x1: wcx, y1: wcy,
                x2: wcx + mPx(m, 20.0) * dCos(th), y2: wcy + mPx(m, 20.0) * dSin(th),
                color: rgba(120.0, 140.0, 165.0, 0.40 * alpha), width: mLine(m, 1.6), cap: DashLineCap.butt
            )
            sk += 1
        }
        canvas.fillCircle(cx: wcx, cy: wcy, radius: mPx(m, 4.0), color: rgba(120.0, 140.0, 165.0, 0.6 * alpha))
        wi += 1
    }
    // Rim light: glow pass (wide, faint) then core pass (thin, bright).
    var pass = 0
    while pass < 2 {
        let glowPass = pass == 0
        let lc = glowPass ? rgba(90.0, 175.0, 255.0, 0.16 * alpha) : rgba(140.0, 205.0, 255.0, 0.85 * alpha)
        let lw = glowPass ? mLine(m, 4.0) : mLine(m, 1.4)
        let screen = DashPath()
        screen.moveTo(mWx(m, 231.8), mHy(m, 181.8))
        screen.quadTo(mWx(m, 217.4), mHy(m, 209.0), mWx(m, 209.4), mHy(m, 236.2))
        canvas.strokePath(path: screen, color: lc, lineWidth: lw, cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
        let crease = DashPath()
        crease.moveTo(mWx(m, 215.8), mHy(m, 252.2))
        crease.quadTo(mWx(m, 227.0), mHy(m, 282.6), mWx(m, 239.8), mHy(m, 305.0))
        canvas.strokePath(path: crease, color: lc, lineWidth: lw, cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
        let seat = DashPath()
        seat.moveTo(mWx(m, 348.6), mHy(m, 261.8))
        seat.quadTo(mWx(m, 428.6), mHy(m, 249.0), mWx(m, 515.0), mHy(m, 255.4))
        canvas.strokePath(path: seat, color: lc, lineWidth: lw, cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
        let rear = DashPath()
        rear.moveTo(mWx(m, 487.8), mHy(m, 309.8))
        rear.quadTo(mWx(m, 508.6), mHy(m, 282.6), mWx(m, 515.0), mHy(m, 261.8))
        canvas.strokePath(path: rear, color: lc, lineWidth: lw, cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
        canvas.drawLine(x1: mWx(m, 303.8), y1: mHy(m, 340.2), x2: mWx(m, 423.8), y2: mHy(m, 340.2), color: lc, width: lw, cap: DashLineCap.round)
        canvas.drawArc(cx: mWx(m, 249.4), cy: mHy(m, 346.6), radius: mPx(m, 37.6), startDeg: 180.0, endDeg: 360.0, color: lc, lineWidth: lw, cap: DashLineCap.round)
        canvas.drawArc(cx: mWx(m, 492.6), cy: mHy(m, 346.6), radius: mPx(m, 37.6), startDeg: 180.0, endDeg: 360.0, color: lc, lineWidth: lw, cap: DashLineCap.round)
        pass += 1
    }
    // Headlight slit (bright core only).
    canvas.drawLine(x1: mWx(m, 205.4), y1: mHy(m, 255.4), x2: mWx(m, 224.6), y2: mHy(m, 260.2), color: rgba(190.0, 225.0, 255.0, 0.9 * alpha), width: mLine(m, 1.6), cap: DashLineCap.round)
}

// MARK: - P page (parked 6 s: scooter hero + real music + shared bars)
//
// Replaces the old standalone music page: the parked screen now carries
// the music module itself (stylised vinyl cover, real title/artist and
// progress from the phone media session; labelled demo when no session),
// the vector scooter silhouette in the mid-lower centre, a P badge at
// its lower left, and the same bottom band as the main page. The old top
// status bar was removed entirely in round 7 (user request — it was the
// main source of crowding). The top-right stays pure black for the
// native floating card (particles avoid it too).
//
// Round 7 zoning (design coords, no shared bands): music block
// y 40-165 at the top-left, scooter y 179-395 below it, bottom band
// hairline at y 410. Every zone keeps clear air from its neighbours.

private func drawBmwParkPage(
    canvas: DashCanvas, ctx: DashThemeContext, pal: DashThemePalette,
    modeColor: DashColor, pageAlpha: Double
) {
    let m = ctx.metrics
    let sp = ctx.screen
    let s = ctx.s
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: sp.topInset, width: sp.width, height: sp.height - sp.topInset),
        x1: 0.0, y1: sp.topInset, x2: 0.0, y2: sp.height,
        colors: [rgba(10.0, 13.0, 20.0, 1.0), rgba(6.0, 7.0, 11.0, 1.0)]
    )
    drawBmwParkBackdrop(canvas: canvas, ctx: ctx, alpha: pageAlpha)
    drawBmwScooterSilhouette(canvas: canvas, m: m, alpha: pageAlpha)

    // Bottom band (settled state).
    drawBmwBottomBand(canvas: canvas, ctx: ctx, pal: pal, alpha: pageAlpha, bootT: -1.0, drawLogo: true)

    // Music module: vinyl cover box + title/artist/progress. Its own
    // block at the top-left (y 40-165), clear of everything else.
    let cover = DashPath()
    cover.addRoundedRect(DashRect(x: mWx(m, 36.0), y: mHy(m, 40.0), width: mWx(m, 104.0), height: mHy(m, 104.0)), mPx(m, 10.0))
    canvas.fillPath(path: cover, color: withAlpha(DashColor(r: 14.0, g: 22.0, b: 36.0, a: 1.0), pageAlpha))
    canvas.strokePath(path: cover, color: withAlpha(DashColor(r: 70.0, g: 88.0, b: 110.0, a: 1.0), pageAlpha), lineWidth: mLine(m, 1.0), cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
    let vcx = mWx(m, 88.0)
    let vcy = mHy(m, 92.0)
    canvas.fillCircle(cx: vcx, cy: vcy, radius: mPx(m, 40.0), color: withAlpha(DashColor(r: 8.0, g: 10.0, b: 14.0, a: 1.0), pageAlpha))
    canvas.drawArc(cx: vcx, cy: vcy, radius: mPx(m, 40.0), startDeg: 0.0, endDeg: 360.0, color: withAlpha(DashColor(r: 58.0, g: 72.0, b: 92.0, a: 1.0), pageAlpha), lineWidth: mLine(m, 1.0), cap: DashLineCap.butt)
    canvas.drawArc(cx: vcx, cy: vcy, radius: mPx(m, 33.0), startDeg: 0.0, endDeg: 360.0, color: withAlpha(DashColor(r: 34.0, g: 44.0, b: 60.0, a: 1.0), pageAlpha), lineWidth: mLine(m, 1.0), cap: DashLineCap.butt)
    canvas.drawArc(cx: vcx, cy: vcy, radius: mPx(m, 27.0), startDeg: 0.0, endDeg: 360.0, color: withAlpha(DashColor(r: 34.0, g: 44.0, b: 60.0, a: 1.0), pageAlpha), lineWidth: mLine(m, 1.0), cap: DashLineCap.butt)
    canvas.drawArc(cx: vcx, cy: vcy, radius: mPx(m, 40.0), startDeg: -60.0, endDeg: 40.0, color: withAlpha(BMW_LBLUE, pageAlpha), lineWidth: mLine(m, 2.0), cap: DashLineCap.round)
    canvas.fillCircle(cx: vcx, cy: vcy, radius: mPx(m, 13.0), color: withAlpha(DashColor(r: 0.0, g: 82.0, b: 170.0, a: 1.0), pageAlpha))
    canvas.fillCircle(cx: vcx, cy: vcy, radius: mPx(m, 2.6), color: withAlpha(DashColor(r: 10.0, g: 14.0, b: 20.0, a: 1.0), pageAlpha))

    // Resolve display data: real session, or clearly labelled demo.
    let media = s.media
    let real = media.hasData
    var titleText = "演示曲目 Demo Track"
    var artistText = "占位演示数据 · 未读到手机播放信息"
    var cur = dRem(ctx.now, 214.0)
    var dur = 214.0
    var playing = false
    if real {
        titleText = media.title
        artistText = media.artist.isEmpty ? "手机播放器" : media.artist
        cur = dMax(0.0, media.positionSec)
        dur = media.durationSec
        playing = media.isPlaying
    }
    canvas.drawText(
        text: real ? "音乐 MEDIA" : "音乐 MEDIA · 演示", x: mWx(m, 160.0), y: mHy(m, 58.0),
        size: mSp(m, 15.0), weight: DashFontWeight.medium, color: withAlpha(real ? BMW_LBLUE : pal.accentWarn, pageAlpha), align: DashTextAlign.left
    )
    canvas.drawText(
        text: titleText, x: mWx(m, 160.0), y: mHy(m, 90.0),
        size: mSp(m, 26.0), weight: DashFontWeight.heavy, color: withAlpha(pal.textPrimary, pageAlpha), align: DashTextAlign.left
    )
    canvas.drawText(
        text: artistText, x: mWx(m, 160.0), y: mHy(m, 118.0),
        size: mSp(m, 15.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left
    )
    // Progress line + times.
    let px0 = mWx(m, 160.0)
    let px1 = mWx(m, 480.0)
    let py = mHy(m, 138.0)
    canvas.drawLine(x1: px0, y1: py, x2: px1, y2: py, color: withAlpha(pal.trackFill, pageAlpha), width: mLine(m, 3.0), cap: DashLineCap.round)
    if dur > 0.0 {
        let fx = px0 + (px1 - px0) * dClamp(cur / dur, 0.0, 1.0)
        canvas.drawLine(x1: px0, y1: py, x2: fx, y2: py, color: withAlpha(BMW_LBLUE, pageAlpha), width: mLine(m, 3.0), cap: DashLineCap.round)
        canvas.fillCircle(cx: fx, cy: py, radius: mPx(m, 4.0), color: withAlpha(pal.textPrimary, pageAlpha))
    }
    let curMin = floorInt(cur / 60.0)
    let curSec = floorInt(cur - toDouble(curMin) * 60.0)
    canvas.drawText(
        text: "\(curMin):\(fmtInt2(curSec))", x: px0, y: mHy(m, 158.0),
        size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.left, monoDigits: true
    )
    var totalText = "--:--"
    if dur > 0.0 {
        let durMin = floorInt(dur / 60.0)
        let durSec = floorInt(dur - toDouble(durMin) * 60.0)
        totalText = "\(durMin):\(fmtInt2(durSec))"
    }
    canvas.drawText(
        text: totalText, x: px1, y: mHy(m, 158.0),
        size: mSp(m, 14.0), weight: DashFontWeight.medium, color: withAlpha(pal.textMuted, pageAlpha), align: DashTextAlign.right, monoDigits: true
    )
    // Play/pause state icon.
    let iconBox = DashPath()
    iconBox.addRoundedRect(DashRect(x: mWx(m, 486.0), y: mHy(m, 44.0), width: mWx(m, 26.0), height: mHy(m, 26.0)), mPx(m, 6.0))
    canvas.strokePath(path: iconBox, color: withAlpha(DashColor(r: 70.0, g: 88.0, b: 110.0, a: 1.0), pageAlpha), lineWidth: mLine(m, 1.0), cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
    let icx = mWx(m, 499.0)
    let icy = mHy(m, 57.0)
    if playing {
        canvas.drawLine(x1: icx - mPx(m, 4.0), y1: icy - mPx(m, 6.0), x2: icx - mPx(m, 4.0), y2: icy + mPx(m, 6.0), color: withAlpha(pal.textSecondary, pageAlpha), width: mLine(m, 3.5), cap: DashLineCap.round)
        canvas.drawLine(x1: icx + mPx(m, 4.0), y1: icy - mPx(m, 6.0), x2: icx + mPx(m, 4.0), y2: icy + mPx(m, 6.0), color: withAlpha(pal.textSecondary, pageAlpha), width: mLine(m, 3.5), cap: DashLineCap.round)
    } else {
        let tri = DashPath()
        tri.moveTo(icx - mPx(m, 4.0), icy - mPx(m, 6.0))
        tri.lineTo(icx + mPx(m, 6.0), icy)
        tri.lineTo(icx - mPx(m, 4.0), icy + mPx(m, 6.0))
        tri.close()
        canvas.fillPath(path: tri, color: withAlpha(pal.textSecondary, pageAlpha))
    }

    // P badge (lower left of the scooter, clear of its lines, the music
    // block above and the native card zone at the top-right).
    let pbx = mWx(m, 112.0)
    let pby = mHy(m, 300.0)
    canvas.fillCircle(cx: pbx, cy: pby, radius: mPx(m, 23.0), color: withAlpha(DashColor(r: 10.0, g: 16.0, b: 26.0, a: 1.0), pageAlpha))
    canvas.drawArc(cx: pbx, cy: pby, radius: mPx(m, 23.0), startDeg: 0.0, endDeg: 360.0, color: withAlpha(DashColor(r: 86.0, g: 130.0, b: 180.0, a: 1.0), pageAlpha), lineWidth: mLine(m, 2.0), cap: DashLineCap.butt)
    canvas.drawText(
        text: "P", x: pbx, y: pby - mPx(m, 2.0),
        size: mSp(m, 28.0), weight: DashFontWeight.bold, color: withAlpha(DashColor(r: 190.0, g: 215.0, b: 245.0, a: 1.0), pageAlpha), align: DashTextAlign.center
    )
    canvas.drawText(
        text: "驻车", x: pbx, y: pby + mPx(m, 33.0),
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
        st.bgLastStamp = -1.0
        st.bgTintStamp = -1.0
    }
    let bootT = now - st.startStamp

    // Speed-reactive backdrop state: exponential smoothing of the real speed
    // fraction plus a flow phase advanced at a speed-proportional rate, so
    // the background trails answer the throttle instead of looping blindly.
    let bgTarget = dClamp(s.speedKmh / dMax(60.0, s.maxScaleKmh), 0.0, 1.0)
    if st.bgLastStamp < 0.0 {
        st.bgSpeedFrac = bgTarget
        st.bgLastStamp = now
    } else {
        let dt = dClamp(now - st.bgLastStamp, 0.0, 0.25)
        st.bgLastStamp = now
        let aBg = 1.0 - dExp(-dt / 0.35)
        st.bgSpeedFrac += (bgTarget - st.bgSpeedFrac) * aBg
        st.bgPhase = dRem(st.bgPhase + dt * (0.030 + 1.00 * st.bgSpeedFrac * st.bgSpeedFrac), 64.0)
    }
    // NaN insurance (round 7): a glitched telemetry sample (NaN speed)
    // must never poison the backdrop state permanently — NaN fails both
    // range comparisons, so reset to a sane parked state if it appears.
    if !(st.bgSpeedFrac >= 0.0) && !(st.bgSpeedFrac <= 1.0) {
        st.bgSpeedFrac = 0.0
    }
    if !(st.bgPhase >= 0.0) && !(st.bgPhase <= 64.0) {
        st.bgPhase = 0.0
    }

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

    // Parked tracking for the P page trigger.
    if s.speedKmh < 1.0 {
        if st.parkedSince < 0.0 {
            st.parkedSince = now
        }
    } else {
        st.parkedSince = -1.0
    }

    // State-driven page machine (no key/gesture events exist in the theme API).
    var want = 0
    if bootT < 2.2 {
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
            drawBmwParkPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: 1.0 - pageP)
        } else {
            drawBmwMainPage(canvas: canvas, ctx: ctx, stage: stage, pal: pal, bootT: 99.0, modeCode: st.modeCode, modeColor: modeColor, modePulse: modePulse, pageAlpha: 1.0 - pageP)
        }
        canvas.restore()
        canvas.save()
        canvas.translate(dx: 30.0 * (1.0 - pageP) * dirS * ctx.metrics.widthScale, dy: 0.0)
        if st.page == 1 {
            drawBmwPowerPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: pageP)
        } else if st.page == 2 {
            drawBmwParkPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: pageP)
        } else {
            drawBmwMainPage(canvas: canvas, ctx: ctx, stage: stage, pal: pal, bootT: bootT, modeCode: st.modeCode, modeColor: modeColor, modePulse: modePulse, pageAlpha: pageP)
        }
        canvas.restore()
    } else {
        if st.page == 1 {
            drawBmwPowerPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: 1.0)
        } else if st.page == 2 {
            drawBmwParkPage(canvas: canvas, ctx: ctx, pal: pal, modeColor: modeColor, pageAlpha: 1.0)
        } else {
            drawBmwMainPage(canvas: canvas, ctx: ctx, stage: stage, pal: pal, bootT: bootT, modeCode: st.modeCode, modeColor: modeColor, modePulse: modePulse, pageAlpha: 1.0)
        }
    }

    canvas.restore()
}
