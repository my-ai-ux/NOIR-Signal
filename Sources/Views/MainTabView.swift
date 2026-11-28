import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // خلفية زجاجية خفيفة تعطي عمق للبطاقات الزجاجية في كامل التطبيق
            LinearGradient(
                colors: [
                    appState.selectedTheme.color.opacity(0.08),
                    Color(.systemBackground),
                    appState.selectedTheme.color.opacity(0.05)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            Group {
                switch appState.selectedTab {
                case 0:
                    HomeView()
                case 1:
                    ServicesView()
                case 2:
                    ForumPlaceholderView()
                default:
                    SettingsPlaceholderView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // القائمة السفلية بالنظام الزجاجي (Liquid Glass Floating Dock)
            LiquidGlassBottomDock(selectedTab: $appState.selectedTab, accent: appState.selectedTheme.color)
                .padding(.horizontal, 18)
                .padding(.bottom, 8)
            
            if appState.showBandChangedGlow {
                BandChangedEdgeOverlay(
                    previousBands: appState.previousBands,
                    currentBands: appState.signal.activeBands,
                    onRevert: {
                        appState.revertToPreviousBands()
                    },
                    onDismiss: {
                        withAnimation(.easeOut) {
                            appState.showBandChangedGlow = false
                        }
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
                .zIndex(99)
            }
        }
        .ignoresSafeArea(.keyboard)
    }
}

struct LiquidGlassBottomDock: View {
    @Binding var selectedTab: Int
    let accent: Color
    @Namespace private var glassSelection
    
    let tabs: [(icon: String, title: String)] = [
        ("house.fill", "الرئيسية"),
        ("square.grid.2x2.fill", "الخدمات"),
        ("bubble.left.and.bubble.right.fill", "المنتدى"),
        ("gearshape.fill", "الإعدادات")
    ]
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<tabs.count, id: \.self) { index in
                let isSelected = selectedTab == index
                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.74)) {
                        selectedTab = index
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tabs[index].icon)
                            .font(.system(size: 18, weight: .semibold))
                            .scaleEffect(isSelected ? 1.08 : 1.0)
                        Text(tabs[index].title)
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(isSelected ? accent : .primary.opacity(0.65))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        if isSelected {
                            Capsule()
                                .fill(.thinMaterial)
                                .overlay(
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [.white.opacity(0.8), accent.opacity(0.16), .white.opacity(0.25)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(
                                            LinearGradient(
                                                colors: [.white, .white.opacity(0.25), accent.opacity(0.5)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            ),
                                            lineWidth: 1.2
                                        )
                                )
                                .shadow(color: accent.opacity(0.22), radius: 8, y: 3)
                                .matchedGeometryEffect(id: "glassPill", in: glassSelection)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.white.opacity(0.5), .white.opacity(0.08), .white.opacity(0.25)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
        }
        .overlay(
            Capsule()
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.95), .black.opacity(0.08), .white.opacity(0.65)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.4
                )
        )
        .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
    }
}

struct SettingsPlaceholderView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "gearshape.2.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(appState.selectedTheme.color)
                Text("الإعدادات")
                    .font(.title2.bold())
                Text("قريباً — ستتوفر هنا إعدادات الحساب والتنبيهات المتقدمة.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("الإعدادات")
        }
    }
}

struct BandChangedEdgeOverlay: View {
    let previousBands: [String]
    let currentBands: [String]
    let onRevert: () -> Void
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 44, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color(hex: "#00A8FF"),
                            Color(hex: "#00E1FF"),
                            Color(hex: "#0077FF"),
                            Color(hex: "#00A8FF")
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 6
                )
                .shadow(color: Color(hex: "#00A8FF").opacity(0.85), radius: 14)
                .ignoresSafeArea()
                .allowsHitTesting(false)
            
            HStack(spacing: 10) {
                Circle()
                    .fill(Color(hex: "#00A8FF"))
                    .frame(width: 9, height: 9)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("التردد السابق: \(previousBands.joined(separator: " + "))")
                        .font(.caption.bold())
                        .foregroundStyle(.primary)
                    Text("التردد الحالي: \(currentBands.joined(separator: " + "))")
                        .font(.caption2)
                        .foregroundStyle(Color(hex: "#00A8FF"))
                }
                
                Spacer(minLength: 6)
                
                Button("تراجع", action: onRevert)
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color(hex: "#00A8FF").opacity(0.2))
                    .foregroundStyle(Color(hex: "#00A8FF"))
                    .clipShape(Capsule())
                
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(
                Capsule()
                    .stroke(Color(hex: "#00A8FF").opacity(0.75), lineWidth: 1.5)
            )
            .shadow(color: Color(hex: "#00A8FF").opacity(0.35), radius: 12, y: 4)
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
    }
}
