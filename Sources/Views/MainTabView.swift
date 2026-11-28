import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $appState.selectedTab) {
                HomeView()
                    .tabItem {
                        Label("الرئيسية", systemImage: "house.fill")
                    }
                    .tag(0)
                
                ServicesView()
                    .tabItem {
                        Label("الخدمات", systemImage: "square.grid.2x2.fill")
                    }
                    .tag(1)
                
                ForumPlaceholderView()
                    .tabItem {
                        Label("المنتدى", systemImage: "bubble.left.and.bubble.right.fill")
                    }
                    .tag(2)
                
                SettingsPlaceholderView()
                    .tabItem {
                        Label("الإعدادات", systemImage: "gearshape.fill")
                    }
                    .tag(3)
            }
            .accentColor(appState.selectedTheme.color)
            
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

struct SettingsPlaceholderView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "gearshape.2.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(appState.selectedTheme.color)
                Text("الإعدادات العامة")
                    .font(.title2.bold())
                Text("قريباً — سيتم إضافة إعدادات الحساب، النسخ الاحتياطي، والتنبيهات المتقدمة هنا.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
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
