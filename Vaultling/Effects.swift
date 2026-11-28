import SwiftUI

/// Horizontal shake. Add whole numbers to `animatableData` (inside withAnimation) to shake.
struct Shake: GeometryEffect {
    var amount: CGFloat = 8
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(
            translationX: amount * sin(animatableData * .pi * 2),
            y: amount * 0.4 * cos(animatableData * .pi * 3)))
    }
}

/// Rays, shockwave rings and sparks, all drawn from the time since `start`.
struct BurstEffect: View {
    let start: Date
    let colors: [Color]
    var count = 40
    var rays = 0
    var rings = 1
    var power: Double = 1
    var duration: Double = 1.8

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSince(start)
                guard t >= 0, t < duration else { return }
                let cx = Double(size.width) / 2
                let cy = Double(size.height) / 2
                let col: [Color] = colors.isEmpty ? [Color.white] : colors

                // Core glow
                if t < 0.5 {
                    let r = 60 + t * 500 * power
                    let a = 1 - t / 0.5
                    ctx.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                             with: .color(Color.white.opacity(0.5 * a)))
                }

                // Rays
                if rays > 0 {
                    let fade = max(0, 1 - t / (duration * 0.7))
                    let rad = Double(max(size.width, size.height)) * 0.8 * min(1, t * 3)
                    for i in 0..<rays {
                        let a = Double(i) / Double(rays) * 2 * Double.pi + t * 0.5
                        let w = 0.07
                        var p = Path()
                        p.move(to: CGPoint(x: cx, y: cy))
                        p.addLine(to: CGPoint(x: cx + cos(a - w) * rad, y: cy + sin(a - w) * rad))
                        p.addLine(to: CGPoint(x: cx + cos(a + w) * rad, y: cy + sin(a + w) * rad))
                        p.closeSubpath()
                        ctx.fill(p, with: .color(col[i % col.count].opacity(0.35 * fade)))
                    }
                }

                // Rings
                for k in 0..<rings {
                    let tt = t - Double(k) * 0.14
                    guard tt > 0, tt < 0.9 else { continue }
                    let pr = tt / 0.9
                    let r = pr * 300 * power
                    let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                    ctx.stroke(Path(ellipseIn: rect),
                               with: .color(col[k % col.count].opacity(1 - pr)),
                               lineWidth: 7 * (1 - pr) + 1)
                }

                // Sparks
                for i in 0..<count {
                    let life = 0.8 + hash01(i, 3) * 0.9
                    guard t < life else { continue }
                    let ang = hash01(i, 1) * 2 * Double.pi
                    let speed = (120 + hash01(i, 2) * 260) * power
                    let d = speed * t * (1 - 0.3 * t)
                    let x = cx + cos(ang) * d
                    let y = cy + sin(ang) * d + 140 * t * t
                    let fade = 1 - t / life
                    let sz = (2 + hash01(i, 4) * 4) * (0.4 + 0.6 * fade)
                    let color = col[i % col.count].opacity(fade)
                    if i % 3 == 0 {
                        var p = Path()
                        p.move(to: CGPoint(x: x - sz * 2, y: y))
                        p.addLine(to: CGPoint(x: x + sz * 2, y: y))
                        p.move(to: CGPoint(x: x, y: y - sz * 2))
                        p.addLine(to: CGPoint(x: x, y: y + sz * 2))
                        ctx.stroke(p, with: .color(color), lineWidth: 1.6)
                    } else {
                        ctx.fill(Path(ellipseIn: CGRect(x: x - sz, y: y - sz, width: sz * 2, height: sz * 2)),
                                 with: .color(color))
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// The burst used when a card is revealed. Bigger for rarer cards.
struct RarityBurst: View {
    let rarity: Rarity
    let start: Date

    var body: some View {
        switch rarity {
        case .common:
            BurstEffect(start: start, colors: [.white, rgb(0.85, 0.6, 0.35)],
                        count: 14, rings: 1, power: 0.6, duration: 1.2)
        case .uncommon:
            BurstEffect(start: start, colors: [.white, rgb(0.8, 0.85, 0.95)],
                        count: 22, rings: 1, power: 0.8, duration: 1.3)
        case .rare:
            BurstEffect(start: start, colors: [Theme.gold, .yellow, .white],
                        count: 40, rings: 2, power: 1.0, duration: 1.5)
        case .epic:
            BurstEffect(start: start, colors: [Theme.cyan, Theme.azure, .white, Theme.violet],
                        count: 60, rays: 12, rings: 3, power: 1.2, duration: 1.8)
        case .legendary:
            BurstEffect(start: start, colors: [.pink, .orange, .yellow, .green, Theme.cyan, Theme.violet, .white],
                        count: 100, rays: 18, rings: 4, power: 1.5, duration: 2.4)
        }
    }
}

/// Slowly rising twinkling dots.
struct AmbientSparkles: View {
    var color: Color = .white
    var count = 26

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSinceReferenceDate
                let h = Double(size.height)
                let w = Double(size.width)
                for i in 0..<count {
                    let x = hash01(i, 11) * w
                    let speed = 12 + hash01(i, 12) * 30
                    var y = hash01(i, 13) * h - t * speed
                    y = y.truncatingRemainder(dividingBy: h)
                    if y < 0 { y += h }
                    let tw = 0.5 + 0.5 * sin(t * (1 + hash01(i, 14) * 2) + hash01(i, 15) * 6)
                    let r = 1.2 + hash01(i, 16) * 2.2
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                             with: .color(color.opacity(0.2 + 0.7 * tw)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}
