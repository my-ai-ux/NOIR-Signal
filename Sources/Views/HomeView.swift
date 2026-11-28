import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var liveEngine = RouterNetworkEngine()
    @State private var selectedRouterForSettings: Int?
    @State private var showThemeSheet = false
    @State private var showAddRouterSheet = false
    @State private var selectedFavoriteService: ServiceCatalogItem?
    
    let liveTimer = Timer.publish(every: 3.0, on: .main, in: .common).autoconnect()
    
    var favoriteItems: [ServiceCatalogItem] {
        appState.allServicesCatalog.filter { appState.favoriteServiceIDs.contains($0.id) }
    }
    
    var sortedMostUsed: [(item: ServiceCatalogItem, count: Int)] {
        appState.allServicesCatalog
            .compactMap { item in
                let c = appState.serviceUsageCount[item.id] ?? 0
                return c > 0 ? (item, c) : nil
            }
            .sorted { $0.count > $1.count }
    }
    
    var sortedMostModified: [(title: String, count: Int)] {
        appState.modificationHistoryCount
            .map { ($0.key, $0.value) }
            .sorted { $0.count > $1.count }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    // 1. بطاقة الاستهلاك العلوي + خط طويل حسب الاستهلاك
                    ConsumptionHeaderCard(router: appState.activeRouter)
                    
                    // 2. قسم الراوترات (اضغط على أي راوتر لفتح إعداداته الخاصة + تحريك 3D)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("الراوترات")
                                .font(.title3.bold())
                            Spacer()
                            Button {
                                showAddRouterSheet = true
                            } label: {
                                Label("إضافة راوتر", systemImage: "plus.circle.fill")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(appState.selectedTheme.color)
                            }
                        }
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(appState.routers.indices, id: \.self) { idx in
                                    RouterCardItem(
                                        router: appState.routers[idx],
                                        isSelected: idx == appState.activeRouterIndex,
                                        accent: appState.selectedTheme.color,
                                        onTapRouter: {
                                            appState.activeRouterIndex = idx
                                            selectedRouterForSettings = idx
                                        }
                                    )
                                }
                            }
                        }
                    }
                    
                    // 3. المفضلة (أيقونات والاسم فقط)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("المفضلة")
                                .font(.title3.bold())
                            Spacer()
                            Button("تعديل") {
                                appState.selectedTab = 1
                            }
                            .font(.caption.bold())
                            .foregroundStyle(appState.selectedTheme.color)
                        }
                        
                        if favoriteItems.isEmpty {
                            Text("لا توجد خدمات في المفضلة بعد.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .liquidGlass(cornerRadius: 16, accent: appState.selectedTheme.color)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 14) {
                                    ForEach(favoriteItems) { item in
                                        Button {
                                            appState.recordServiceUsage(item.id)
                                            selectedFavoriteService = item
                                        } label: {
                                            VStack(spacing: 10) {
                                                ZStack {
                                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                        .fill(
                                                            LinearGradient(
                                                                colors: item.gradientColors.map { Color(hex: $0) },
                                                                startPoint: .topLeading,
                                                                endPoint: .bottomTrailing
                                                            )
                                                        )
                                                        .frame(width: 52, height: 52)
                                                    
                                                    Image(systemName: item.iconName)
                                                        .font(.title3.bold())
                                                        .foregroundStyle(.white)
                                                }
                                                
                                                Text(item.title)
                                                    .font(.caption.bold())
                                                    .foregroundStyle(.primary)
                                                    .lineLimit(1)
                                            }
                                            .frame(width: 112, height: 115)
                                            .liquidGlass(cornerRadius: 20, accent: Color(hex: item.gradientColors[0]))
                                        }
                                    }
                                }
                            }
                        }
                    }
                    
                    // 4. الأكثر استخداماً
                    VStack(alignment: .leading, spacing: 12) {
                        Text("الأكثر استخداماً")
                            .font(.title3.bold())
                        
                        VStack(spacing: 10) {
                            ForEach(sortedMostUsed.prefix(3), id: \.item.id) { entry in
                                Button {
                                    appState.recordServiceUsage(entry.item.id)
                                    selectedFavoriteService = entry.item
                                } label: {
                                    HStack {
                                        Image(systemName: entry.item.iconName)
                                            .foregroundStyle(Color(hex: entry.item.gradientColors[0]))
                                            .frame(width: 28)
                                        Text(entry.item.title)
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Text("\(entry.count) مرة")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        Image(systemName: "chevron.left")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding()
                                    .liquidGlass(cornerRadius: 16, accent: appState.selectedTheme.color)
                                }
                            }
                        }
                    }
                    
                    // 5. الأكثر تعديلاً (يعرض أكثر الإعدادات اللي عدلتها في التطبيق)
                    VStack(alignment: .leading, spacing: 12) {
                        Text("الأكثر تعديلاً")
                            .font(.title3.bold())
                        
                        VStack(spacing: 10) {
                            ForEach(sortedMostModified.prefix(4), id: \.title) { mod in
                                HStack {
                                    Image(systemName: "slider.horizontal.3")
                                        .foregroundStyle(appState.selectedTheme.color)
                                        .frame(width: 28)
                                    Text(mod.title)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text("\(mod.count) تعديل")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(appState.selectedTheme.color.opacity(0.15))
                                        .foregroundStyle(appState.selectedTheme.color)
                                        .clipShape(Capsule())
                                }
                                .padding()
                                .liquidGlass(cornerRadius: 16, accent: appState.selectedTheme.color)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("NOIR Signal")
            .task {
                if let updated = await liveEngine.autoDiscoverAndFetch(router: appState.activeRouter) {
                    appState.signal = updated
                    appState.isRouterLiveConnected = true
                    appState.routerConnectionStatus = "متصل فعلياً بالراوتر"
                }
            }
            .onReceive(liveTimer) { _ in
                Task {
                    if let updated = await liveEngine.autoDiscoverAndFetch(router: appState.activeRouter) {
                        appState.signal = updated
                        appState.isRouterLiveConnected = true
                        appState.routerConnectionStatus = "متصل فعلياً بالراوتر"
                    }
                }
            }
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
            // فتح الإعدادات الخاصة بالراوتر المضغوط عليه + مجسم 3D
            .sheet(item: Binding(
                get: { selectedRouterForSettings.map { IndexedRouter(id: $0) } },
                set: { selectedRouterForSettings = $0?.id }
            )) { item in
                SpecificRouterSettingsSheet(router: $appState.routers[item.id])
            }
            .sheet(isPresented: $showThemeSheet) {
                ThemePickerSheet()
            }
            .sheet(isPresented: $showAddRouterSheet) {
                AddRouterSheet()
            }
            .sheet(item: $selectedFavoriteService) { item in
                switch item.id {
                case "towers", "ar_camera":
                    NearbyTowersRadarView()
                case "bands":
                    BandLockAndScannerSheet(networkEngine: liveEngine)
                case "compass":
                    AntennaCompassView()
                case "fast_test":
                    SingleSpeedtestSheet(title: "FAST.com", urlString: "https://fast.com/ar/")
                case "speedtest_ookla":
                    SingleSpeedtestSheet(title: "Speedtest", urlString: "https://www.speedtest.net/ar")
                case "devices":
                    ConnectedDevicesSheet()
                default:
                    FullRouterSettingsSheet()
                }
            }
        }
    }
}

struct IndexedRouter: Identifiable { let id: Int }

struct ConsumptionHeaderCard: View {
    let router: RouterProfile
    @EnvironmentObject var appState: AppState
    
    var progress: Double {
        min(max(router.consumedGB / max(router.quotaGB, 1), 0), 1.0)
    }
    
    var carrierBadgeText: String {
        let info = appState.signal.carrierInfo
        if let sub = info.subName {
            return "\(info.group.rawValue) • \(sub)"
        }
        return info.group.rawValue
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    SignalBarsIcon(bars: 4, color: appState.currentCarrierColor)
                    Text(carrierBadgeText)
                        .font(.caption.bold())
                        .foregroundStyle(appState.currentCarrierColor)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(appState.currentCarrierColor.opacity(0.16))
                .clipShape(Capsule())
                
                Spacer()
                
                Text("\(Int(progress * 100))%")
                    .font(.subheadline.bold())
                    .foregroundStyle(appState.currentCarrierColor)
            }
            
            HStack(alignment: .firstTextBaseline) {
                Text(String(format: "%.1f", router.consumedGB))
                    .font(.system(size: 42, weight: .heavy, design: .rounded))
                Text("GB مستهلكة")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            
            HStack(spacing: 6) {
                Circle()
                    .fill(appState.isRouterLiveConnected ? .green : .orange)
                    .frame(width: 7, height: 7)
                Text("المصدر: \(router.name) (\(router.model)) • المتبقي \(String(format: "%.1f", max(router.quotaGB - router.consumedGB, 0))) GB")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.2))
                        .frame(height: 12)
                    
                    Capsule()
                        .fill(appState.currentCarrierColor.gradient)
                        .frame(width: geo.size.width * progress, height: 12)
                        .animation(.spring(response: 0.5), value: progress)
                }
            }
            .frame(height: 12)
            .padding(.top, 4)
        }
        .padding(18)
        .liquidGlass(cornerRadius: 24, accent: appState.currentCarrierColor)
    }
}

struct RouterCardItem: View {
    let router: RouterProfile
    let isSelected: Bool
    let accent: Color
    let onTapRouter: () -> Void
    
    var body: some View {
        Button(action: onTapRouter) {
            VStack(alignment: .leading, spacing: 10) {
                AsyncImage(url: URL(string: router.resolvedImageURL)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(width: 150, height: 110)
                            .rotation3DEffect(.degrees(isSelected ? 8 : 0), axis: (x: 0, y: 1, z: 0))
                    default:
                        Image(systemName: "wifi.router.fill")
                            .font(.system(size: 54))
                            .foregroundStyle(accent)
                            .frame(width: 150, height: 110)
                    }
                }
                
                Text(router.name)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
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
                    Image(systemName: "gearshape.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .frame(width: 185)
            .liquidGlass(cornerRadius: 22, accent: accent, isHighlighted: isSelected)
        }
    }
}

// صفحة الإعدادات الخاصة بالراوتر عند الضغط عليه من الرئيسية + تحريك صورته 3D
struct SpecificRouterSettingsSheet: View {
    @EnvironmentObject var appState: AppState
    @Binding var router: RouterProfile
    @Environment(\.dismiss) var dismiss
    @State private var showRebootAlert = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ZStack(alignment: .bottomTrailing) {
                        Interactive3DRouterImageView(
                            imageURL: router.resolvedImageURL,
                            isModified: router.isModified || router.hasFactoryMIMO,
                            portCount: (router.modType == .mimo4x4) ? 4 : 2,
                            accent: appState.selectedTheme.color
                        )
                        .frame(height: 240)
                        .frame(maxWidth: .infinity)
                        
                        Label("اسحب لتحريك 3D", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption2.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.ultraThinMaterial, in: Capsule())
                    }
                }
                
                Section("هوية واتصال الراوتر") {
                    TextField("الاسم المخصص", text: $router.name)
                    TextField("عنوان IP", text: $router.ipAddress)
                    TextField("اسم المستخدم", text: $router.username)
                    SecureField("كلمة مرور الدخول", text: $router.password)
                }
                
                Section("إعدادات الواي فاي الخاصة بهذا الراوتر") {
                    TextField("اسم شبكة الواي فاي", text: $router.wifiName)
                    TextField("كلمة مرور الواي فاي", text: $router.wifiPassword)
                }
                
                Section("الشبكة وتثبيت البرج") {
                    Picker("وضع الشبكة", selection: $router.networkMode) {
                        Text("5G + 4G Auto").tag("5G + 4G Auto")
                        Text("5G Only").tag("5G Only")
                        Text("4G Only").tag("4G Only")
                    }
                    TextField("تثبيت السيكتور (PCI Lock)", text: $router.lockedPCI)
                        .keyboardType(.numberPad)
                    TextField("DNS مخصص", text: $router.dnsServer)
                }
                
                Section("حالة انتينا MIMO والتعديل") {
                    Toggle("الراوتر معدل (مركب منافذ انتينا)", isOn: $router.isModified)
                    if router.isModified {
                        Picker("نوع التعديل", selection: $router.modType) {
                            Text("2x2 MIMO").tag(AntennaModType.mimo2x2)
                            Text("4x4 MIMO").tag(AntennaModType.mimo4x4)
                        }
                        Picker("نوع الوصلة", selection: $router.connectorType) {
                            ForEach(ConnectorType.allCases, id: \.self) { c in
                                Text(c.rawValue).tag(c)
                            }
                        }
                    }
                }
                
                Section {
                    Button("إعادة تشغيل هذا الراوتر", role: .destructive) {
                        showRebootAlert = true
                    }
                }
            }
            .navigationTitle("إعدادات \(router.name)")
            .navigationBarTitleDisplayMode(.inline)
            .alert("إعادة تشغيل الراوتر", isPresented: $showRebootAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("تأكيد", role: .destructive) {}
            } message: {
                Text("سيتم إعادة تشغيل \(router.name) الآن.")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("حفظ") {
                        appState.recordModification("تعديل إعدادات \(router.name)")
                        dismiss()
                    }
                    .bold()
                }
            }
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

struct AddRouterSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    
    @State private var name = ""
    @State private var model = ""
    @State private var brand: RouterBrand = .autoDetect
    @State private var ipAddress = "192.168.8.1"
    @State private var username = "admin"
    @State private var password = ""
    @State private var isModified = false
    @State private var modType: AntennaModType = .mimo4x4
    @State private var connectorType: ConnectorType = .ts9
    @State private var quotaGB: Double = 500
    
    var body: some View {
        NavigationStack {
            Form {
                Section("بيانات الراوتر (التطبيق يجلب صورته تلقائياً)") {
                    TextField("اسم مخصص (مثلاً: راوتر الصالة)", text: $name)
                    Picker("الشركة المصنعة", selection: $brand) {
                        ForEach(RouterBrand.allCases, id: \.self) { b in
                            Text(b.rawValue).tag(b)
                        }
                    }
                    .onChange(of: brand) { _, newBrand in
                        switch newBrand {
                        case .zte: ipAddress = "192.168.0.1"
                        case .nokia, .tplink, .asus: ipAddress = "192.168.1.1"
                        default: ipAddress = "192.168.8.1"
                        }
                    }
                    TextField("موديل الراوتر (مثال: MC888 أو CPE Pro)", text: $model)
                    TextField("عنوان IP", text: $ipAddress)
                        .keyboardType(.decimalPad)
                }
                
                Section("تسجيل الدخول للتحكم الكامل") {
                    TextField("اسم المستخدم", text: $username)
                    SecureField("كلمة مرور الراوتر", text: $password)
                }
                
                Section("انتينا MIMO والتعديل") {
                    Toggle("الراوتر معدل (مركب منافذ انتينا)", isOn: $isModified)
                    if isModified {
                        Picker("نوع التعديل", selection: $modType) {
                            Text("2x2 MIMO").tag(AntennaModType.mimo2x2)
                            Text("4x4 MIMO").tag(AntennaModType.mimo4x4)
                        }
                        Picker("نوع الوصلة", selection: $connectorType) {
                            ForEach(ConnectorType.allCases, id: \.self) { c in
                                Text(c.rawValue).tag(c)
                            }
                        }
                    }
                }
            }
            .navigationTitle("إضافة راوتر جديد")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("إلغاء") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("حفظ") {
                        let finalModel = model.isEmpty ? brand.rawValue : model
                        let newRouter = RouterProfile(
                            name: name.isEmpty ? finalModel : name,
                            model: finalModel,
                            brand: brand,
                            ipAddress: ipAddress,
                            username: username,
                            password: password,
                            hasFactoryMIMO: false,
                            factoryPortNote: isModified ? "معدل بوصلات \(connectorType.rawValue)" : "هوائيات داخلية",
                            isModified: isModified,
                            modType: isModified ? modType : .none,
                            connectorType: connectorType,
                            consumedGB: 0.0,
                            quotaGB: quotaGB,
                            connectedDevicesCount: 1,
                            isConnected: true
                        )
                        appState.routers.append(newRouter)
                        appState.activeRouterIndex = appState.routers.count - 1
                        appState.recordModification("إضافة راوتر (\(newRouter.name))")
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
