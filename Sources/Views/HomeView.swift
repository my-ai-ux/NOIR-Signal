import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var liveEngine = RouterNetworkEngine()
    @State private var inspectRouterIndex: Int?
    @State private var showThemeSheet = false
    @State private var showAddRouterSheet = false
    @State private var selectedFavoriteService: ServiceCatalogItem?
    
    let liveTimer = Timer.publish(every: 3.0, on: .main, in: .common).autoconnect()
    
    var favoriteItems: [ServiceCatalogItem] {
        appState.allServicesCatalog.filter { appState.favoriteServiceIDs.contains($0.id) }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // 1. بطاقة الاستهلاك العلوي أول شيء + اسم الراوتر تحته بخط صغير + خط الاستهلاك الطويل
                    ConsumptionHeaderCard(router: appState.activeRouter)
                    
                    // 2. قسم الراوترات (صورة حقيقية من النت قابلة للتحريك 3D + زر إضافة راوتر)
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
                    
                    // 3. مركز الخدمات المفضلة (يفتح الخدمة مباشرة عند الضغط)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("مركز المفضلة")
                                .font(.title3.bold())
                            Spacer()
                            Button("تعديل") {
                                appState.selectedTab = 1
                            }
                            .font(.caption.bold())
                            .foregroundStyle(appState.selectedTheme.color)
                        }
                        
                        if favoriteItems.isEmpty {
                            Text("لم تقم بإضافة خدمات للمفضلة بعد. اختر أي خدمة من تبويب الخدمات وأضفها هنا.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .liquidGlass(cornerRadius: 16, accent: appState.selectedTheme.color)
                        } else {
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                                ForEach(favoriteItems) { item in
                                    Button {
                                        appState.recordServiceUsage(item.id)
                                        selectedFavoriteService = item
                                    } label: {
                                        VStack(alignment: .leading, spacing: 10) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(
                                                        LinearGradient(
                                                            colors: item.gradientColors.map { Color(hex: $0) },
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                                    .frame(width: 40, height: 40)
                                                Image(systemName: item.iconName)
                                                    .font(.body.bold())
                                                    .foregroundStyle(.white)
                                            }
                                            
                                            Text(item.title)
                                                .font(.subheadline.bold())
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)
                                            
                                            Text(item.shortSubtitle)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(14)
                                        .liquidGlass(cornerRadius: 18, accent: Color(hex: item.gradientColors[0]))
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
                .padding(.bottom, 90)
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
            .sheet(item: Binding(
                get: { inspectRouterIndex.map { IndexedRouter(id: $0) } },
                set: { inspectRouterIndex = $0?.id }
            )) { item in
                Router3DInspectorView(router: $appState.routers[item.id])
            }
            .sheet(isPresented: $showThemeSheet) {
                ThemePickerSheet()
            }
            .sheet(isPresented: $showAddRouterSheet) {
                AddRouterSheet()
            }
            .sheet(item: $selectedFavoriteService) { item in
                switch item.id {
                case "towers":
                    NearbyTowersRadarView()
                case "bands":
                    BandLockAndScannerSheet(networkEngine: liveEngine)
                case "compass":
                    AntennaCompassView()
                case "speedtest":
                    DualSpeedtestSheet()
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

struct Router3DCard: View {
    let router: RouterProfile
    let isSelected: Bool
    let accent: Color
    let onSelect: () -> Void
    let onInspect3D: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                AsyncImage(url: URL(string: router.imageURL)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(width: 150, height: 115)
                            .rotation3DEffect(.degrees(isSelected ? 8 : 0), axis: (x: 0, y: 1, z: 0))
                    default:
                        Image(systemName: "wifi.router.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(accent)
                            .frame(width: 150, height: 115)
                    }
                }
                
                Button(action: onInspect3D) {
                    Image(systemName: "cube.transparent.fill")
                        .font(.caption.bold())
                        .padding(8)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                }
                .padding(4)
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
        .frame(width: 185)
        .liquidGlass(cornerRadius: 22, accent: accent, isHighlighted: isSelected)
        .onTapGesture(perform: onSelect)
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
            .liquidGlass(cornerRadius: 16, accent: accent)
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
    @State private var imageURL = "https://consumer.huawei.com/content/dam/huawei-cbg-site/common/mkt/pdp/routers/5g-cpe-pro-2/img/pic-5g-cpe-pro-2.png"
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
                Section("بيانات الراوتر") {
                    TextField("اسم مخصص (مثلاً: راوتر الصالة)", text: $name)
                    Picker("الشركة المصنعة", selection: $brand) {
                        ForEach(RouterBrand.allCases, id: \.self) { b in
                            Text(b.rawValue).tag(b)
                        }
                    }
                    .onChange(of: brand) { _, newBrand in
                        switch newBrand {
                        case .zte:
                            ipAddress = "192.168.0.1"
                            imageURL = "https://www.ztedevices.com/content/dam/zte-devices/global/products/smart-home/zte-5g-cpe-mc888/mc888-kv.png"
                        case .nokia:
                            ipAddress = "192.168.1.1"
                            imageURL = "https://www.nokia.com/sites/default/files/styles/scale_720_no_crop/public/2021-02/nokia-fastmile-5g-gateway-3-front.png"
                        default:
                            ipAddress = "192.168.8.1"
                            imageURL = "https://consumer.huawei.com/content/dam/huawei-cbg-site/common/mkt/pdp/routers/5g-cpe-pro-2/img/pic-5g-cpe-pro-2.png"
                        }
                    }
                    TextField("موديل الراوتر (اختياري)", text: $model)
                    TextField("رابط صورة الراوتر (من النت)", text: $imageURL)
                        .keyboardType(.URL)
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
                            imageURL: imageURL,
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
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
