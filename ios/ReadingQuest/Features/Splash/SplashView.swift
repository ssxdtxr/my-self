import SwiftUI

/// The first-launch splash: an open book leafing through its pages with letters flying out, the title with a
/// passing gleam, a filling bar and changing phrases. Then it closes into a circle (or fades with Reduce Motion).
struct SplashView: View {
    var onFinish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()
    @State private var closed = false
    @State private var filled = false

    var body: some View {
        ZStack {
            Color.white
            VStack(spacing: 22) {
                OpenBook(animating: !reduceMotion)
                    .frame(width: 130, height: 92)
                    .padding(.bottom, 18)
                GleamingTitle(text: SplashContent.title, animating: !reduceMotion)
                Capsule()
                    .fill(Color.ink.opacity(0.08))
                    .frame(width: 180, height: 6)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(LinearGradient(
                                colors: [Color(hex: 0xFFC861), .pink, Color(hex: 0xB9A6FF)],
                                startPoint: .leading, endPoint: .trailing
                            ))
                            .frame(width: filled ? 180 : 0)
                    }
                TimelineView(.periodic(from: start, by: 0.1)) { context in
                    Text(SplashContent.phrase(
                        at: context.date.timeIntervalSince(start),
                        reduceMotion: reduceMotion
                    ))
                    .font(.text(14, relativeTo: .subheadline))
                    .foregroundStyle(Color.muted)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.25), value: context.date.timeIntervalSince(start) > 0.9)
                }
                .frame(height: 20)
            }
        }
        .mask {
            GeometryReader { proxy in
                let diameter = hypot(proxy.size.width, proxy.size.height) * 1.1
                Circle()
                    .frame(width: diameter, height: diameter)
                    .scaleEffect(closed && !reduceMotion ? 0.001 : 1)
                    .position(x: proxy.size.width / 2, y: proxy.size.height * 0.46)
            }
        }
        .opacity(closed && reduceMotion ? 0 : 1)
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SplashContent.accessibilityLabel)
        .accessibilityAddTraits(.updatesFrequently)
        .task {
            start = Date()
            withAnimation(.timingCurve(0.3, 0.8, 0.3, 1, duration: SplashContent.duration)) { filled = true }
            try? await Task.sleep(for: .seconds(SplashContent.duration))
            withAnimation(.timingCurve(0.7, 0, 0.3, 1, duration: SplashContent.closing)) { closed = true }
            try? await Task.sleep(for: .seconds(SplashContent.closing))
            onFinish()
        }
    }
}

/// An open book: gradient cover, two pages, leaves turning one after another, letters and stars flying out.
private struct OpenBook: View {
    let animating: Bool

    var body: some View {
        TimelineView(.animation(paused: !animating)) { context in
            let time = animating ? context.date.timeIntervalSinceReferenceDate : 0
            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height
                ZStack {
                    Ellipse()
                        .fill(RadialGradient(
                            colors: [Color.violet.opacity(0.35), .clear],
                            center: .center, startRadius: 0, endRadius: width * 0.6
                        ))
                        .frame(width: width * 1.2, height: height * 0.3)
                        .offset(y: height * 0.62)
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(LinearGradient(
                            colors: [.violet, Color(hex: 0xF2577F)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: width * 1.08, height: height * 1.02)
                        .offset(y: height * 0.05)
                        .shadow(color: Color.violet.opacity(0.35), radius: 13, y: 10)
                    HStack(spacing: 0) {
                        Page().scaleEffect(x: -1)
                        Page()
                    }
                    ForEach(0 ..< 4, id: \.self) { index in
                        let phase = Self.phase(time, delay: Double(index) * 0.28, period: 2.2)
                        Page()
                            .frame(width: width / 2)
                            .rotation3DEffect(
                                .degrees(-180 * Self.ease(phase)),
                                axis: (x: 0, y: 1, z: 0),
                                anchor: .leading,
                                perspective: 0.5
                            )
                            .offset(x: width / 4)
                            .opacity(phase > 0.98 ? 0 : 1)
                    }
                    ForEach(0 ..< Self.glyphs.count, id: \.self) { index in
                        FlyingGlyph(
                            glyph: Self.glyphs[index],
                            index: index,
                            phase: Self.phase(time, delay: Double(index) * 0.43, period: 2.6),
                            height: height,
                            visible: animating
                        )
                    }
                }
                .frame(width: width, height: height)
                .offset(y: animating ? sin(time * 2 * .pi / 2.4) * 4 : 0)
            }
        }
        .accessibilityHidden(true)
    }

    private static let glyphs = ["А", "Я", "★", "Ж", "✦", "Ё"]

    private static func phase(_ time: TimeInterval, delay: Double, period: Double) -> Double {
        let value = (time - delay).truncatingRemainder(dividingBy: period) / period
        return value < 0 ? value + 1 : value
    }

    private static func ease(_ value: Double) -> Double {
        value < 0.5 ? 2 * value * value : 1 - pow(-2 * value + 2, 2) / 2
    }
}

/// A letter or star rising out of the book and fading.
private struct FlyingGlyph: View {
    let glyph: String
    let index: Int
    let phase: Double
    let height: CGFloat
    let visible: Bool

    var body: some View {
        let spread = CGFloat(index - 3)
        let color: Color = index.isMultiple(of: 2) ? .violet : Color(hex: 0xF2577F)
        let fade: Double = phase < 0.15 ? phase / 0.15 : 1 - phase
        Text(glyph)
            .font(Font.display(16, relativeTo: .caption))
            .foregroundStyle(color)
            .rotationEffect(.degrees(Double(spread) * 20 * phase))
            .offset(x: spread * 14 * phase, y: -height * 0.2 - height * 0.7 * phase)
            .opacity(visible ? fade : 0)
    }
}

/// A page with faint ruled lines.
private struct Page: View {
    var body: some View {
        UnevenRoundedRectangle(bottomTrailingRadius: 6, topTrailingRadius: 6, style: .continuous)
            .fill(LinearGradient(
                colors: [Color(hex: 0xF1EDFF), .white],
                startPoint: .leading,
                endPoint: .init(x: 0.3, y: 0.5)
            ))
            .overlay(alignment: .center) {
                VStack(spacing: 7) {
                    ForEach(0 ..< 4, id: \.self) { _ in
                        Capsule().fill(Color.violet.opacity(0.13)).frame(height: 1.5)
                    }
                }
                .padding(.horizontal, 12)
            }
            .shadow(color: Color.ink.opacity(0.08), radius: 3, x: -2)
    }
}

/// The title with a violet gleam passing over it.
private struct GleamingTitle: View {
    let text: String
    let animating: Bool
    @State private var phase: CGFloat = -1

    var body: some View {
        Text(text)
            .font(.display(26, relativeTo: .title))
            .tracking(-0.5)
            .foregroundStyle(Color.ink)
            .overlay {
                if animating {
                    GeometryReader { proxy in
                        LinearGradient(colors: [.clear, .violet, .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: proxy.size.width * 0.3)
                            .offset(x: phase * proxy.size.width)
                    }
                    .mask(Text(text).font(.display(26, relativeTo: .title)).tracking(-0.5))
                }
            }
            .onAppear {
                guard animating else { return }
                withAnimation(.linear(duration: 2.2).repeatForever(autoreverses: false)) { phase = 1.2 }
            }
    }
}
