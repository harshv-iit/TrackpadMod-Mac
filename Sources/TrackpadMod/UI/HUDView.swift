import SwiftUI

struct HUDView: View {
    @ObservedObject var engine = ZoneEngine.shared
    @ObservedObject var config = AppConfig.shared

    var body: some View {
        ZStack {
            // Outer glassmorphic trackpad surface
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.black.opacity(0.45))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.28), Color.white.opacity(0.08)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.2
                        )
                )

            // Edge glow zones
            if config.enableEdgeZones {
                HStack(spacing: 0) {
                    leftBrightnessEdge
                    Spacer()
                    rightVolumeEdge
                }
                .padding(.vertical, 48)
                .padding(.horizontal, 6)

                VStack {
                    Spacer()
                    bottomScrubEdge
                }
                .padding(.horizontal, 52)
                .padding(.bottom, 6)
            }

            // Top bar buttons & corner badges
            VStack {
                topBarRow
                    .padding(.horizontal, 10)
                    .padding(.top, 8)
                Spacer()
            }

            // Center drawing canvas, prompt & subtle glyph legend
            centerZoneOverlay

            // Finger trail when drawing
            if engine.strokePoints.count > 1 {
                GeometryReader { geo in
                    Path { path in
                        for (index, pt) in engine.strokePoints.enumerated() {
                            let viewPt = CGPoint(
                                x: pt.x * geo.size.width,
                                y: (1.0 - pt.y) * geo.size.height
                            )
                            if index == 0 {
                                path.move(to: viewPt)
                            } else {
                                path.addLine(to: viewPt)
                            }
                        }
                    }
                    .stroke(
                        LinearGradient(
                            colors: [Color.cyan, Color.purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                    )
                    .shadow(color: .cyan.opacity(0.7), radius: 6)
                }
            }

            // Active finger dot
            if let pt = engine.touchPoint {
                GeometryReader { geo in
                    Circle()
                        .fill(Color.white)
                        .frame(width: 14, height: 14)
                        .shadow(color: activeZoneColor.opacity(0.95), radius: 10)
                        .position(
                            x: pt.x * geo.size.width,
                            y: (1.0 - pt.y) * geo.size.height
                        )
                }
            }

            // Center feedback pill
            if let title = engine.feedbackTitle {
                VStack {
                    Spacer()
                    HStack(spacing: 6) {
                        if let symbol = engine.feedbackSymbol {
                            Image(systemName: symbol)
                                .font(.system(size: 13, weight: .semibold))
                        }
                        Text(title)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.72))
                            .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.8))
                    )
                    Spacer()
                }
                .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }
        }
        .frame(width: 390, height: 245)
        .padding(18) // room for outer glow shadows
        .animation(.easeOut(duration: 0.14), value: engine.activeZone)
        .animation(.easeOut(duration: 0.12), value: engine.hoveredTopSlot)
        .animation(.easeOut(duration: 0.16), value: engine.feedbackTitle)
    }

    private var leftBrightnessEdge: some View {
        let active = engine.activeZone == .leftEdge
        return ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.orange.opacity(active ? 0.25 : 0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.orange.opacity(active ? 0.95 : 0.35), lineWidth: active ? 2 : 1)
                )
            GeometryReader { geo in
                VStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.orange.opacity(active ? 0.78 : 0.38))
                        .frame(height: max(10, geo.size.height * CGFloat(engine.brightnessLevel)))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(spacing: 4) {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 11, weight: .bold))
                Text("\(Int(round(engine.brightnessLevel * 100)))")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
            }
            .foregroundColor(.white.opacity(active ? 1.0 : 0.8))
            .padding(.bottom, 8)
        }
        .frame(width: 36)
        .shadow(color: active ? Color.orange.opacity(0.65) : .clear, radius: 10)
    }

    private var rightVolumeEdge: some View {
        let active = engine.activeZone == .rightEdge
        return ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.cyan.opacity(active ? 0.25 : 0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.cyan.opacity(active ? 0.95 : 0.35), lineWidth: active ? 2 : 1)
                )
            GeometryReader { geo in
                VStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.cyan.opacity(active ? 0.78 : 0.38))
                        .frame(height: max(10, geo.size.height * CGFloat(engine.volumeLevel)))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(spacing: 4) {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 11, weight: .bold))
                Text("\(Int(round(engine.volumeLevel * 100)))")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
            }
            .foregroundColor(.white.opacity(active ? 1.0 : 0.8))
            .padding(.bottom, 8)
        }
        .frame(width: 36)
        .shadow(color: active ? Color.cyan.opacity(0.65) : .clear, radius: 10)
    }

    private var bottomScrubEdge: some View {
        let active = engine.activeZone == .bottomEdge
        return HStack(spacing: 8) {
            Image(systemName: "backward.fill")
                .font(.system(size: 10))
                .opacity(engine.scrubDirection < 0 ? 1.0 : 0.55)
            Text("SLIDE TO SEEK")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(1.1)
            Image(systemName: "forward.fill")
                .font(.system(size: 10))
                .opacity(engine.scrubDirection > 0 ? 1.0 : 0.55)
        }
        .foregroundColor(.white.opacity(active ? 1.0 : 0.78))
        .frame(maxWidth: .infinity)
        .frame(height: 28)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.purple.opacity(active ? 0.42 : 0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.purple.opacity(active ? 0.95 : 0.35), lineWidth: active ? 2 : 1)
                )
        )
        .shadow(color: active ? Color.purple.opacity(0.65) : .clear, radius: 10)
    }

    private var topBarRow: some View {
        HStack(spacing: 6) {
            if config.enableCornerTaps {
                cornerBadge(
                    action: config.topLeftTapAction,
                    isActive: engine.activeZone == .topLeftCorner,
                    tint: .green
                )
            }

            if config.enableTopBar {
                ForEach(0..<min(config.topButtons.count, 4), id: \.self) { index in
                    let action = config.topButtons[index]
                    let isHovered = engine.hoveredTopSlot == index
                    VStack(spacing: 2) {
                        Image(systemName: action.symbolName)
                            .font(.system(size: 11, weight: .semibold))
                        Text(action.shortLabel)
                            .font(.system(size: 8, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(isHovered ? .black : .white.opacity(0.85))
                    .frame(maxWidth: .infinity)
                    .frame(height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(isHovered ? Color.white : Color.white.opacity(0.10))
                    )
                }
            } else {
                Spacer()
            }

            if config.enableCornerTaps {
                cornerBadge(
                    action: config.topRightTapAction,
                    isActive: engine.activeZone == .topRightCorner,
                    tint: .pink
                )
            }
        }
    }

    private func cornerBadge(action: TrackpadAction, isActive: Bool, tint: Color) -> some View {
        VStack(spacing: 2) {
            Image(systemName: action.symbolName)
                .font(.system(size: 10, weight: .bold))
            Text("TAP")
                .font(.system(size: 7, weight: .bold, design: .rounded))
        }
        .foregroundColor(.white)
        .frame(width: 44, height: 32)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(tint.opacity(isActive ? 0.65 : 0.22))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(tint.opacity(isActive ? 1.0 : 0.45), lineWidth: 1)
                )
        )
        .shadow(color: isActive ? tint.opacity(0.7) : .clear, radius: 8)
    }

    private var centerZoneOverlay: some View {
        VStack(spacing: 10) {
            if config.enableShapeGestures && engine.strokePoints.isEmpty && engine.feedbackTitle == nil {
                Text(engine.isPreviewMode ? "HUD PREVIEW" : "HOLD \(config.triggerKey.shortSymbol.uppercased()) • DRAW SHAPE")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .tracking(1.1)
                    .foregroundColor(.white.opacity(0.32))

                // Subtle faint glyph legend showing active shape bindings
                let assignedShapes = GestureShape.allCases.filter { config.action(for: $0) != .none }
                if !assignedShapes.isEmpty {
                    LazyVGrid(
                        columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                        spacing: 6
                    ) {
                        ForEach(assignedShapes) { shape in
                            HStack(spacing: 4) {
                                Text(shape.glyphText)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.white.opacity(0.50))
                                Text(config.action(for: shape).shortLabel)
                                    .font(.system(size: 9, weight: .medium, design: .rounded))
                                    .foregroundColor(.white.opacity(0.35))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.05))
                            )
                        }
                    }
                    .frame(width: 245)
                }
            }
        }
    }

    private var activeZoneColor: Color {
        switch engine.activeZone {
        case .leftEdge: return .orange
        case .rightEdge: return .cyan
        case .bottomEdge: return .purple
        case .topLeftCorner: return .green
        case .topRightCorner: return .pink
        case .topSlot: return .white
        case .center: return .cyan
        case .none: return .white
        }
    }
}
