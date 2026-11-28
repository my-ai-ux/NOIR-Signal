import SwiftUI
import WebKit

struct ServicesView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var networkEngine = RouterNetworkEngine()
    @State private var selectedServiceDetail: ServiceCatalogItem?
    @State private var activeServiceScreen: String?
    
    let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // شريط حالة الاتصال المباشر بالراوتر
                    HStack(spacing: 10) {
                        Circle()
                            .fill(appState.isRouterLiveConnected ? Color.green : Color.orange)
                            .frame(width: 10, height: 10)
                        Text(appState.routerConnectionStatus)
                            .font(.caption.bold())
                        Spacer()
                        Button("اتصال الآن") {
                            Task {
                                appState.routerConnectionStatus = "جاري الاتصال بالراوتر..."
                                if let live = await networkEngine.autoDiscoverAndFetch(router: appState.activeRouter) {
                                    appState.signal = live
                                    appState.isRouterLiveConnected = true
                                    appState.routerConnectionStatus = "متصل فعلياً (\(appState.activeRouter.ipAddress))"
                                } else {
                                    appState.routerConnectionStatus = "تأكد من اتصالك بواي فاي الراوتر"
                                }
                            }
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(appState.selectedTheme.color.opacity(0.15))
                        .foregroundStyle(appState.selectedTheme.color)
                        .clipShape(Capsule())
                    }
                    .padding(14)
                    .liquidGlass(cornerRadius: 18, accent: appState.selectedTheme.color)
                    
                    Text("جميع الخدمات")
                        .font(.title3.bold())
                    
                    // شبكة الخدمات بأيقونات مصغرة احترافية
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(appState.allServicesCatalog) { item in
                            Button {
                                selectedServiceDetail = item
                            } label: {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        // أيقونة مصغرة للخدمة بنفس أسلوب الصورة
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(
                                                    LinearGradient(
                                                        colors: item.gradientColors.map { Color(hex: $0) },
                                                        startPoint: .topLeading,
                                                        endPoint: .bottomTrailing
                                                    )
                                                )
                                                .frame(width: 48, height: 48)
                                            
                                            Image(systemName: item.iconName)
                                                .font(.title3.bold())
                                                .foregroundStyle(.white)
                                        }
                                        
                                        Spacer()
                                        
                                        if appState.isFavorite(item.id) {
                                            Image(systemName: "star.fill")
                                                .font(.caption)
                                                .foregroundStyle(.yellow)
                                        }
                                    }
                                    
                                    Text(item.title)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    
                                    Text(item.shortSubtitle)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .liquidGlass(cornerRadius: 20, accent: Color(hex: item.gradientColors[0]))
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 90)
            }
            .navigationTitle("الخدمات")
            // صفحة تعريف الخدمة (مطابقة للصورة الثانية بالضبط)
            .sheet(item: $selectedServiceDetail) { serviceItem in
                ServiceDetailLandingSheet(service: serviceItem) {
                    selectedServiceDetail = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        appState.recordServiceUsage(serviceItem.id)
                        activeServiceScreen = serviceItem.id
                    }
                }
            }
            // فتح شاشة الخدمة الفعلية بعد الضغط على "استمرار"
            .sheet(item: Binding(
                get: { activeServiceScreen.map { ActiveServiceID(id: $0) } },
                set: { activeServiceScreen = $0?.id }
            )) { wrapper in
                switch wrapper.id {
                case "towers":
                    NearbyTowersRadarView()
                case "bands":
                    BandLockAndScannerSheet(networkEngine: networkEngine)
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

struct ActiveServiceID: Identifiable { let id: String }

// صفحة تعريف الخدمة المطابقة للصورة الثانية (أيقونة + اسم + زر المفضلة + وصف + زر استمرار أخضر)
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
            // الخلفية العلوية المتدرجة مع أزرار الرجوع والمشاركة
            ZStack(alignment: .top) {
                LinearGradient(
                    colors: [
                        Color(hex: service.gradientColors[0]).opacity(0.65),
                        Color(hex: service.gradientColors[1]).opacity(0.25),
                        Color(.systemBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 260)
                .ignoresSafeArea(edges: .top)
                
                VStack(spacing: 16) {
                    HStack {
                        ShareLink(item: "خدمة \(service.title) في تطبيق NOIR Signal") {
                            Image(systemName: "square.and.arrow.up")
                                .font(.body.bold())
                                .foregroundStyle(.primary)
                                .padding(10)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.body.bold())
                                .foregroundStyle(.primary)
                                .padding(10)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    
                    Spacer().frame(height: 16)
                    
                    // أيقونة الخدمة في المنتصف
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
                            .shadow(color: Color(hex: service.gradientColors[0]).opacity(0.35), radius: 12, y: 6)
                        
                        Image(systemName: service.iconName)
                            .font(.system(size: 36, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    
                    // اسم الخدمة
                    Text(service.title)
                        .font(.title2.bold())
                        .foregroundStyle(.primary)
                    
                    // كبسولة الإضافة إلى مركز المفضلة
                    Button {
                        withAnimation(.spring()) {
                            appState.toggleFavorite(service.id)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isFav ? "checkmark" : "plus")
                                .font(.subheadline.bold())
                            Text(isFav ? "تمت الإضافة إلى مركز المفضلة" : "إضافة إلى مركز المفضلة")
                                .font(.subheadline.bold())
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemBackground), in: Capsule())
                    }
                }
            }
            
            Divider()
                .padding(.vertical, 16)
            
            // قسم الوصف الترحيبي
            VStack(alignment: .leading, spacing: 10) {
                Text("أهلاً بك في خدمة \(service.title)!")
                    .font(.headline.bold())
                    .foregroundStyle(.primary)
                
                Text(service.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            
            // زر استمرار الأخضر العريض مطابق للصورة الثانية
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
        .background(Color(.systemBackground))
    }
}

struct BandLockAndScannerSheet: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject var networkEngine: RouterNetworkEngine
    @Environment(\.dismiss) var dismiss
    let all4G = ["B1", "B3", "B7", "B8", "B20", "B28", "B38", "B40", "B41"]
    let all5G = ["N1", "N3", "N28", "N41", "N77", "N78"]
    @State private var selectedBands: Set<String> = []
    
    var body: some View {
        NavigationStack {
            List {
                Section("الفحص الذكي الآمن") {
                    Button {
                        Task {
                            await networkEngine.runSafeComprehensiveBandScan(currentBands: appState.signal.activeBands)
                        }
                    } label: {
                        Label(networkEngine.isScanning ? "يفحص استقرار الترددات..." : "فحص أفضل تردد قبل التغيير", systemImage: "shield.checkered")
                            .bold()
                    }
                    .disabled(networkEngine.isScanning)
                    
                    if networkEngine.isScanning {
                        ProgressView(value: networkEngine.scanProgress)
                        Text(networkEngine.scanStatusText).font(.caption)
                    }
                    
                    if let best = networkEngine.bestSafeBand {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("الأفضل: \(best.bandCombo.joined(separator: " + ")) (SINR: \(best.sinr)dB)")
                                .font(.subheadline.bold())
                                .foregroundStyle(.green)
                            Button("تطبيق التردد الأفضل") {
                                appState.applyNewBands(best.bandCombo)
                                dismiss()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                }
                
                Section("ترددات 5G") {
                    ForEach(all5G, id: \.self) { band in
                        Toggle(band, isOn: Binding(
                            get: { selectedBands.contains(band) },
                            set: { if $0 { selectedBands.insert(band) } else { selectedBands.remove(band) } }
                        ))
                    }
                }
                
                Section("ترددات 4G LTE") {
                    ForEach(all4G, id: \.self) { band in
                        Toggle(band, isOn: Binding(
                            get: { selectedBands.contains(band) },
                            set: { if $0 { selectedBands.insert(band) } else { selectedBands.remove(band) } }
                        ))
                    }
                }
            }
            .onAppear { selectedBands = Set(appState.signal.activeBands) }
            .navigationTitle("الترددات والدمج")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("تطبيق") {
                        appState.applyNewBands(Array(selectedBands))
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}

struct DualSpeedtestSheet: View {
    @Environment(\.dismiss) var dismiss
    @State private var provider = 0
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("المزود", selection: $provider) {
                    Text("FAST.com").tag(0)
                    Text("Speedtest").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()
                
                WebViewWrapper(url: URL(string: provider == 0 ? "https://fast.com/ar/" : "https://www.speedtest.net/ar")!)
                    .ignoresSafeArea(edges: .bottom)
            }
            .navigationTitle("فحص السرعة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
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
        .liquidGlass(cornerRadius: 16, accent: color)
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
                Section("إعدادات الواي فاي") {
                    TextField("اسم الشبكة (SSID)", text: $wifiName)
                    SecureField("كلمة المرور", text: $wifiPass)
                }
                Section("الشبكة وتثبيت البرج (PCI Lock)") {
                    Picker("وضع الاتصال", selection: $networkMode) {
                        Text("5G + 4G Auto").tag("5G + 4G Auto")
                        Text("5G Only (SA/NSA)").tag("5G Only (SA/NSA)")
                        Text("4G Only").tag("4G Only")
                    }
                    TextField("قفل رقم السيكتور PCI", text: $appState.lockedPCI)
                        .keyboardType(.numberPad)
                    Toggle("مراقب ثبات 5G N78 التلقائي", isOn: $appState.watchdog5GEnabled)
                    TextField("DNS مخصص", text: $dnsServer)
                    Toggle("وضع الجسر (Bridge Mode)", isOn: $bridgeMode)
                }
                Section("النظام") {
                    Button("إعادة تشغيل الراوتر", role: .destructive) {
                        showRebootAlert = true
                    }
                }
            }
            .navigationTitle("إعدادات الراوتر الكاملة")
            .alert("إعادة تشغيل الراوتر", isPresented: $showRebootAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("تأكيد", role: .destructive) {}
            } message: {
                Text("هل أنت متأكد من إعادة تشغيل \(appState.activeRouter.name)؟")
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("حفظ") { dismiss() }
                        .bold()
                }
            }
        }
    }
}

struct ForumPlaceholderView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(appState.selectedTheme.color)
                Text("منتدى NOIR Signal")
                    .font(.title2.bold())
                Text("قريباً — مشاركة أفضل الترددات وإعدادات الانتينا حسب الحي والمشغل.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .navigationTitle("المنتدى")
        }
    }
}
