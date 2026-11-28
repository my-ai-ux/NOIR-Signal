import SwiftUI
import WebKit
import MapKit
import CoreLocation

struct ServicesView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var networkEngine = RouterNetworkEngine()
    @State private var selectedSpeedProvider: SpeedProvider = .fast
    @State private var showSpeedtestSheet = false
    @State private var showTowersSheet = false
    @State private var showBandManager = false
    @State private var showAntennaCompass = false
    @State private var showDevicesSheet = false
    @State private var showFullSettings = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    // 1. قسم الأبراج القريبة + بوصلة انتينا الميمو
                    VStack(alignment: .leading, spacing: 12) {
                        Text("الأبراج وتوجيه انتينا MIMO")
                            .font(.headline)
                        
                        HStack(spacing: 12) {
                            ServiceActionCard(
                                title: "الأبراج القريبة مني",
                                subtitle: "خريطة 5G/4G حول موقعك",
                                icon: "dot.radiowaves.left.and.right",
                                accent: appState.selectedTheme.color
                            ) {
                                showTowersSheet = true
                            }
                            
                            ServiceActionCard(
                                title: "بوصلة توجيه الميمو",
                                subtitle: "SINR: \(appState.signal.sinr) dB • RSRP: \(appState.signal.rsrp)",
                                icon: "safari.fill",
                                accent: appState.selectedTheme.color
                            ) {
                                showAntennaCompass = true
                            }
                        }
                    }
                    
                    // 2. فحص السرعة المدمج (FAST & Speedtest)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("فحص السرعة المباشر")
                                .font(.headline)
                            Spacer()
                            Picker("المزود", selection: $selectedSpeedProvider) {
                                Text("FAST").tag(SpeedProvider.fast)
                                Text("Speedtest").tag(SpeedProvider.speedtest)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 190)
                        }
                        
                        Button {
                            showSpeedtestSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "speedometer")
                                    .font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("بدء فحص \(selectedSpeedProvider.title) داخل التطبيق")
                                        .font(.subheadline.bold())
                                    Text("اختبار السرعة الفعلية على التردد الحالي (\(appState.signal.activeBands.joined(separator: "+")))")
                                        .font(.caption)
                                        .opacity(0.85)
                                }
                                Spacer()
                                Image(systemName: "play.circle.fill")
                                    .font(.title2)
                            }
                            .foregroundStyle(.white)
                            .padding()
                            .background(appState.selectedTheme.color.gradient)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                    }
                    .padding()
                    .liquidGlass(cornerRadius: 22, accent: appState.selectedTheme.color)
                    
                    // 3. محرك الترددات الذكي والآمن
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("الترددات والدمج الذكي")
                                .font(.headline)
                            Spacer()
                            Text(appState.signal.activeBands.joined(separator: " + "))
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(appState.selectedTheme.color.opacity(0.2))
                                .foregroundStyle(appState.selectedTheme.color)
                                .clipShape(Capsule())
                        }
                        
                        if !appState.previousBands.isEmpty {
                            HStack {
                                Image(systemName: "clock.arrow.circlepath")
                                    .foregroundStyle(Color(hex: "#00A8FF"))
                                Text("التردد السابق: \(appState.previousBands.joined(separator: " + "))")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color(hex: "#00A8FF"))
                                Spacer()
                                Button("استرجاع") {
                                    appState.revertToPreviousBands()
                                }
                                .font(.caption.bold())
                            }
                            .padding(8)
                            .background(Color(hex: "#00A8FF").opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        
                        HStack(spacing: 10) {
                            Button {
                                showBandManager = true
                            } label: {
                                Label("اختيار يدوي", systemImage: "slider.horizontal.3")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(.ultraThinMaterial)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            
                            Button {
                                Task {
                                    await networkEngine.runSafeComprehensiveBandScan(currentBands: appState.signal.activeBands)
                                }
                            } label: {
                                Label(networkEngine.isScanning ? "يفحص الاستقرار..." : "فحص أفضل تردد", systemImage: "shield.checkered")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(appState.selectedTheme.color.opacity(0.22))
                                    .foregroundStyle(appState.selectedTheme.color)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .disabled(networkEngine.isScanning)
                        }
                        
                        if networkEngine.isScanning {
                            VStack(alignment: .leading, spacing: 6) {
                                ProgressView(value: networkEngine.scanProgress)
                                    .tint(appState.selectedTheme.color)
                                Text(networkEngine.scanStatusText)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        if let best = networkEngine.bestSafeBand {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundStyle(.green)
                                    Text("أفضل تردد آمن ومستقر: \(best.bandCombo.joined(separator: " + "))")
                                        .font(.caption.bold())
                                        .foregroundStyle(.green)
                                }
                                Text("SINR: \(best.sinr) dB • RSRP: \(best.rsrp) dBm • Ping: \(best.pingMs)ms")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                
                                Button {
                                    appState.applyNewBands(best.bandCombo)
                                } label: {
                                    Text("تطبيق التردد الأفضل بأمان")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color(hex: "#00A8FF"))
                                        .foregroundStyle(.white)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                            .padding(12)
                            .background(.green.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding()
                    .liquidGlass(cornerRadius: 22, accent: appState.selectedTheme.color, isHighlighted: appState.showBandChangedGlow)
                    
                    // 4. كل إعدادات الراوتر الكاملة
                    VStack(alignment: .leading, spacing: 12) {
                        Text("إعدادات الراوتر الكاملة")
                            .font(.headline)
                        
                        SettingsMenuRow(title: "الأجهزة المتصلة وحظر المتطفلين", subtitle: "\(appState.devices.count) أجهزة متصلة حالياً", icon: "person.2.badge.gearshape.fill", accent: appState.selectedTheme.color) {
                            showDevicesSheet = true
                        }
                        SettingsMenuRow(title: "إعدادات الواي فاي (2.4GHz / 5GHz)", subtitle: "اسم الشبكة، كلمة المرور، شبكة الضيوف، القناة", icon: "wifi", accent: appState.selectedTheme.color) {
                            showFullSettings = true
                        }
                        SettingsMenuRow(title: "وضع الشبكة و APN وقفل البرج (PCI)", subtitle: "5G Only • 5G+4G • تثبيت السيكتور", icon: "antenna.radiowaves.left.and.right", accent: appState.selectedTheme.color) {
                            showFullSettings = true
                        }
                        SettingsMenuRow(title: "الجدار الناري، DNS، وفتح البورتات", subtitle: "Cloudflare 1.1.1.1 • DMZ • UPnP • Bridge Mode", icon: "shield.lefthalf.filled", accent: appState.selectedTheme.color) {
                            showFullSettings = true
                        }
                        SettingsMenuRow(title: "الرسائل القصيرة (SMS) وأكواد الشريحة", subtitle: "قراءة رسائل الشريحة وإرسال أكواد التفعيل", icon: "message.fill", accent: appState.selectedTheme.color) {
                            showFullSettings = true
                        }
                    }
                }
                .padding()
                .padding(.bottom, 85)
            }
            .navigationTitle("الخدمات")
            .sheet(isPresented: $showSpeedtestSheet) {
                EmbeddedSpeedtestView(provider: selectedSpeedProvider)
            }
            .sheet(isPresented: $showTowersSheet) {
                NearbyTowersRadarView()
            }
            .sheet(isPresented: $showAntennaCompass) {
                AntennaCompassView()
            }
            .sheet(isPresented: $showBandManager) {
                BandLockSheet()
            }
            .sheet(isPresented: $showDevicesSheet) {
                ConnectedDevicesSheet()
            }
            .sheet(isPresented: $showFullSettings) {
                FullRouterSettingsSheet()
            }
        }
    }
}

enum SpeedProvider: String, CaseIterable {
    case fast
    case speedtest
    
    var title: String {
        switch self {
        case .fast: return "FAST.com"
        case .speedtest: return "Speedtest"
        }
    }
    
    var url: URL {
        switch self {
        case .fast: return URL(string: "https://fast.com/ar/")!
        case .speedtest: return URL(string: "https://www.speedtest.net/ar")!
        }
    }
}

struct EmbeddedSpeedtestView: View {
    let provider: SpeedProvider
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            WebViewWrapper(url: provider.url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(provider.title)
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

struct NearbyTowersRadarView: View {
    @Environment(\.dismiss) var dismiss
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    
    var body: some View {
        NavigationStack {
            Map(position: $position) {
                UserAnnotation()
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
            }
            .navigationTitle("الأبراج القريبة مني")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                }
            }
        }
    }
}

struct AntennaCompassView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("وجّه انتينا الميمو نحو السهم")
                    .font(.headline)
                
                ZStack {
                    Circle()
                        .stroke(appState.selectedTheme.color.opacity(0.25), lineWidth: 16)
                        .frame(width: 220, height: 220)
                    
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(appState.selectedTheme.color)
                }
                
                HStack(spacing: 16) {
                    MetricBox(label: "SINR", value: "\(appState.signal.sinr) dB", color: .green)
                    MetricBox(label: "RSRP", value: "\(appState.signal.rsrp) dBm", color: appState.selectedTheme.color)
                    MetricBox(label: "RSRQ", value: "\(appState.signal.rsrq) dB", color: .orange)
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding(.top, 30)
            .navigationTitle("بوصلة انتينا MIMO")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("تم") { dismiss() }
                }
            }
        }
    }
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

struct BandLockSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    let all4G = ["B1", "B3", "B7", "B8", "B20", "B28", "B38", "B40", "B41"]
    let all5G = ["N1", "N3", "N28", "N41", "N77", "N78"]
    @State private var selectedBands: Set<String> = []
    
    var body: some View {
        NavigationStack {
            List {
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
            .onAppear {
                selectedBands = Set(appState.signal.activeBands)
            }
            .navigationTitle("دمج وتثبيت الترددات")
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
    @Environment(\.dismiss) var dismiss
    @State private var wifiName = "NOIR_5G_Ultra"
    @State private var wifiPass = "••••••••"
    @State private var networkMode = "5G + 4G Auto"
    @State private var dnsServer = "1.1.1.1"
    @State private var bridgeMode = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("إعدادات الواي فاي") {
                    TextField("اسم الشبكة (SSID)", text: $wifiName)
                    SecureField("كلمة المرور", text: $wifiPass)
                }
                Section("الشبكة والتردد") {
                    Picker("وضع الاتصال", selection: $networkMode) {
                        Text("5G + 4G Auto").tag("5G + 4G Auto")
                        Text("5G Only (SA/NSA)").tag("5G Only (SA/NSA)")
                        Text("4G Only").tag("4G Only")
                    }
                    TextField("DNS مخصص", text: $dnsServer)
                    Toggle("وضع الجسر (Bridge Mode)", isOn: $bridgeMode)
                }
                Section("النظام") {
                    Button("إعادة تشغيل الراوتر", role: .destructive) {}
                }
            }
            .navigationTitle("إعدادات الراوتر الكاملة")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("حفظ") { dismiss() }
                        .bold()
                }
            }
        }
    }
}

struct ServiceActionCard: View {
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
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .liquidGlass(cornerRadius: 18, accent: accent)
        }
    }
}

struct SettingsMenuRow: View {
    let title: String
    let subtitle: String
    let icon: String
    let accent: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(accent)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.left")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .liquidGlass(cornerRadius: 16, accent: accent)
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
