import Foundation
import SwiftUI

enum RouterBrand: String, CaseIterable, Codable {
    case autoDetect = "اكتشاف تلقائي (كل الراوترات)"
    case huawei = "Huawei / Brovi"
    case zte = "ZTE"
    case nokia = "Nokia FastMile"
    case oppo = "Oppo 5G CPE"
    case fiberhome = "FiberHome"
    case tplink = "TP-Link"
    case netgear = "Netgear"
    case asus = "ASUS"
    case generic = "راوتر عام (Gateway)"
    
    // التطبيق يجلب صورة الراوتر تلقائياً حسب نوعه بدون تدخل المستخدم
    var automaticImageURL: String {
        switch self {
        case .huawei, .autoDetect:
            return "https://consumer.huawei.com/content/dam/huawei-cbg-site/common/mkt/pdp/routers/5g-cpe-pro-2/img/pic-5g-cpe-pro-2.png"
        case .zte:
            return "https://www.ztedevices.com/content/dam/zte-devices/global/products/smart-home/zte-5g-cpe-mc888/mc888-kv.png"
        case .nokia:
            return "https://www.nokia.com/sites/default/files/styles/scale_720_no_crop/public/2021-02/nokia-fastmile-5g-gateway-3-front.png"
        case .oppo:
            return "https://image.oppo.com/content/dam/oppo/common/mkt/v2-2/5g-cpe-t1a/navigation/5g-cpe-t1a-navigation.png"
        default:
            return "https://consumer.huawei.com/content/dam/huawei-cbg-site/common/mkt/pdp/routers/5g-cpe-pro-2/img/pic-5g-cpe-pro-2.png"
        }
    }
}

enum AntennaModType: String, CaseIterable, Codable {
    case none = "بدون تعديل (مصنع)"
    case mimo2x2 = "معدل 2x2 MIMO (منفذين)"
    case mimo4x4 = "معدل 4x4 MIMO (4 منافذ)"
}

enum ConnectorType: String, CaseIterable, Codable {
    case sma = "SMA"
    case ts9 = "TS9"
}

enum SaudiCarrierGroup: String, CaseIterable, Codable {
    case stc = "STC"
    case mobily = "موبايلي"
    case zain = "زين"
    
    var brandHex: String {
        switch self {
        case .stc: return "#7B2CBF"
        case .mobily: return "#0095D9"
        case .zain: return "#00A859"
        }
    }
    
    var brandColor: Color { Color(hex: brandHex) }
    
    var subBrands: [String] {
        switch self {
        case .stc: return ["جوّي (Jawwy)", "فيرجن موبايل", "ليبارا"]
        case .mobily: return ["سلام موبايل", "ريد بُل موبايل", "عذيب GO"]
        case .zain: return ["ياقوت (Yaqoot)"]
        }
    }
    
    static func detect(from operatorString: String) -> (group: SaudiCarrierGroup, subName: String?) {
        let lower = operatorString.lowercased()
        if lower.contains("yaqoot") || lower.contains("ياقوت") {
            return (.zain, "ياقوت (Yaqoot)")
        } else if lower.contains("zain") || lower.contains("زين") || lower.contains("42004") {
            return (.zain, nil)
        } else if lower.contains("salam") || lower.contains("سلام") {
            return (.mobily, "سلام موبايل")
        } else if lower.contains("red bull") || lower.contains("ريد") {
            return (.mobily, "ريد بُل موبايل")
        } else if lower.contains("mobily") || lower.contains("موبايلي") || lower.contains("42003") {
            return (.mobily, nil)
        } else if lower.contains("jawwy") || lower.contains("جوي") || lower.contains("جوّي") {
            return (.stc, "جوّي (Jawwy)")
        } else if lower.contains("virgin") || lower.contains("فيرجن") {
            return (.stc, "فيرجن موبايل")
        } else if lower.contains("lebara") || lower.contains("ليبارا") {
            return (.stc, "ليبارا")
        }
        return (.stc, nil)
    }
}

enum ServiceCategory: String, CaseIterable {
    case routers = "الرواتر"
    case speedtest = "فحص السرعة"
    case antenna = "انتينا"
}

struct ServiceCatalogItem: Identifiable, Hashable {
    let id: String
    let category: ServiceCategory
    let title: String
    let description: String
    let iconName: String
    let gradientColors: [String]
}

struct RouterProfile: Identifiable, Codable {
    var id = UUID()
    var name: String
    var model: String
    var brand: RouterBrand
    var ipAddress: String
    var username: String
    var password: String
    var hasFactoryMIMO: Bool
    var factoryPortNote: String
    
    // إعدادات خاصة بكل راوتر
    var wifiName: String = "NOIR_5G"
    var wifiPassword: String = "12345678"
    var networkMode: String = "5G + 4G Auto"
    var lockedPCI: String = ""
    var dnsServer: String = "1.1.1.1"
    var activeBands: [String] = ["B1", "B3", "B28", "N78"]
    
    var isModified: Bool = false
    var modType: AntennaModType = .none
    var connectorType: ConnectorType = .ts9
    var modSupportedBands: String = "4G + 5G (N78 / N41)"
    
    var consumedGB: Double
    var quotaGB: Double
    var connectedDevicesCount: Int
    var isConnected: Bool
    
    var resolvedImageURL: String {
        let lowerModel = model.lowercased()
        if lowerModel.contains("zte") || lowerModel.contains("mc888") || lowerModel.contains("mc801") {
            return RouterBrand.zte.automaticImageURL
        } else if lowerModel.contains("nokia") || lowerModel.contains("fastmile") {
            return RouterBrand.nokia.automaticImageURL
        } else if lowerModel.contains("oppo") {
            return RouterBrand.oppo.automaticImageURL
        }
        return brand.automaticImageURL
    }
}

struct SignalMetrics {
    var rsrp: Int = -82
    var sinr: Int = 21
    var rsrq: Int = -7
    var rssi: Int = -55
    var cellID: String = "42004-88412"
    var pci: String = "314"
    var operatorName: String = "Yaqoot 5G"
    var activeBands: [String] = ["B1", "B3", "B28", "N78"]
    var downloadMbps: Double = 640.5
    var uploadMbps: Double = 85.2
    
    var carrierInfo: (group: SaudiCarrierGroup, subName: String?) {
        SaudiCarrierGroup.detect(from: operatorName)
    }
}

struct ConnectedDevice: Identifiable {
    let id = UUID()
    var name: String
    var ip: String
    var mac: String
    var consumedGB: Double
    var isBlocked: Bool = false
}

class AppState: ObservableObject {
    @Published var selectedTheme: ThemeAccent = ThemeAccent.allThemes[0] {
        didSet { UserDefaults.standard.set(selectedTheme.id, forKey: "noir_theme_id") }
    }
    @Published var appearanceMode: AppearanceMode = .light {
        didSet { UserDefaults.standard.set(appearanceMode.rawValue, forKey: "noir_appearance") }
    }
    @Published var selectedTab: Int = 0
    @Published var watchdog5GEnabled: Bool = true
    @Published var lockedPCI: String = ""
    @Published var routerConnectionStatus: String = "جاري البحث عن الراوتر..."
    @Published var isRouterLiveConnected: Bool = false
    
    @Published var previousBands: [String] = []
    @Published var showBandChangedGlow: Bool = false
    
    @Published var routers: [RouterProfile] = [] {
        didSet { saveRouters() }
    }
    
    @Published var activeRouterIndex: Int = 0
    @Published var signal = SignalMetrics()
    @Published var devices: [ConnectedDevice] = [
        ConnectedDevice(name: "iPhone", ip: "192.168.8.101", mac: "A4:83:E7:12:44:01", consumedGB: 42.1),
        ConnectedDevice(name: "PlayStation 5", ip: "192.168.8.102", mac: "BC:30:5B:99:11:20", consumedGB: 88.4),
        ConnectedDevice(name: "Smart TV", ip: "192.168.8.103", mac: "D0:03:DF:77:21:88", consumedGB: 39.5),
        ConnectedDevice(name: "Windows PC", ip: "192.168.8.104", mac: "3C:52:82:40:19:AA", consumedGB: 14.6)
    ]
    
    // قائمة الخدمات مقسمة إلى (الرواتر، فحص السرعة، انتينا)
    let allServicesCatalog: [ServiceCatalogItem] = [
        // قسم: الرواتر
        ServiceCatalogItem(
            id: "bands",
            category: .routers,
            title: "تغيير الترددات",
            description: "فحص شامل لجميع ترددات 5G و 4G ودمج الترددات الأسرع بأمان مع حفظ التردد السابق.",
            iconName: "waveform.path.ecg",
            gradientColors: ["#10B981", "#6EE7B7"]
        ),
        ServiceCatalogItem(
            id: "devices",
            category: .routers,
            title: "الأجهزة المتصلة",
            description: "عرض جميع الأجهزة المتصلة بالراوتر وحظر المتطفلين بضغطة زر.",
            iconName: "person.2.badge.gearshape.fill",
            gradientColors: ["#06B6D4", "#67E8F9"]
        ),
        ServiceCatalogItem(
            id: "settings",
            category: .routers,
            title: "إعدادات الراوتر",
            description: "تعديل اسم الواي فاي، كلمة المرور، وضع الشبكة، قفل PCI، و DNS.",
            iconName: "wifi.router.fill",
            gradientColors: ["#6366F1", "#A5B4FC"]
        ),
        
        // قسم: فحص السرعة
        ServiceCatalogItem(
            id: "fast_test",
            category: .speedtest,
            title: "فحص FAST",
            description: "قياس سرعة التحميل الفعلية عبر خوادم Netflix FAST مباشرة داخل التطبيق.",
            iconName: "bolt.fill",
            gradientColors: ["#EF4444", "#FCA5A5"]
        ),
        ServiceCatalogItem(
            id: "speedtest_ookla",
            category: .speedtest,
            title: "فحص Speedtest",
            description: "قياس سرعة التحميل والرفع والبنق (Ping) عبر Ookla Speedtest.",
            iconName: "speedometer",
            gradientColors: ["#F97316", "#FDBA74"]
        ),
        
        // قسم: انتينا
        ServiceCatalogItem(
            id: "towers",
            category: .antenna,
            title: "الأبراج القريبة",
            description: "خريطة الأبراج القريبة لـ STC وموبايلي وزين والتابعين لهم مع نسبة الازدحام وتقييم الجدوى.",
            iconName: "dot.radiowaves.left.and.right",
            gradientColors: ["#3B82F6", "#93C5FD"]
        ),
        ServiceCatalogItem(
            id: "compass",
            category: .antenna,
            title: "بوصلة الانتينا",
            description: "ضبط توجيه انتينا الميمو فوق السطح مع قراءات SINR حية ومنبّه صوتي.",
            iconName: "safari.fill",
            gradientColors: ["#8B5CF6", "#C4B5FD"]
        ),
        ServiceCatalogItem(
            id: "ar_camera",
            category: .antenna,
            title: "كاميرا البرج AR",
            description: "تحديد موقع البرج في السماء عبر الكاميرا والواقع المعزز لتوجيه صحن الميمو بدقة.",
            iconName: "camera.viewfinder",
            gradientColors: ["#EC4899", "#F9A8D4"]
        )
    ]
    
    @Published var favoriteServiceIDs: [String] = ["towers", "bands", "compass", "fast_test"] {
        didSet { UserDefaults.standard.set(favoriteServiceIDs, forKey: "noir_fav_services") }
    }
    
    // سجل الأكثر استخداماً
    @Published var serviceUsageCount: [String: Int] = [
        "bands": 24, "towers": 18, "compass": 15, "fast_test": 12
    ] {
        didSet { UserDefaults.standard.set(serviceUsageCount, forKey: "noir_usage_counts") }
    }
    
    // سجل الأكثر تعديلاً في التطبيق
    @Published var modificationHistoryCount: [String: Int] = [
        "دمج الترددات (B1+B3+N78)": 14,
        "تعديل منافذ انتينا MIMO": 6,
        "تغيير اسم وكلمة مرور الواي فاي": 4,
        "تثبيت السيكتور (PCI Lock)": 3
    ] {
        didSet { UserDefaults.standard.set(modificationHistoryCount, forKey: "noir_mod_counts") }
    }
    
    var activeRouter: RouterProfile {
        get {
            guard routers.indices.contains(activeRouterIndex) else {
                return routers.first ?? Self.defaultRouters[0]
            }
            return routers[activeRouterIndex]
        }
        set {
            if routers.indices.contains(activeRouterIndex) {
                routers[activeRouterIndex] = newValue
            }
        }
    }
    
    var currentCarrierColor: Color {
        signal.carrierInfo.group.brandColor
    }
    
    init() {
        if let savedThemeId = UserDefaults.standard.string(forKey: "noir_theme_id"),
           let found = ThemeAccent.allThemes.first(where: { $0.id == savedThemeId }) {
            self.selectedTheme = found
        }
        if let savedMode = UserDefaults.standard.string(forKey: "noir_appearance"),
           let mode = AppearanceMode(rawValue: savedMode) {
            self.appearanceMode = mode
        }
        if let savedFavs = UserDefaults.standard.stringArray(forKey: "noir_fav_services") {
            self.favoriteServiceIDs = savedFavs
        }
        if let savedUsage = UserDefaults.standard.dictionary(forKey: "noir_usage_counts") as? [String: Int] {
            self.serviceUsageCount = savedUsage
        }
        if let savedMods = UserDefaults.standard.dictionary(forKey: "noir_mod_counts") as? [String: Int] {
            self.modificationHistoryCount = savedMods
        }
        if let data = UserDefaults.standard.data(forKey: "noir_saved_routers"),
           let decoded = try? JSONDecoder().decode([RouterProfile].self, from: data),
           !decoded.isEmpty {
            self.routers = decoded
        } else {
            self.routers = Self.defaultRouters
        }
    }
    
    private func saveRouters() {
        if let encoded = try? JSONEncoder().encode(routers) {
            UserDefaults.standard.set(encoded, forKey: "noir_saved_routers")
        }
    }
    
    func isFavorite(_ serviceID: String) -> Bool {
        favoriteServiceIDs.contains(serviceID)
    }
    
    func toggleFavorite(_ serviceID: String) {
        if let idx = favoriteServiceIDs.firstIndex(of: serviceID) {
            favoriteServiceIDs.remove(at: idx)
        } else {
            favoriteServiceIDs.append(serviceID)
        }
    }
    
    func recordServiceUsage(_ id: String) {
        serviceUsageCount[id, default: 0] += 1
    }
    
    func recordModification(_ title: String) {
        modificationHistoryCount[title, default: 0] += 1
    }
    
    static let defaultRouters: [RouterProfile] = [
        RouterProfile(
            name: "الراوتر المتصل (تلقائي)",
            model: "5G CPE Pro / Ultra",
            brand: .autoDetect,
            ipAddress: "192.168.8.1",
            username: "admin",
            password: "",
            hasFactoryMIMO: false,
            factoryPortNote: "وضع المصنع (بدون انتينا خارجية حالياً — يقبل التعديل)",
            isModified: false,
            consumedGB: 142.8,
            quotaGB: 500.0,
            connectedDevicesCount: 8,
            isConnected: true
        ),
        RouterProfile(
            name: "ZTE 5G CPE MC888",
            model: "ZTE MC888 / MC801A",
            brand: .zte,
            ipAddress: "192.168.0.1",
            username: "admin",
            password: "",
            hasFactoryMIMO: true,
            factoryPortNote: "يدعم منافذ انتينا خارجية (TS9)",
            consumedGB: 64.2,
            quotaGB: 300.0,
            connectedDevicesCount: 4,
            isConnected: false
        ),
        RouterProfile(
            name: "Nokia FastMile 5G",
            model: "Nokia 5G Gateway 3.2",
            brand: .nokia,
            ipAddress: "192.168.1.1",
            username: "admin",
            password: "",
            hasFactoryMIMO: false,
            factoryPortNote: "هوائيات داخلية عالية الكسب (يقبل التعديل)",
            consumedGB: 51.0,
            quotaGB: 300.0,
            connectedDevicesCount: 3,
            isConnected: false
        )
    ]
    
    func applyNewBands(_ newBands: [String]) {
        let sortedNew = newBands.sorted()
        guard !sortedNew.isEmpty, sortedNew != signal.activeBands else { return }
        previousBands = signal.activeBands
        signal.activeBands = sortedNew
        activeRouter.activeBands = sortedNew
        recordModification("دمج الترددات (\(sortedNew.joined(separator: "+")))")
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            showBandChangedGlow = true
        }
    }
    
    func revertToPreviousBands() {
        guard !previousBands.isEmpty else { return }
        let current = signal.activeBands
        signal.activeBands = previousBands
        previousBands = current
        withAnimation(.spring()) {
            showBandChangedGlow = false
        }
    }
}
