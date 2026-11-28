import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var liveEngine = RouterNetworkEngine()
    @State private var selectedRouterForSettings: Int?
    @State private var showAddRouterSheet = false
    @State private var selectedFavoriteService: ServiceCatalogItem?
    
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
    
    var sortedMostModified: [ModificationEntry] {
        appState.modificationEntries.sorted { $0.count > $1.count }
    }
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 22) {
                // 1. بطاقة الاستهلاك العلوي القابلة للسحب يمين/يسار
                TabView(selection: $appState.activeRouterIndex.animation(.spring(response: 0.35, dampingFraction: 0.8))) {
                    ForEach(appState.routers.indices, id: \.self) { idx in
                        ConsumptionHeaderCard(router: appState.routers[idx])
                            .padding(.horizontal, 2)
                            .tag(idx)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .automatic))
                .frame(height: 192)
                
                // 2. قسم الراوترات (يتزامن مع السحب فوق ويفتح إعدادات الراوتر عند الضغط)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("الراوترات")
                            .font(.title3.bold())
                            .foregroundStyle(.black)
                        Spacer()
                        Button {
                            showAddRouterSheet = true
                        } label: {
                            Label("إضافة راوتر", systemImage: "plus.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.black)
                        }
                    }
                    
                    ScrollViewReader { proxy in
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(appState.routers.indices, id: \.self) { idx in
                                    RouterCardItem(
                                        router: appState.routers[idx],
                                        isSelected: idx == appState.activeRouterIndex,
                                        onTapRouter: {
                                            withAnimation {
                                                appState.activeRouterIndex = idx
                                            }
                                            selectedRouterForSettings = idx
                                        }
                                    )
                                    .id(idx)
                                }
                            }
                        }
                        .onChange(of: appState.activeRouterIndex) { _, newIndex in
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                proxy.scrollTo(newIndex, anchor: .center)
                            }
                        }
                    }
                }
                
                // 3. المفضلة (أيقونات والاسم فقط)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("المفضلة")
                            .font(.title3.bold())
                            .foregroundStyle(.black)
                        Spacer()
                        Button("تعديل") {
                            appState.selectedTab = 1
                        }
                        .font(.caption.bold())
                        .foregroundStyle(.black.opacity(0.6))
                    }
                    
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
                                            .foregroundStyle(.black)
                                            .lineLimit(1)
                                    }
                                    .frame(width: 112, height: 115)
                                    .liquidGlass(cornerRadius: 20)
                                }
                            }
                        }
                    }
                }
                
                // 4. الأكثر استخداماً
                VStack(alignment: .leading, spacing: 12) {
                    Text("الأكثر استخداماً")
                        .font(.title3.bold())
                        .foregroundStyle(.black)
                    
                    VStack(spacing: 10) {
                        ForEach(sortedMostUsed.prefix(3), id: \.item.id) { entry in
                            Button {
                                appState.recordServiceUsage(entry.item.id)
                                selectedFavoriteService = entry.item
                            } label: {
                                HStack {
                                    Image(systemName: entry.item.iconName)
                                        .foregroundStyle(.black)
                                        .frame(width: 28)
                                    Text(entry.item.title)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.black)
                                    Spacer()
                                    Text("\(entry.count) مرات")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Image(systemName: "chevron.left")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .liquidGlass(cornerRadius: 16)
                            }
                        }
                    }
                }
                
                // 5. الأكثر تعديلاً (بطاقات تفاعلية تفتح صفحة التعديل مباشرة عند الضغط)
                VStack(alignment: .leading, spacing: 12) {
                    Text("الأكثر تعديلاً")
                        .font(.title3.bold())
                        .foregroundStyle(.black)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(sortedMostModified) { mod in
                                Button {
                                    if mod.serviceTargetID == "router_3d" {
                                        selectedRouterForSettings = appState.activeRouterIndex
                                    } else if let foundService = appState.allServicesCatalog.first(where: { $0.id == mod.serviceTargetID }) {
                                        selectedFavoriteService = foundService
                                    } else {
                                        selectedRouterForSettings = appState.activeRouterIndex
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            ZStack {
                                                Circle()
                                                    .fill(Color.black)
                                                    .frame(width: 36, height: 36)
                                                Image(systemName: mod.iconName)
                                                    .font(.subheadline.bold())
                                                    .foregroundStyle(.white)
                                            }
                                            Spacer()
                                            Text("\(mod.count)×")
                                                .font(.caption.bold())
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Color.black.opacity(0.06))
                                                .foregroundStyle(.black)
                                                .clipShape(Capsule())
                                        }
                                        
                                        Text(mod.title)
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.black)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                        
                                        HStack(spacing: 4) {
                                            Text("فتح التعديل")
                                                .font(.caption2.bold())
                                                .foregroundStyle(.secondary)
                                            Image(systemName: "arrow.up.left")
                                                .font(.caption2.bold())
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .padding(14)
                                    .frame(width: 175, height: 135, alignment: .leading)
                                    .liquidGlass(cornerRadius: 20)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 100)
        }
        .background(Color.white)
        .task {
            if let updated = await liveEngine.autoDiscoverAndFetch(router: appState.activeRouter) {
                appState.signal = updated
                appState.isRouterLiveConnected = true
                appState.routerConnectionStatus = "متصل بالراوتر"
            }
        }
        .sheet(item: Binding(
            get: { selectedRouterForSettings.map { IndexedRouter(id: $0) } },
            set: { selectedRouterForSettings = $0?.id }
        )) { item in
            SpecificRouterSettingsSheet(router: $appState.routers[item.id])
        }
        .sheet(isPresented: $showAddRouterSheet) {
            AddRouterSheet()
        }
        .sheet(item: $selectedFavoriteService) { item in
            ServiceDestinationRouter(serviceID: item.id, networkEngine: liveEngine)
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
                .background(appState.currentCarrierColor.opacity(0.14))
                .clipShape(Capsule())
                
                Spacer()
                
                Text("\(Int(progress * 100))%")
                    .font(.subheadline.bold())
                    .foregroundStyle(.black)
            }
            
            HStack(alignment: .firstTextBaseline) {
                Text(String(format: "%.1f", router.consumedGB))
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(.black)
                Text("جيجابايت مستهلكة")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
            }
            
            HStack(spacing: 6) {
                Circle()
                    .fill(router.isConnected ? .green : .orange)
                    .frame(width: 7, height: 7)
                Text("\(router.name) (\(router.model)) • المتبقي \(String(format: "%.1f", max(router.quotaGB - router.consumedGB, 0))) GB")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.black.opacity(0.08))
                        .frame(height: 11)
                    
                    Capsule()
                        .fill(appState.currentCarrierColor)
                        .frame(width: geo.size.width * progress, height: 11)
                }
            }
            .frame(height: 11)
            .padding(.top, 2)
        }
        .padding(16)
        .liquidGlass(cornerRadius: 24, borderColor: Color.black.opacity(0.1))
    }
}

struct RouterCardItem: View {
    let router: RouterProfile
    let isSelected: Bool
    let onTapRouter: () -> Void
    
    var body: some View {
        Button(action: onTapRouter) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(hex: "#F8FAFC"))
                        .frame(width: 156, height: 112)
                    
                    RouterHardwareBodyGraphic(brand: router.brand, model: router.model, scale: 0.72)
                }
                
                Text(router.name)
                    .font(.subheadline.bold())
                    .foregroundStyle(.black)
                    .lineLimit(1)
                
                Text(router.model)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                
                HStack {
                    Label("\(router.connectedDevicesCount) متصل", systemImage: "person.2.fill")
                        .font(.caption2.bold())
                        .foregroundStyle(.black)
                    Spacer()
                    Image(systemName: "gearshape.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .frame(width: 180)
            .liquidGlass(
                cornerRadius: 22,
                borderColor: isSelected ? Color.black : Color.black.opacity(0.08),
                borderWidth: isSelected ? 1.8 : 1
            )
        }
    }
}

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
                            brand: router.brand,
                            model: router.model,
                            isModified: router.isModified || router.hasFactoryMIMO,
                            portCount: (router.modType == .mimo4x4) ? 4 : 2
                        )
                        .frame(height: 230)
                        .frame(maxWidth: .infinity)
                        
                        Label("اسحب للتحريك 3D", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption2.bold())
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.06), in: Capsule())
                    }
                }
                
                Section("بيانات الدخول والاتصال") {
                    TextField("الاسم المخصص", text: $router.name)
                    TextField("عنوان IP", text: $router.ipAddress)
                    TextField("اسم المستخدم", text: $router.username)
                    SecureField("كلمة المرور", text: $router.password)
                }
                
                Section("إعدادات الشبكة اللاسلكية (Wi-Fi)") {
                    TextField("اسم الشبكة", text: $router.wifiName)
                    TextField("كلمة مرور الشبكة", text: $router.wifiPassword)
                }
                
                Section("الشبكة وتثبيت البرج") {
                    Picker("نمط الاتصال", selection: $router.networkMode) {
                        Text("تلقائي (5G + 4G)").tag("5G + 4G Auto")
                        Text("الجيل الخامس فقط (5G)").tag("5G Only")
                        Text("الجيل الرابع فقط (4G)").tag("4G Only")
                    }
                    TextField("تثبيت البرج (PCI Lock)", text: $router.lockedPCI)
                        .keyboardType(.numberPad)
                    TextField("خادم DNS", text: $router.dnsServer)
                }
                
                Section("تعديل منافذ الانتينا (MIMO)") {
                    Toggle("الراوتر معدل بمنافذ خارجية", isOn: $router.isModified)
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
                    Button("إعادة تشغيل الراوتر", role: .destructive) {
                        showRebootAlert = true
                    }
                }
            }
            .navigationTitle("إعدادات \(router.name)")
            .navigationBarTitleDisplayMode(.inline)
            .alert("إعادة التشغيل", isPresented: $showRebootAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("تأكيد", role: .destructive) {}
            } message: {
                Text("هل تريد إعادة تشغيل \(router.name)؟")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("حفظ") {
                        appState.recordModification("تعديل إعدادات \(router.name)", targetID: "router_3d", icon: "wifi.router.fill")
                        dismiss()
                    }
                    .bold()
                    .foregroundStyle(.black)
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
                Section("بيانات الراوتر") {
                    TextField("الاسم المخصص (مثال: راوتر المنزل)", text: $name)
                    Picker("الشركة المصنعة", selection: $brand) {
                        ForEach(RouterBrand.allCases, id: \.self) { b in
                            Text(b.rawValue).tag(b)
                        }
                    }
                    .onChange(of: brand) { _, newBrand in
                        switch newBrand {
                        case .zte: ipAddress = "192.168.0.1"
                        case .nokia, .tplink: ipAddress = "192.168.1.1"
                        default: ipAddress = "192.168.8.1"
                        }
                    }
                    TextField("موديل الراوتر (مثال: MC888 أو CPE Pro)", text: $model)
                    TextField("عنوان IP", text: $ipAddress)
                        .keyboardType(.decimalPad)
                }
                
                Section("بيانات الدخول") {
                    TextField("اسم المستخدم", text: $username)
                    SecureField("كلمة المرور", text: $password)
                }
                
                Section("تعديل الانتينا (MIMO)") {
                    Toggle("الراوتر معدل بمنافذ خارجية", isOn: $isModified)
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
                        .foregroundStyle(.black)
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
                        appState.recordModification("إضافة راوتر (\(newRouter.name))", targetID: "router_3d", icon: "plus.circle.fill")
                        dismiss()
                    }
                    .bold()
                    .foregroundStyle(.black)
                }
            }
        }
    }
}
