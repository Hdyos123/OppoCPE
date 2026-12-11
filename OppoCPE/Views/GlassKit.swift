import SwiftUI

// MARK: - 液态玻璃卡片

/// 液态玻璃容器
/// - 多层叠加：材质 + 高光 + 边缘反光 + 内阴影
/// - 不使用 Metal shader（之前实测在 iOS 26 有白块问题）
struct LiquidGlass<Content: View>: View {
    var radius: CGFloat = 22
    var strong: Bool = false
    var tint: Color? = nil
    @ViewBuilder var content: () -> Content

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        content()
            .padding(4)
            .background {
                ZStack {
                    // 底层毛玻璃
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(.ultraThinMaterial)

                    // 色调层
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(
                            (tint ?? Color.white)
                                .opacity(scheme == .dark
                                         ? (strong ? 0.07 : 0.04)
                                         : (strong ? 0.45 : 0.30))
                        )

                    // 对角高光（从左上的柔光）
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(scheme == .dark ? 0.10 : 0.55),
                                    Color.white.opacity(scheme == .dark ? 0.02 : 0.10),
                                    .clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .center
                            )
                        )

                    // 底部内阴影（模拟厚度）
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.clear, Color.black.opacity(scheme == .dark ? 0.16 : 0.05)],
                                startPoint: .center,
                                endPoint: .bottom
                            )
                        )
                }
            }
            .overlay {
                // 边缘反光描边
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(scheme == .dark ? 0.22 : 0.90),
                                Color.white.opacity(scheme == .dark ? 0.06 : 0.30),
                                Color.white.opacity(scheme == .dark ? 0.14 : 0.55)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .compositingGroup()
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.35 : 0.10),
                    radius: 16, x: 0, y: 8)
    }
}

// MARK: - 液态玻璃按钮

struct GlassButton: View {
    let title: String
    var icon: String? = nil
    var tint: Color = .blue
    var filled: Bool = false
    var height: CGFloat = 48
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button {
            Haptic.light()
            action()
        } label: {
            HStack(spacing: 6) {
                if let i = icon {
                    Image(systemName: i).font(.system(size: 13, weight: .semibold))
                }
                Text(title).font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(filled ? .white : tint)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                        .fill(filled
                              ? AnyShapeStyle(tint.gradient)
                              : AnyShapeStyle(.ultraThinMaterial))
                    if !filled {
                        RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                            .fill(tint.opacity(0.10))
                        RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(scheme == .dark ? 0.10 : 0.55), .clear],
                                    startPoint: .top, endPoint: .center
                                )
                            )
                    } else {
                        RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.28), .clear],
                                    startPoint: .topLeading, endPoint: .bottomTrailing
                                )
                            )
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                    .strokeBorder(
                        Color.white.opacity(scheme == .dark ? 0.16 : (filled ? 0.35 : 0.70)),
                        lineWidth: 1
                    )
            }
            .shadow(color: (filled ? tint : .black).opacity(filled ? 0.35 : 0.08),
                    radius: 10, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 全局背景

struct CpeBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            if scheme == .dark {
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.07, blue: 0.11),
                        Color(red: 0.08, green: 0.10, blue: 0.16),
                        Color(red: 0.06, green: 0.08, blue: 0.12)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                // 顶部光晕
                RadialGradient(
                    colors: [Color.blue.opacity(0.10), .clear],
                    center: .init(x: 0.5, y: 0.05),
                    startRadius: 10, endRadius: 380
                )
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.94, green: 0.95, blue: 0.99),
                        Color(red: 0.90, green: 0.93, blue: 0.98)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - 数值 + 单位

struct ValueUnit: View {
    let value: String
    let unit: String
    var color: Color = .primary
    var size: CGFloat = 22

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(value)
                .font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if !unit.isEmpty {
                Text(unit)
                    .font(.system(size: size * 0.42, weight: .medium))
                    .foregroundStyle(color.opacity(0.6))
            }
        }
    }
}

// MARK: - 玻璃 Tab Bar

struct GlassTabBar: View {
    struct Item: Identifiable {
        let id: Int
        let title: String
        let icon: String
    }

    let items: [Item]
    @Binding var selection: Int
    @Namespace private var ns
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                Button {
                    Haptic.selection()
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.75)) {
                        selection = item.id
                    }
                } label: {
                    VStack(spacing: 3) {
                        ZStack {
                            if selection == item.id {
                                Circle()
                                    .fill(.ultraThinMaterial)
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Circle()
                                            .fill(Color.blue.opacity(scheme == .dark ? 0.22 : 0.16))
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white.opacity(scheme == .dark ? 0.20 : 0.7),
                                                          lineWidth: 1)
                                    )
                                    .matchedGeometryEffect(id: "tab", in: ns)
                            }
                            Image(systemName: item.icon)
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(selection == item.id ? Color.blue : Color.secondary)
                        }
                        .frame(height: 40)

                        Text(item.title)
                            .font(.system(size: 9.5, weight: selection == item.id ? .semibold : .regular))
                            .foregroundStyle(selection == item.id ? Color.blue : Color.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 20)
        .background {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                Rectangle().fill(Color.white.opacity(scheme == .dark ? 0.04 : 0.35))
            }
            .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(scheme == .dark ? 0.20 : 0.85), .clear],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .frame(height: 1)
        }
    }
}

// MARK: - Toast

struct GlassToast: View {
    let text: String
    let kind: ToastKind

    private var icon: String {
        switch kind {
        case .success: return "checkmark.circle.fill"
        case .error:   return "exclamationmark.circle.fill"
        case .info:    return "info.circle.fill"
        }
    }
    private var color: Color {
        switch kind {
        case .success: return .green
        case .error:   return .red
        case .info:    return .blue
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
            Text(text)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .liquidGlass(radius: 20)
        .padding(.horizontal, 40)
    }
}

extension View {
    /// 液态玻璃
    func liquidGlass(radius: CGFloat = 22, strong: Bool = false, tint: Color? = nil) -> some View {
        LiquidGlass(radius: radius, strong: strong, tint: tint) { self }
    }
}
