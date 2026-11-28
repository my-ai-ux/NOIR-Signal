import SwiftUI
import WebKit

struct ServicesView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var networkEngine = RouterNetworkEngine()
    @State private var selectedServiceDetail: ServiceCatalogItem?
    @State private var activeServiceScreen: String?
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(appState.isRouterLiveConnected ? Color.green : Color.orange)
                        .frame(width: 10, height: 10)
                    Text(appState.routerConnectionStatus)
                        .font(.caption.bold())
                        .foregroundStyle(.black)
                    Spacer()
                    Button("اتصال الآن") {
                        Task {
                            appState.routerConnectionStatus = "جاري الاتصال..."
                            if let live = await networkEngine.autoDiscoverAndFetch(router: appState.activeRouter) {
                                appState.signal = live
                                appState.isRouterLiveConnected = true
                                appState.routerConnectionStatus = "متصل (\(appState.activeRouter.ipAddress))"
                            } else {
                                appState.routerConnectionStatus = "تأكد من الاتصال بشبكة الراوتر"
                            }
                        }
                    }
                    .font(.caption.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                }
                .padding(14)
                .liquidGlass(cornerRadius: 18)
                
                ForEach(ServiceCategory.allCases, id: \.self) { category in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(category.rawValue)
                            .font(.title3.bold())
                            .foregroundStyle(.black)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 14) {
                                ForEach(appState.allServicesCatalog.filter { $0.category == category }) { item in
                                    Button {
                                        selectedServiceDetail = item
                                    } label: {
                                        VStack(spacing: 12) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                    .fill(
                                                        LinearGradient(
                                                            colors: item.gradientColors.map { Color(hex: $0) },
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        )
                                                    )
                                                    .frame(width: 58, height: 58)
                                                
                                                Image(systemName: item.iconName)
                                                    .font(.title2.bold())
                                                    .foregroundStyle(.white)
                                            }
                                            
                                            Text(item.title)
                                                .font(.caption.bold())
                                                .foregroundStyle(.black)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 118, height: 124)
                                        .liquidGlass(cornerRadius: 20)
                                    }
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
        .sheet(item: $selectedServiceDetail) { serviceItem in
            ServiceDetailLandingSheet(service: serviceItem) {
                selectedServiceDetail = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    appState.recordServiceUsage(serviceItem.id)
                    activeServiceScreen = serviceItem.id
                }
            }
        }
        .sheet(item: Binding(
            get: { activeServiceScreen.map { ActiveServiceID(id: $0) } },
            set: { activeServiceScreen = $0?.id }
        )) { wrapper in
            ServiceDestinationRouter(serviceID: wrapper.id, networkEngine: networkEngine)
        }
    }
}

struct ActiveServiceID: Identifiable { let id: String }

struct ServiceDestinationRouter: View {
    let serviceID: String
    @ObservedObject var networkEngine: RouterNetworkEngine
    
    var body: some View {
        switch serviceID {
        case "towers", "ar_camera":
            NearbyTowersRadarView()
        case "bands":
            BandLockAndScannerSheet(networkEngine: networkEngine)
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

struct ServiceDetailLandingSheet: View {
    @EnvironmentObject var appState: AppState
    let service: ServiceCatalogItem
    let onContinue: () -> Void
    @Environment(\.dismiss) var dismiss
    
    var isFav: Bool {
        appState.isFavorite(service.id)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [
                        Color(hex: service.gradientColors[0]).opacity(0.25),
                        Color.white
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 250)
                .ignoresSafeArea(edges: .top)
                
                VStack(spacing: 16) {
                    HStack {
                        ShareLink(item: "خدمة \(service.title) في تطبيق NOIR Signal") {
                            Image(systemName: "square.and.arrow.up")
                                .font(.body.bold())
                                .foregroundStyle(.black)
                                .padding(10)
                                .background(Color.black.opacity(0.06), in: Circle())
                        }
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.body.bold())
                                .foregroundStyle(.black)
                                .padding(10)
                                .background(Color.black.opacity(0.06), in: Circle())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    
                    Spacer().frame(height: 12)
                    
                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: service.gradientColors.map { Color(hex: $0) },
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 82, height: 82)
                        
                        Image(systemName: service.iconName)
                            .font(.system(size: 36, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    
                    Text(service.title)
                        .font(.title2.bold())
                        .foregroundStyle(.black)
                    
                    Button {
                        withAnimation(.spring()) {
                            appState.toggleFavorite(service.id)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isFav ? "checkmark" : "plus")
                                .font(.subheadline.bold())
                            Text(isFav ? "تمت الإضافة إلى المفضلة" : "إضافة إلى المفضلة")
                                .font(.subheadline.bold())
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.06), in: Capsule())
                    }
                }
            }
            
            Divider()
                .padding(.vertical, 16)
            
            VStack(alignment: .leading, spacing: 10) {
                Text("أهلاً بك في خدمة \(service.title)!")
                    .font(.headline.bold())
                    .foregroundStyle(.black)
                
                Text(service.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            
            Button(action: onContinue) {
                Text("استمرار")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color(hex: "#16A34A"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(.horizontal, 24)
            .padding(.top, 28)
            
            Spacer()
        }
        .background(Color.white)
    }
}

// صفحة الترددات الفخمة: إطار أحمر للتردد القديم + إطار أخضر للجديد + زر إعادة ضبط المصنع + البقاء في الصفحة
struct BandLockAndScannerSheet: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject var networkEngine: RouterNetworkEngine
    @Environment(\.dismiss) var dismiss
    
    let all5G = ["N78", "N41", "N77", "N28", "N1", "N3"]
    let all4G = ["B1", "B3", "B28", "B40", "B41", "B7", "B8", "B20", "B38"]
    @State private var selectedBands: Set<String> = []
    @State private var showFactoryResetAlert = false
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // 1. بطاقة حالة الترددات (التردد القديم بالأحمر + الجديد بالأخضر)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("حالة الترددات الحالية")
                                .font(.headline)
                                .foregroundStyle(.black)
                            Spacer()
                            Button {
                                showFactoryResetAlert = true
                            } label: {
                                Label("إعادة ضبط المصنع", systemImage: "arrow.counterclockwise")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.black.opacity(0.06))
                                    .foregroundStyle(.black)
                                    .clipShape(Capsule())
                            }
                        }
                        
                        // بطاقة التردد القديم بحواف حمراء
                        if !appState.previousBands.isEmpty {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("التردد السابق")
                                        .font(.caption.bold())
                                        .foregroundStyle(Color(hex: "#EF4444"))
                                    Text(appState.previousBands.joined(separator: " + "))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.black)
                                }
                                Spacer()
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(Color(hex: "#EF4444"))
                            }
                            .padding(14)
                            .background(Color(hex: "#EF4444").opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color(hex: "#EF4444"), lineWidth: 2)
                            )
                        }
                        
                        // بطاقة التردد الجديد / النشط بحواف خضراء
                        let hasNew = !appState.newlyAppliedBands.isEmpty
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(hasNew ? "التردد الجديد (نشط)" : "التردد النشط")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color(hex: "#16A34A"))
                                Text(appState.signal.activeBands.joined(separator: " + "))
                                    .font(.title3.bold())
                                    .foregroundStyle(.black)
                            }
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color(hex: "#16A34A"))
                        }
                        .padding(14)
                        .background(Color(hex: "#16A34A").opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color(hex: "#16A34A"), lineWidth: hasNew ? 2.2 : 1.2)
                        )
                    }
                    .padding(16)
                    .liquidGlass(cornerRadius: 22)
                    
                    // 2. بطاقة الفحص الذكي لأفضل تردد
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("الفاحص الذكي لأفضل تردد")
                                .font(.headline)
                                .foregroundStyle(.black)
                            Spacer()
                            Button {
                                Task {
                                    await networkEngine.runSafeComprehensiveBandScan(currentBands: appState.signal.activeBands)
                                }
                            } label: {
                                Label(networkEngine.isScanning ? "جاري الفحص..." : "ابدأ الفحص", systemImage: "sparkles")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Color.black)
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                            }
                            .disabled(networkEngine.isScanning)
                        }
                        
                        if networkEngine.isScanning {
                            ProgressView(value: networkEngine.scanProgress)
                                .tint(.black)
                            Text(networkEngine.scanStatusText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        if let best = networkEngine.bestSafeBand {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("الأفضل في موقعك: \(best.bandCombo.joined(separator: " + "))")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(Color(hex: "#16A34A"))
                                Text("SINR: \(best.sinr) dB • RSRP: \(best.rsrp) dBm • Ping: \(best.pingMs)ms")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                
                                Button {
                                    selectedBands = Set(best.bandCombo)
                                    appState.applyNewBands(best.bandCombo)
                                } label: {
                                    Text("اعتماد التردد الأفضل الآن")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(Color(hex: "#16A34A"))
                                        .foregroundStyle(.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                            .padding(12)
                            .background(Color(hex: "#16A34A").opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding(16)
                    .liquidGlass(cornerRadius: 22)
                    
                    // 3. شبكة اختيار ودمج ترددات 5G
                    VStack(alignment: .leading, spacing: 12) {
                        Text("ترددات الجيل الخامس (5G)")
                            .font(.headline)
                            .foregroundStyle(.black)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(all5G, id: \.self) { band in
                                BandChipButton(
                                    band: band,
                                    isSelected: selectedBands.contains(band),
                                    isNewActive: appState.newlyAppliedBands.contains(band),
                                    isOldPrevious: appState.previousBands.contains(band) && !appState.newlyAppliedBands.contains(band)
                                ) {
                                    if selectedBands.contains(band) {
                                        selectedBands.remove(band)
                                    } else {
                                        selectedBands.insert(band)
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                    .liquidGlass(cornerRadius: 22)
                    
                    // 4. شبكة اختيار ودمج ترددات 4G
                    VStack(alignment: .leading, spacing: 12) {
                        Text("ترددات الجيل الرابع (4G LTE)")
                            .font(.headline)
                            .foregroundStyle(.black)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(all4G, id: \.self) { band in
                                BandChipButton(
                                    band: band,
                                    isSelected: selectedBands.contains(band),
                                    isNewActive: appState.newlyAppliedBands.contains(band),
                                    isOldPrevious: appState.previousBands.contains(band) && !appState.newlyAppliedBands.contains(band)
                                ) {
                                    if selectedBands.contains(band) {
                                        selectedBands.remove(band)
                                    } else {
                                        selectedBands.insert(band)
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                    .liquidGlass(cornerRadius: 22)
                    
                    // زر تطبيق الدمج المختار (يبقيك في نفس الصفحة بدون خروج)
                    Button {
                        appState.applyNewBands(Array(selectedBands))
                    } label: {
                        Text("تطبيق الترددات المختارة")
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.black, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                }
                .padding()
            }
            .background(Color.white)
            .onAppear { selectedBands = Set(appState.signal.activeBands) }
            .navigationTitle("إدارة الترددات")
            .navigationBarTitleDisplayMode(.inline)
            .alert("إعادة ضبط المصنع", isPresented: $showFactoryResetAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("إعادة الضبط", role: .destructive) {
                    appState.resetBandsToFactory()
                    selectedBands = Set(appState.signal.activeBands)
                }
            } message: {
                Text("سيتم إلغاء جميع التعديلات وإرجاع الترددات إلى وضع المصنع التلقائي.")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                        .bold()
                        .foregroundStyle(.black)
                }
            }
        }
    }
}

struct BandChipButton: View {
    let band: String
    let isSelected: Bool
    let isNewActive: Bool
    let isOldPrevious: Bool
    let action: () -> Void
    
    var borderColor: Color {
        if isNewActive { return Color(hex: "#16A34A") }
        if isOldPrevious { return Color(hex: "#EF4444") }
        return isSelected ? .black : Color.black.opacity(0.12)
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(band)
                    .font(.subheadline.bold())
                if isNewActive {
                    Circle().fill(Color(hex: "#16A34A")).frame(width: 7, height: 7)
                } else if isOldPrevious {
                    Circle().fill(Color(hex: "#EF4444")).frame(width: 7, height: 7)
                }
            }
            .foregroundStyle(isSelected ? .white : .black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? Color.black : Color(hex: "#F8FAFC"), in: RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(borderColor, lineWidth: (isNewActive || isOldPrevious) ? 2.2 : 1)
            )
        }
    }
}

struct SingleSpeedtestSheet: View {
    let title: String
    let urlString: String
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            WebViewWrapper(url: URL(string: urlString)!)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("إغلاق") { dismiss() }
                            .foregroundStyle(.black)
                    }
                }
        }
    }
}

struct WebViewWrapper: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.load(URLRequest(url: url))
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct MetricBox: View {
    let label: String
    let value: String
    let color: Color
    var body: some View {
        VStack(spacing: 6) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline.bold()).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .liquidGlass(cornerRadius: 16)
    }
}

struct ConnectedDevicesSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                ForEach($appState.devices) { $device in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(device.name).font(.headline)
                            Text("\(device.ip) • \(String(format: "%.1f", device.consumedGB)) GB")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Toggle("حظر", isOn: $device.isBlocked)
                            .labelsHidden()
                            .tint(.red)
                    }
                }
            }
            .navigationTitle("الأجهزة المتصلة (\(appState.devices.count))")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("تم") { dismiss() }
                        .foregroundStyle(.black)
                }
            }
        }
    }
}

struct FullRouterSettingsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var wifiName = "NOIR_5G"
    @State private var wifiPass = "••••••••"
    @State private var networkMode = "5G + 4G Auto"
    @State private var dnsServer = "1.1.1.1"
    @State private var bridgeMode = false
    @State private var showRebootAlert = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("إعدادات الشبكة اللاسلكية") {
                    TextField("اسم الشبكة", text: $wifiName)
                    SecureField("كلمة المرور", text: $wifiPass)
                }
                Section("الشبكة وتثبيت البرج") {
                    Picker("نمط الاتصال", selection: $networkMode) {
                        Text("تلقائي (5G + 4G)").tag("5G + 4G Auto")
                        Text("الجيل الخامس فقط (5G)").tag("5G Only")
                        Text("الجيل الرابع فقط (4G)").tag("4G Only")
                    }
                    TextField("تثبيت البرج (PCI Lock)", text: $appState.lockedPCI)
                        .keyboardType(.numberPad)
                    Toggle("مراقب ثبات 5G التلقائي", isOn: $appState.watchdog5GEnabled)
                    TextField("خادم DNS", text: $dnsServer)
                    Toggle("وضع الجسر (Bridge Mode)", isOn: $bridgeMode)
                }
                Section("النظام") {
                    Button("إعادة تشغيل الراوتر", role: .destructive) {
                        showRebootAlert = true
                    }
                }
            }
            .navigationTitle("إعدادات الراوتر")
            .alert("إعادة التشغيل", isPresented: $showRebootAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("تأكيد", role: .destructive) {}
            } message: {
                Text("هل تريد إعادة تشغيل \(appState.activeRouter.name)؟")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("حفظ") {
                        appState.recordModification("تحديث إعدادات الشبكة والواي فاي")
                        dismiss()
                    }
                    .bold()
                    .foregroundStyle(.black)
                }
            }
        }
    }
}

struct ForumPlaceholderView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 52))
                .foregroundStyle(.black)
            Text("المنتدى")
                .font(.title2.bold())
                .foregroundStyle(.black)
            Text("قريباً — مشاركة أفضل الترددات وإعدادات الانتينا حسب المنطقة.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
    }
}
