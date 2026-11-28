import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $appState.selectedTab) {
                HomeView()
                    .tag(0)
                ServicesView()
                    .tag(1)
                ForumPlaceholderView()
                    .tag(2)
            }
            .toolbar(.hidden, for: .tabBar)
            .ignoresSafeArea(edges: .bottom)
            
            // شريط التنقل السفلي بنظام Liquid Glass iOS 27
            IOS27LiquidGlassTabBar(selectedTab: $appState.selectedTab, accent: appState.selectedTheme.color)
                .padding(.horizontal, 28)
                .padding(.bottom, 10)
            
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

struct IOS27LiquidGlassTabBar: View {
    @Binding var selectedTab: Int
    let accent: Color
    @Namespace private var glassNamespace
    
    let items: [(icon: String, title: String)] = [
        ("house.fill", "الرئيسية"),
        ("square.grid.2x2.fill", "الخدمات"),
        ("bubble.left.and.bubble.right.fill", "المنتدى")
    ]
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<items.count, id: \.self) { index in
                let isSelected = selectedTab == index
                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                        selectedTab = index
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: items[index].icon)
                            .font(.system(size: 19, weight: .semibold))
                            .symbolEffect(.bounce, value: isSelected)
                        Text(items[index].title)
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(isSelected ? accent : .primary.opacity(0.7))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if isSelected {
                            // قطرة الزجاج السائل المتحركة تحت التبويب المختار
                            Capsule()
                                .fill(.ultraThinMaterial)
                                .overlay(
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [.white.opacity(0.75), accent.opacity(0.14), .white.opacity(0.25)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(
                                            LinearGradient(
                                                colors: [.white.opacity(0.95), .white.opacity(0.2), accent.opacity(0.45)],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            ),
                                            lineWidth: 1.2
                                        )
                                )
                                .shadow(color: accent.opacity(0.22), radius: 8, y: 3)
                                .matchedGeometryEffect(id: "liquidDrop", in: glassNamespace)
                        }
                    }
                }
            }
        }
        .padding(5)
        // جسم الكبسولة الزجاجية السائلة الشفافة (Liquid Glass Shell)
        .background {
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.white.opacity(0.45), .white.opacity(0.08), .white.opacity(0.22)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
        }
        .overlay(
            // لمعة الحافة الزجاجية المحيطة بالكبسولة
            Capsule()
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.9), .black.opacity(0.08), .white.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.3
                )
        )
        .shadow(color: .black.opacity(0.14), radius: 18, x: 0, y: 8)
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
            .padding(.top, 54)
        }
    }
}
