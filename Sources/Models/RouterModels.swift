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

struct ServiceCatalogItem: Identifiable, Hashable {
    let id: String
    let title: String
    let shortSubtitle: String
    let description: String
    let iconName: String
    let gradientColors: [String]
}

struct RouterProfile: Identifiable, Codable {
    var id = UUID()
    var name: String
    var model: String
    var brand: RouterBrand
    var imageURL: String
    var ipAddress: String
    var username: String
    var password: String
    var hasFactoryMIMO: Bool
    var factoryPortNote: String
    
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

class AppState: ObservableObject {
    @Published var selectedTheme: ThemeAccent = ThemeAccent.allThemes[0] {
        didSet { UserDefaults.standard.set(selectedTheme.id, forKey: "noir_theme_id") }
    }
    // الافتراضي: الخلفية بيضاء والكلام أسود (Light Mode)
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
    
    // قائمة الخدمات الكاملة بصفحات تعريفية وأيقونات مصغرة
    let allServicesCatalog: [ServiceCatalogItem] = [
        ServiceCatalogItem(
            id: "towers",
            title: "الأبراج القريبة مني",
            shortSubtitle: "خريطة الأبراج، الازدحام، وكاميرا AR",
            description: "تتيح لك هذه الخدمة استعراض جميع أبراج الاتصالات القريبة من موقعك لشركات STC وموبايلي وزين والتابعين لها (ياقوت، جوّي، سلام)، مع قياس نسبة الازدحام وتوجيه انتينا الميمو بالكاميرا والبوصلة بدقة.",
            iconName: "dot.radiowaves.left.and.right",
            gradientColors: ["#3B82F6", "#93C5FD"]
        ),
        ServiceCatalogItem(
            id: "bands",
            title: "تغيير ودمج الترددات",
            shortSubtitle: "فحص أفضل تردد ودمج 5G + 4G",
            description: "فحص شامل ومستقر لجميع ترددات الجيل الخامس والرابع المتاحة في منطقتك، مع إمكانية دمج الترددات الأسرع وتثبيتها بأمان مع حفظ التردد السابق للرجوع السريع.",
            iconName: "waveform.path.ecg",
            gradientColors: ["#10B981", "#6EE7B7"]
        ),
        ServiceCatalogItem(
            id: "compass",
            title: "بوصلة توجيه الانتينا",
            shortSubtitle: "قراءات SINR و RSRP حية مع صوت",
            description: "أداة متخصصة لضبط وزنية صحن وأنتينا الميمو فوق السطح من خلال قراءات صفاوة الإشارة اللحظية ومنبّه صوتي يتسارع كلما تحسنت جودة الإشارة.",
            iconName: "safari.fill",
            gradientColors: ["#8B5CF6", "#C4B5FD"]
        ),
        ServiceCatalogItem(
            id: "speedtest",
            title: "فحص السرعة المباشر",
            shortSubtitle: "FAST & Speedtest داخل التطبيق",
            description: "قياس سرعة التحميل والرفع وزمن الاستجابة (Ping) مباشرة عبر محركي FAST من Netflix و Speedtest من Ookla لمقارنة أداء الترددات.",
            iconName: "speedometer",
            gradientColors: ["#F97316", "#FDBA74"]
        ),
        ServiceCatalogItem(
            id: "devices",
            title: "الأجهزة المتصلة",
            shortSubtitle: "عرض المتصلين وحظر المتطفلين",
            description: "مراقبة جميع الأجهزة المتصلة بالراوتر حالياً، معرفة استهلاك كل جهاز بالجيجابايت، وإمكانية حظر أي جهاز غير مصرح له بضغطة زر.",
            iconName: "person.2.badge.gearshape.fill",
            gradientColors: ["#06B6D4", "#67E8F9"]
        ),
        ServiceCatalogItem(
            id: "settings",
            title: "إعدادات الراوتر الكاملة",
            shortSubtitle: "الواي فاي، APN، قفل PCI، و DNS",
            description: "التحكم الكامل في اسم شبكة الواي فاي وكلمة المرور، وضع الشبكة (5G Only)، قفل رقم السيكتور PCI، وإعادة تشغيل الراوتر عن بُعد.",
            iconName: "gearshape.2.fill",
            gradientColors: ["#6366F1", "#A5B4FC"]
        )
    ]
    
    @Published var favoriteServiceIDs: [String] = ["towers", "bands", "compass", "speedtest"] {
        didSet { UserDefaults.standard.set(favoriteServiceIDs, forKey: "noir_fav_services") }
    }
    
    @Published var serviceUsageCount: [String: Int] = [
        "bands": 28, "compass": 24, "towers": 19, "speedtest": 15, "devices": 12, "settings": 8
    ]
    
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
    
    // صور حقيقية للراوترات من الإنترنت
    static let defaultRouters: [RouterProfile] = [
        RouterProfile(
            name: "الراوتر المتصل (تلقائي)",
            model: "5G CPE Pro / Ultra",
            brand: .autoDetect,
            imageURL: "https://consumer.huawei.com/content/dam/huawei-cbg-site/common/mkt/pdp/routers/5g-cpe-pro-2/img/pic-5g-cpe-pro-2.png",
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
            imageURL: "https://www.ztedevices.com/content/dam/zte-devices/global/products/smart-home/zte-5g-cpe-mc888/mc888-kv.png",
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
            imageURL: "https://www.nokia.com/sites/default/files/styles/scale_720_no_crop/public/2021-02/nokia-fastmile-5g-gateway-3-front.png",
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
    
    func recordServiceUsage(_ id: String) {
        serviceUsageCount[id, default: 0] += 1
    }
    
    func applyNewBands(_ newBands: [String]) {
        let sortedNew = newBands.sorted()
        guard !sortedNew.isEmpty, sortedNew != signal.activeBands else { return }
        previousBands = signal.activeBands
        signal.activeBands = sortedNew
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
