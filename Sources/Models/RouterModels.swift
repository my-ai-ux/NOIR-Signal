import Foundation
import SwiftUI

enum RouterBrand: String, CaseIterable, Codable {
    case autoDetect = "اكتشاف تلقائي"
    case huawei = "Huawei / Brovi"
    case zte = "ZTE"
    case nokia = "Nokia FastMile"
    case oppo = "Oppo 5G CPE"
    case fiberhome = "FiberHome"
    case tplink = "TP-Link"
    case generic = "راوتر عام"
}

enum AntennaModType: String, CaseIterable, Codable {
    case none = "بدون تعديل (مصنع)"
    case mimo2x2 = "معدل 2x2 MIMO (منفذان)"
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
    case routers = "الراوتر"
    case speedtest = "فحص السرعة"
    case antenna = "الانتينا والأبراج"
}

struct ServiceCatalogItem: Identifiable, Hashable {
    let id: String
    let category: ServiceCategory
    let title: String
    let description: String
    let iconName: String
    let gradientColors: [String]
}

struct ModificationEntry: Identifiable, Codable, Hashable {
    var id: String { title }
    let title: String
    let serviceTargetID: String
    let iconName: String
    var count: Int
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

@MainActor
class AppState: ObservableObject {
    @Published var selectedTab: Int = 0
    @Published var watchdog5GEnabled: Bool = true
    @Published var lockedPCI: String = ""
    @Published var routerConnectionStatus: String = "جاهز للاتصال بالراوتر"
    @Published var isRouterLiveConnected: Bool = false
    
    @Published var previousBands: [String] = []
    @Published var newlyAppliedBands: [String] = []
    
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
    
    let allServicesCatalog: [ServiceCatalogItem] = [
        ServiceCatalogItem(
            id: "bands",
            category: .routers,
            title: "تغيير الترددات",
            description: "فحص استقرار ترددات 5G و 4G المتاحة ودمج الترددات الأسرع بأمان مع إمكانية إعادة ضبط المصنع.",
            iconName: "waveform.path.ecg",
            gradientColors: ["#111827", "#374151"]
        ),
        ServiceCatalogItem(
            id: "devices",
            category: .routers,
            title: "الأجهزة المتصلة",
            description: "عرض قائمة الأجهزة المتصلة بالشبكة وحجم استهلاك كل جهاز مع إمكانية حظر أي جهاز غير مصرح له.",
            iconName: "person.2.badge.gearshape.fill",
            gradientColors: ["#1F2937", "#4B5563"]
        ),
        ServiceCatalogItem(
            id: "settings",
            category: .routers,
            title: "إعدادات الراوتر",
            description: "تعديل اسم الشبكة اللاسلكية وكلمة المرور، اختيار نمط الاتصال، تثبيت البرج (PCI)، وتخصيص خادم DNS.",
            iconName: "wifi.router.fill",
            gradientColors: ["#0F172A", "#334155"]
        ),
        ServiceCatalogItem(
            id: "fast_test",
            category: .speedtest,
            title: "فحص FAST",
            description: "قياس سرعة التحميل الفعلية وزمن الاستجابة عبر خوادم FAST مباشرة داخل التطبيق.",
            iconName: "bolt.fill",
            gradientColors: ["#DC2626", "#EF4444"]
        ),
        ServiceCatalogItem(
            id: "speedtest_ookla",
            category: .speedtest,
            title: "فحص Speedtest",
            description: "قياس سرعة التحميل والرفع والبنق عبر منصة Speedtest العالمية.",
            iconName: "speedometer",
            gradientColors: ["#111827", "#1F2937"]
        ),
        ServiceCatalogItem(
            id: "towers",
            category: .antenna,
            title: "الأبراج القريبة",
            description: "عرض أبراج الاتصالات القريبة لشركات STC وموبايلي وزين والتابعين لها مع قياس نسبة الضغط وتحديد البرج الأنسب.",
            iconName: "dot.radiowaves.left.and.right",
            gradientColors: ["#1D4ED8", "#3B82F6"]
        ),
        ServiceCatalogItem(
            id: "compass",
            category: .antenna,
            title: "بوصلة الانتينا",
            description: "ضبط اتجاه انتينا الميمو بدقة اعتماداً على قراءات جودة الإشارة اللحظية مع منبه صوتي متدرج.",
            iconName: "safari.fill",
            gradientColors: ["#111827", "#4B5563"]
        ),
        ServiceCatalogItem(
            id: "ar_camera",
            category: .antenna,
            title: "كاميرا البرج AR",
            description: "تحديد موقع البرج في الأفق عبر الكاميرا والبوصلة لتسهيل توجيه الانتينا بدقة عالية.",
            iconName: "camera.viewfinder",
            gradientColors: ["#0F172A", "#475569"]
        )
    ]
    
    @Published var favoriteServiceIDs: [String] = ["towers", "bands", "compass", "fast_test"] {
        didSet { UserDefaults.standard.set(favoriteServiceIDs, forKey: "noir_fav_services") }
    }
    
    @Published var serviceUsageCount: [String: Int] = [
        "bands": 24, "towers": 18, "compass": 15, "fast_test": 12
    ] {
        didSet { UserDefaults.standard.set(serviceUsageCount, forKey: "noir_usage_counts") }
    }
    
    @Published var modificationEntries: [ModificationEntry] = [
        ModificationEntry(title: "دمج الترددات (B1+B3+N78)", serviceTargetID: "bands", iconName: "waveform.path.ecg", count: 14),
        ModificationEntry(title: "تعديل منافذ الانتينا (MIMO)", serviceTargetID: "router_3d", iconName: "antenna.radiowaves.left.and.right", count: 6),
        ModificationEntry(title: "تحديث إعدادات الواي فاي", serviceTargetID: "settings", iconName: "wifi", count: 4),
        ModificationEntry(title: "تثبيت السيكتور (PCI Lock)", serviceTargetID: "settings", iconName: "lock.shield.fill", count: 3)
    ] {
        didSet {
            if let encoded = try? JSONEncoder().encode(modificationEntries) {
                UserDefaults.standard.set(encoded, forKey: "noir_mod_entries_v2")
            }
        }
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
        if let savedFavs = UserDefaults.standard.stringArray(forKey: "noir_fav_services") {
            self.favoriteServiceIDs = savedFavs
        }
        if let savedUsage = UserDefaults.standard.dictionary(forKey: "noir_usage_counts") as? [String: Int] {
            self.serviceUsageCount = savedUsage
        }
        if let modData = UserDefaults.standard.data(forKey: "noir_mod_entries_v2"),
           let decodedMods = try? JSONDecoder().decode([ModificationEntry].self, from: modData) {
            self.modificationEntries = decodedMods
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
    
    func recordModification(_ title: String, targetID: String = "settings", icon: String = "slider.horizontal.3") {
        if let idx = modificationEntries.firstIndex(where: { $0.title == title }) {
            modificationEntries[idx].count += 1
        } else {
            modificationEntries.insert(ModificationEntry(title: title, serviceTargetID: targetID, iconName: icon, count: 1), at: 0)
        }
    }
    
    static let defaultRouters: [RouterProfile] = [
        RouterProfile(
            name: "الراوتر الرئيسي",
            model: "5G CPE Pro / Ultra",
            brand: .huawei,
            ipAddress: "192.168.8.1",
            username: "admin",
            password: "",
            hasFactoryMIMO: false,
            factoryPortNote: "وضع المصنع (بدون منافذ خارجية حالياً — قابل للتعديل)",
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
            factoryPortNote: "هوائيات داخلية عالية الكسب (قابل للتعديل)",
            consumedGB: 51.0,
            quotaGB: 300.0,
            connectedDevicesCount: 3,
            isConnected: false
        )
    ]
    
    func applyNewBands(_ newBands: [String]) {
        let sortedNew = newBands.sorted()
        guard !sortedNew.isEmpty else { return }
        if sortedNew != signal.activeBands {
            previousBands = signal.activeBands
            newlyAppliedBands = sortedNew
            signal.activeBands = sortedNew
            activeRouter.activeBands = sortedNew
            recordModification("دمج الترددات (\(sortedNew.joined(separator: "+")))", targetID: "bands", icon: "waveform.path.ecg")
        }
    }
    
    func resetBandsToFactory() {
        let factoryDefault = ["B1", "B3", "B28", "N78"]
        previousBands = []
        newlyAppliedBands = []
        signal.activeBands = factoryDefault
        activeRouter.activeBands = factoryDefault
        recordModification("إعادة ضبط المصنع للترددات", targetID: "bands", icon: "arrow.counterclockwise")
    }
}
