import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var inspectRouterIndex: Int?
    @State private var showThemeSheet = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // 1. بطاقة الاستهلاك العلوي أول شيء في الصفحة + خط طويل حسب الاستهلاك
                    ConsumptionHeaderCard(router: appState.activeRouter, accent: appState.selectedTheme.color)
                    
                    // 2. قسم الراوترات (صورة 3D + اسم الراوتر + حالة الميمو)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("الراوترات")
                                .font(.title3.bold())
                            Spacer()
                            Text("اضغط للفحص 3D")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(appState.routers.indices, id: \.self) { idx in
                                    Router3DCard(
                                        router: appState.routers[idx],
                                        isSelected: idx == appState.activeRouterIndex,
                                        accent: appState.selectedTheme.color,
                                        onSelect: { appState.activeRouterIndex = idx },
                                        onInspect3D: { inspectRouterIndex = idx }
                                    )
                                }
                            }
                        }
                    }
                    
                    // 3. الخدمات المفضلة
                    VStack(alignment: .leading, spacing: 12) {
                        Text("الخدمات المفضلة")
                            .font(.title3.bold())
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            QuickServiceTile(title: "تغيير الترددات", subtitle: appState.signal.activeBands.joined(separator: "+"), icon: "waveform.path.ecg", accent: appState.selectedTheme.color) {
                                appState.recordServiceUsage("bands")
                                appState.selectedTab = 1
                            }
                            QuickServiceTile(title: "بوصلة الانتينا", subtitle: "SINR \(appState.signal.sinr) dB", icon: "safari.fill", accent: appState.selectedTheme.color) {
                                appState.recordServiceUsage("compass")
                                appState.selectedTab = 1
                            }
                            QuickServiceTile(title: "الأبراج القريبة", subtitle: "5G / 4G Radar", icon: "dot.radiowaves.left.and.right", accent: appState.selectedTheme.color) {
                                appState.recordServiceUsage("towers")
                                appState.selectedTab = 1
                            }
                            QuickServiceTile(title: "فحص السرعة", subtitle: "FAST & Speedtest", icon: "speedometer", accent: appState.selectedTheme.color) {
                                appState.recordServiceUsage("speedtest")
                                appState.selectedTab = 1
                            }
                        }
                    }
                    
                    // 4. الأكثر استخداماً
                    VStack(alignment: .leading, spacing: 12) {
                        Text("الأكثر استخداماً")
                            .font(.title3.bold())
                        
                        VStack(spacing: 10) {
                            MostUsedRow(title: "فاحص أفضل تردد تلقائي", count: appState.serviceUsageCount["bands"] ?? 0, icon: "sparkles", accent: appState.selectedTheme.color) {
                                appState.selectedTab = 1
                            }
                            MostUsedRow(title: "الأجهزة المتصلة (\(appState.activeRouter.connectedDevicesCount))", count: appState.serviceUsageCount["devices"] ?? 0, icon: "laptopcomputer.and.iphone", accent: appState.selectedTheme.color) {
                                appState.selectedTab = 1
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 85)
            }
            .navigationTitle("NOIR Signal")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showThemeSheet = true
                    } label: {
                        Image(systemName: "paintpalette.fill")
                            .foregroundStyle(appState.selectedTheme.color)
                    }
                }
            }
            .sheet(item: Binding(
                get: { inspectRouterIndex.map { IndexedRouter(id: $0) } },
                set: { inspectRouterIndex = $0?.id }
            )) { item in
                Router3DInspectorView(router: $appState.routers[item.id])
            }
            .sheet(isPresented: $showThemeSheet) {
                ThemePickerSheet()
            }
        }
    }
}

struct IndexedRouter: Identifiable { let id: Int }

struct ConsumptionHeaderCard: View {
    let router: RouterProfile
    let accent: Color
    
    var progress: Double {
        min(max(router.consumedGB / max(router.quotaGB, 1), 0), 1.0)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(format: "%.1f", router.consumedGB))
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                Text("GB مستهلكة")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(progress * 100))%")
                    .font(.subheadline.bold())
                    .foregroundStyle(accent)
            }
            
            // اسم الراوتر المستهلك منه بخط صغير تحت الاستهلاك مباشرة
            HStack(spacing: 6) {
                Circle()
                    .fill(router.isConnected ? .green : .orange)
                    .frame(width: 7, height: 7)
                Text("المصدر: \(router.name) (\(router.model)) • المتبقي \(String(format: "%.1f", max(router.quotaGB - router.consumedGB, 0))) GB")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            // خط طويل يمتد حسب الاستهلاك
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.2))
                        .frame(height: 12)
                    
                    Capsule()
                        .fill(accent.gradient)
                        .frame(width: geo.size.width * progress, height: 12)
                        .animation(.spring(response: 0.5), value: progress)
                }
            }
            .frame(height: 12)
            .padding(.top, 4)
        }
        .padding(18)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(accent.opacity(0.35), lineWidth: 1)
        )
    }
}

struct Router3DCard: View {
    let router: RouterProfile
    let isSelected: Bool
    let accent: Color
    let onSelect: () -> Void
    let onInspect3D: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                RouterSceneKitContainer(router: router, accentHex: isSelected ? "#00D2FF" : "#94A3B8")
                    .frame(width: 170, height: 130)
                    .allowsHitTesting(false)
                
                Button(action: onInspect3D) {
                    Image(systemName: "cube.transparent.fill")
                        .font(.caption.bold())
                        .padding(8)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                }
                .padding(6)
            }
            
            Text(router.name)
                .font(.subheadline.bold())
                .lineLimit(1)
            
            Text(router.model)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            
            HStack {
                Label("\(router.connectedDevicesCount) متصل", systemImage: "person.2.fill")
                    .font(.caption2.bold())
                    .foregroundStyle(accent)
                Spacer()
                if router.isModified || router.hasFactoryMIMO {
                    Text("MIMO")
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.green.opacity(0.2))
                        .foregroundStyle(.green)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(12)
        .frame(width: 194)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(isSelected ? accent : Color.secondary.opacity(0.2), lineWidth: isSelected ? 2 : 1)
        )
        .onTapGesture(perform: onSelect)
    }
}

struct QuickServiceTile: View {
    let title: String
    let subtitle: String
    let icon: String
    let accent: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(accent)
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

struct MostUsedRow: View {
    let title: String
    let count: Int
    let icon: String
    let accent: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(accent)
                    .frame(width: 28)
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Spacer()
                Text("\(count) استخدام")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Image(systemName: "chevron.left")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

struct ThemePickerSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Section("المظهر") {
                    Picker("الوضع", selection: $appState.appearanceMode) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section("الألوان (16 لون)") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 14) {
                        ForEach(ThemeAccent.allThemes) { theme in
                            Button {
                                appState.selectedTheme = theme
                            } label: {
                                VStack(spacing: 6) {
                                    Circle()
                                        .fill(theme.color)
                                        .frame(width: 38, height: 38)
                                        .overlay(
                                            Circle()
                                                .stroke(.white, lineWidth: appState.selectedTheme.id == theme.id ? 3 : 0)
                                        )
                                    Text(theme.name)
                                        .font(.caption2)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("تخصيص المظهر")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("تم") { dismiss() }
                }
            }
        }
    }
}
