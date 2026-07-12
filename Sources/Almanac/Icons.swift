import SwiftUI

/// The fun in the black-and-white: a small family of hand-drawn line
/// glyphs, one per section, all stroked the same weight in ink.
/// Each draws in a unit square; use `.glyph()` to size it.
enum Glyph: String {
    case sun, cloud, calendar, check, route, mail, book, gear, bell, refresh

    @ViewBuilder var shape: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            Path { p in Self.draw(self, into: &p, s: s) }
                .stroke(style: StrokeStyle(lineWidth: max(1.2, s * 0.09),
                                           lineCap: .round, lineJoin: .round))
        }
    }

    static func draw(_ g: Glyph, into p: inout Path, s: CGFloat) {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
        switch g {
        case .sun:
            p.addEllipse(in: CGRect(x: 0.30 * s, y: 0.30 * s, width: 0.40 * s, height: 0.40 * s))
            for a in stride(from: 0.0, to: 360.0, by: 45.0) {
                let r = a * .pi / 180
                p.move(to: pt(0.5 + 0.31 * cos(r), 0.5 + 0.31 * sin(r)))
                p.addLine(to: pt(0.5 + 0.44 * cos(r), 0.5 + 0.44 * sin(r)))
            }
        case .cloud:
            p.move(to: pt(0.22, 0.68))
            p.addQuadCurve(to: pt(0.30, 0.42), control: pt(0.10, 0.48))
            p.addQuadCurve(to: pt(0.58, 0.36), control: pt(0.42, 0.22))
            p.addQuadCurve(to: pt(0.80, 0.50), control: pt(0.78, 0.32))
            p.addQuadCurve(to: pt(0.74, 0.68), control: pt(0.94, 0.60))
            p.closeSubpath()
        case .calendar:
            p.addRoundedRect(in: CGRect(x: 0.16 * s, y: 0.22 * s, width: 0.68 * s, height: 0.62 * s),
                             cornerSize: CGSize(width: 0.06 * s, height: 0.06 * s))
            p.move(to: pt(0.16, 0.40)); p.addLine(to: pt(0.84, 0.40))
            p.move(to: pt(0.34, 0.12)); p.addLine(to: pt(0.34, 0.28))
            p.move(to: pt(0.66, 0.12)); p.addLine(to: pt(0.66, 0.28))
            p.move(to: pt(0.32, 0.58)); p.addLine(to: pt(0.44, 0.58))
        case .check:
            p.addEllipse(in: CGRect(x: 0.14 * s, y: 0.14 * s, width: 0.72 * s, height: 0.72 * s))
            p.move(to: pt(0.34, 0.52))
            p.addLine(to: pt(0.46, 0.64))
            p.addLine(to: pt(0.68, 0.38))
        case .route:
            p.move(to: pt(0.16, 0.80))
            p.addCurve(to: pt(0.52, 0.52), control1: pt(0.34, 0.82), control2: pt(0.30, 0.52))
            p.addCurve(to: pt(0.80, 0.26), control1: pt(0.74, 0.52), control2: pt(0.62, 0.24))
            p.move(to: pt(0.68, 0.24)); p.addLine(to: pt(0.82, 0.24)); p.addLine(to: pt(0.82, 0.38))
            p.addEllipse(in: CGRect(x: 0.10 * s, y: 0.74 * s, width: 0.12 * s, height: 0.12 * s))
        case .mail:
            p.addRoundedRect(in: CGRect(x: 0.14 * s, y: 0.26 * s, width: 0.72 * s, height: 0.50 * s),
                             cornerSize: CGSize(width: 0.05 * s, height: 0.05 * s))
            p.move(to: pt(0.16, 0.30))
            p.addLine(to: pt(0.50, 0.55))
            p.addLine(to: pt(0.84, 0.30))
        case .book:
            p.move(to: pt(0.50, 0.26))
            p.addQuadCurve(to: pt(0.16, 0.22), control: pt(0.32, 0.14))
            p.addLine(to: pt(0.16, 0.74))
            p.addQuadCurve(to: pt(0.50, 0.80), control: pt(0.32, 0.68))
            p.addQuadCurve(to: pt(0.84, 0.74), control: pt(0.68, 0.68))
            p.addLine(to: pt(0.84, 0.22))
            p.addQuadCurve(to: pt(0.50, 0.26), control: pt(0.68, 0.14))
            p.move(to: pt(0.50, 0.26)); p.addLine(to: pt(0.50, 0.80))
        case .gear:
            p.addEllipse(in: CGRect(x: 0.36 * s, y: 0.36 * s, width: 0.28 * s, height: 0.28 * s))
            for a in stride(from: 0.0, to: 360.0, by: 60.0) {
                let r = a * .pi / 180
                p.move(to: pt(0.5 + 0.22 * cos(r), 0.5 + 0.22 * sin(r)))
                p.addLine(to: pt(0.5 + 0.34 * cos(r), 0.5 + 0.34 * sin(r)))
            }
        case .bell:
            p.move(to: pt(0.28, 0.66))
            p.addQuadCurve(to: pt(0.34, 0.36), control: pt(0.26, 0.44))
            p.addQuadCurve(to: pt(0.66, 0.36), control: pt(0.50, 0.16))
            p.addQuadCurve(to: pt(0.72, 0.66), control: pt(0.74, 0.44))
            p.addLine(to: pt(0.28, 0.66))
            p.move(to: pt(0.44, 0.74))
            p.addQuadCurve(to: pt(0.56, 0.74), control: pt(0.50, 0.80))
        case .refresh:
            p.addArc(center: pt(0.5, 0.5), radius: 0.30 * s,
                     startAngle: .degrees(30), endAngle: .degrees(300), clockwise: false)
            p.move(to: pt(0.72, 0.20)); p.addLine(to: pt(0.76, 0.36)); p.addLine(to: pt(0.60, 0.38))
        }
    }
}

/// A sized, colored glyph ready to sit beside a label.
struct GlyphView: View {
    let glyph: Glyph
    var size: CGFloat = 13
    var color: Color = Mono.ink
    var body: some View {
        glyph.shape
            .foregroundStyle(color)
            .frame(width: size, height: size)
    }
}
