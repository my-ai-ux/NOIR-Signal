import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.white.ignoresSafeArea()
            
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
            
            // القائمة السفلية الزجاجية مع دعم السحب المستمر يمين ويسار
            AppleLiquidGlassTabBar(selectedTab: $appState.selectedTab)
                .padding(.horizontal, 18)
                .padding(.bottom, 8)
        }
        .ignoresSafeArea(.keyboard)
    }
}

struct AppleLiquidGlassTabBar: View {
    @Binding var selectedTab: Int
    @Namespace private var glassNamespace
    @State private var lastHapticTab: Int = -1
    
    let tabs: [(icon: String, title: String)] = [
        ("house.fill", "الرئيسية"),
        ("square.grid.2x2.fill", "الخدمات"),
        ("bubble.left.and.bubble.right.fill", "المنتدى"),
        ("gearshape.fill", "الإعدادات")
    ]
    
    var body: some View {
        GeometryReader { geo in
            let tabWidth = (geo.size.width - 12) / CGFloat(tabs.count)
            
            barContent
                .contentShape(Capsule())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            // حساب التبويب تحت الإصبع مع مراعاة اتجاه اللغة العربية (RTL)
                            let xPos = value.location.x - 6
                            let rawIndex = Int(floor(xPos / tabWidth))
                            let clamped = max(0, min(tabs.count - 1, rawIndex))
                            let isRTL = UIApplication.shared.userInterfaceLayoutDirection == .rightToLeft
                            let resolvedIndex = isRTL ? (tabs.count - 1 - clamped) : clamped
                            
                            if resolvedIndex != selectedTab {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                    selectedTab = resolvedIndex
                                }
                                if lastHapticTab != resolvedIndex {
                                    lastHapticTab = resolvedIndex
                                    let generator = UISelectionFeedbackGenerator()
                                    generator.selectionChanged()
                                }
                            }
                        }
                        .onEnded { _ in
                            lastHapticTab = -1
                        }
                )
        }
        .frame(height: 66)
    }
    
    @ViewBuilder
    private var barContent: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 6) {
                HStack(spacing: 4) {
                    ForEach(0..<tabs.count, id: \.self) { index in
                        tabLabel(index: index)
                            .background {
                                if selectedTab == index {
                                    Capsule()
                                        .fill(Color.black.opacity(0.06))
                                        .glassEffect(.regular.interactive(), in: Capsule())
                                        .glassEffectID("activeTab", in: glassNamespace)
                                }
                            }
                    }
                }
                .padding(6)
                .glassEffect(.regular.interactive(), in: Capsule())
            }
        } else {
            fallbackGlassBar
        }
        #else
        fallbackGlassBar
        #endif
    }
    
    private var fallbackGlassBar: some View {
        HStack(spacing: 4) {
            ForEach(0..<tabs.count, id: \.self) { index in
                tabLabel(index: index)
                    .background {
                        if selectedTab == index {
                            Capsule()
                                .fill(.thinMaterial)
                                .overlay(
                                    Capsule()
                                        .stroke(
                                            LinearGradient(
                                                colors: [.white, .black.opacity(0.1), .white.opacity(0.6)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1.2
                                        )
                                )
                                .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
                                .matchedGeometryEffect(id: "fallbackPill", in: glassNamespace)
                        }
                    }
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .stroke(
                    LinearGradient(
                        colors: [.white, .black.opacity(0.12), .white.opacity(0.8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.3
                )
        )
        .shadow(color: .black.opacity(0.12), radius: 18, x: 0, y: 8)
    }
    
    private func tabLabel(index: Int) -> some View {
        let isSelected = selectedTab == index
        return VStack(spacing: 4) {
            Image(systemName: tabs[index].icon)
                .font(.system(size: 18, weight: .semibold))
                .scaleEffect(isSelected ? 1.12 : 1.0)
            Text(tabs[index].title)
                .font(.system(size: 11, weight: .bold))
        }
        .foregroundStyle(isSelected ? Color.black : Color.black.opacity(0.5))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
    }
}

struct SettingsPlaceholderView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "gearshape.2.fill")
                .font(.system(size: 52))
                .foregroundStyle(.black)
            Text("الإعدادات")
                .font(.title2.bold())
                .foregroundStyle(.black)
            Text("سيتم إضافة إعدادات الحساب والتنبيهات المتقدمة هنا.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
    }
}
