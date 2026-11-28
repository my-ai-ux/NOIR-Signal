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
            
            // القائمة السفلية العائمة بتصميم Liquid Glass iOS 27
            LiquidGlassTabBar(selectedTab: $appState.selectedTab, accent: appState.selectedTheme.color)
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            
            // إطار أزرق متوهج على حواف الشاشة + كبسولة "التردد السابق" عند تغيير التردد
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

struct BandChangedEdgeOverlay: View {
    let previousBands: [String]
    let currentBands: [String]
    let onRevert: () -> Void
    let onDismiss: () -> Void
    
    var body: some View {
        ZStack(alignment: .top) {
            // علامة زرقاء متوهجة على كامل حواف الشاشة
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
            
            // شارة علوية مكتوب فيها التردد السابق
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

struct LiquidGlassTabBar: View {
    @Binding var selectedTab: Int
    let accent: Color
    
    let items: [(icon: String, title: String)] = [
        ("house.fill", "الرئيسية"),
        ("slider.horizontal.3", "الخدمات"),
        ("bubble.left.and.bubble.right.fill", "المنتدى")
    ]
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<items.count, id: \.self) { index in
                let isSelected = selectedTab == index
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        selectedTab = index
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: items[index].icon)
                            .font(.system(size: 17, weight: .semibold))
                        if isSelected {
                            Text(items[index].title)
                                .font(.subheadline.bold())
                        }
                    }
                    .foregroundStyle(isSelected ? .white : .primary)
                    .padding(.vertical, 12)
                    .padding(.horizontal, isSelected ? 20 : 16)
                    .background(
                        Group {
                            if isSelected {
                                Capsule().fill(accent.gradient)
                            } else {
                                Capsule().fill(Color.clear)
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
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.45), .white.opacity(0.1), accent.opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.22), radius: 16, y: 8)
    }
}
