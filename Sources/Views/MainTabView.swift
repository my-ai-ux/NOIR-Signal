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
            
            // القائمة السفلية العائمة مطابقة للصورة المرفقة تماماً
            LiquidGlassTabBar(selectedTab: $appState.selectedTab, accent: appState.selectedTheme.color)
                .padding(.horizontal, 20)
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
    }
}

struct LiquidGlassTabBar: View {
    @Binding var selectedTab: Int
    let accent: Color
    
    let items: [(icon: String, title: String)] = [
        ("house.fill", "الرئيسية"),
        ("square.grid.2x2.fill", "الخدمات"),
        ("bubble.left.and.bubble.right.fill", "المنتدى")
    ]
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<items.count, id: \.self) { index in
                let isSelected = selectedTab == index
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                        selectedTab = index
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: items[index].icon)
                            .font(.system(size: 20, weight: .semibold))
                        Text(items[index].title)
                            .font(.caption.bold())
                    }
                    .foregroundStyle(isSelected ? accent : .primary.opacity(0.75))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        Group {
                            if isSelected {
                                Capsule()
                                    .fill(accent.opacity(0.14))
                            } else {
                                Color.clear
                            }
                        }
                    )
                }
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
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
