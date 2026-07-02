import SwiftUI

/// Branded waiting screen shown before the first wine image streams back: an
/// indeterminate wineRed ring spinning around a static bottle silhouette on a
/// warm cream background. The real stage message is the primary line; a smaller
/// secondary line rotates through escalating reassurance copy so the long,
/// silent Ollama vision pass feels attended-to. Keeps Cancel.
struct ScanningView: View {
    let message: String
    let onCancel: () -> Void

    /// -1 keeps the reassurance line hidden until the initial quiet window
    /// elapses, so fast scans never show a nag.
    @State private var reassuranceIndex = -1

    private static let creamTop = Color(red: 0.99, green: 0.97, blue: 0.97)
    private static let creamBottom = Color(red: 0.96, green: 0.92, blue: 0.93)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Self.creamTop, Self.creamBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                BottleSpinner()
                    .frame(width: 170, height: 170)

                VStack(spacing: 6) {
                    // Both lines reserve two lines of height (`reservesSpace`) so
                    // the bottle/Cancel don't reflow when a stage message or a
                    // reassurance line wraps to a second line at large Dynamic
                    // Type, or when the secondary line fades in.
                    Text(message.isEmpty ? "Scanning wine list…" : message)
                        .font(.headline)
                        .foregroundStyle(.wineRed)
                        .multilineTextAlignment(.center)
                        .lineLimit(2, reservesSpace: true)
                        .animation(.default, value: message)

                    // Secondary reassurance line. Hidden from VoiceOver
                    // (reassurance, not information) to avoid announcement spam
                    // every 2–4s — the primary line is the a11y source of truth.
                    Text(reassuranceIndex >= 0 ? ScanReassurance.line(at: reassuranceIndex) : "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2, reservesSpace: true)
                        .opacity(reassuranceIndex >= 0 ? 1 : 0)
                        .animation(.default, value: reassuranceIndex)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 32)

                Button("Cancel", action: onCancel)
                    .buttonStyle(.bordered)
                    .tint(.wineRed)
                    .padding(.top, 4)
            }
        }
        // Drives the escalating reassurance copy. `.task` auto-cancels when the
        // view disappears (scan completes, cancels, or errors), so there's no
        // timer leak and no coupling to the view-model lifecycle.
        .task {
            // Initial quiet window: only the real stage line for the first few
            // seconds, so a quick scan resolves before any reassurance shows.
            try? await Task.sleep(for: .seconds(Double.random(in: 3...4)))
            while !Task.isCancelled,
                let next = ScanReassurance.nextIndex(after: reassuranceIndex)
            {
                reassuranceIndex = next
                try? await Task.sleep(for: .seconds(Double.random(in: 2...4)))
            }
        }
    }
}

/// A static wine-bottle silhouette with a wineRed indeterminate arc sweeping in
/// a ring around it. Under Reduce Motion the arc doesn't spin — a static faint
/// ring stands in.
///
/// The spin is driven off the wall clock via `TimelineView(.animation)`, not a
/// one-shot `.onAppear` `repeatForever`. That one-shot approach froze the ring
/// mid-wait if Reduce Motion was toggled off after the view appeared, and could
/// stall on app background→foreground (onAppear doesn't re-fire) — a stalled
/// spinner during the very wait this screen exists to reassure. The timeline
/// recomputes the angle from the current time each tick, so it stays live.
private struct BottleSpinner: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seconds per full revolution of the arc.
    private static let period: TimeInterval = 1.5

    var body: some View {
        ZStack {
            // Paused under Reduce Motion → renders once as a static ring.
            TimelineView(.animation(paused: reduceMotion)) { context in
                if reduceMotion {
                    // Static full ring — no continuous motion for vestibular safety.
                    Circle().stroke(Color.wineRed.opacity(0.25), lineWidth: 3)
                } else {
                    let phase =
                        context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: Self.period) / Self.period
                    Circle()
                        .trim(from: 0, to: 0.18)
                        .stroke(
                            Color.wineRed,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .rotationEffect(.degrees(phase * 360))
                }
            }

            // Compact bottle centered inside the ring.
            ZStack {
                BottleShape().fill(Color.wineRed.opacity(0.08))
                BottleShape().stroke(Color.wineRed, lineWidth: 3)
            }
            .frame(width: 66, height: 132)
        }
        .accessibilityElement()
        .accessibilityLabel("Scanning in progress")
        // Mark as an ongoing activity indicator so a Reduce-Motion + VoiceOver
        // user (static ring, reassurance copy a11y-hidden) doesn't read the
        // screen as hung during the long analyze pass.
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// A simple wine-bottle silhouette normalized to its frame.
struct BottleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let centerX = rect.midX
        // `frac` is a signed fraction of width from center / a fraction of height.
        func posX(_ frac: CGFloat) -> CGFloat { centerX + frac * width }
        func posY(_ frac: CGFloat) -> CGFloat { rect.minY + frac * rect.height }

        let lip: CGFloat = 0.065
        let neck: CGFloat = 0.05
        let body: CGFloat = 0.22

        var path = Path()
        path.move(to: CGPoint(x: posX(-lip), y: posY(0.0)))
        path.addLine(to: CGPoint(x: posX(lip), y: posY(0.0)))
        path.addLine(to: CGPoint(x: posX(lip), y: posY(0.045)))
        path.addLine(to: CGPoint(x: posX(neck), y: posY(0.075)))
        path.addLine(to: CGPoint(x: posX(neck), y: posY(0.24)))
        path.addQuadCurve(
            to: CGPoint(x: posX(body), y: posY(0.36)),
            control: CGPoint(x: posX(neck), y: posY(0.34)))
        path.addLine(to: CGPoint(x: posX(body), y: posY(0.92)))
        path.addQuadCurve(
            to: CGPoint(x: posX(body - 0.06), y: posY(0.985)),
            control: CGPoint(x: posX(body), y: posY(0.985)))
        path.addLine(to: CGPoint(x: posX(-(body - 0.06)), y: posY(0.985)))
        path.addQuadCurve(
            to: CGPoint(x: posX(-body), y: posY(0.92)),
            control: CGPoint(x: posX(-body), y: posY(0.985)))
        path.addLine(to: CGPoint(x: posX(-body), y: posY(0.36)))
        path.addQuadCurve(
            to: CGPoint(x: posX(-neck), y: posY(0.24)),
            control: CGPoint(x: posX(-neck), y: posY(0.34)))
        path.addLine(to: CGPoint(x: posX(-neck), y: posY(0.075)))
        path.addLine(to: CGPoint(x: posX(-lip), y: posY(0.045)))
        path.closeSubpath()
        return path
    }
}
