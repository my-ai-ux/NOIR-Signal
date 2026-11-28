import Foundation
import SwiftUI

enum RouterBrand: String, CaseIterable, Codable {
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
    case mimo2x2 = "معدل 2x2 MIMO (منفذين)"
    case mimo4x4 = "معدل 4x4 MIMO (4 منافذ)"
}

enum ConnectorType: String, CaseIterable, Codable {
    case sma = "SMA"
    case ts9 = "TS9"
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
    
    // إعدادات التعديل المخصصة للمستخدم
    var isModified: Bool = false
    var modType: AntennaModType = .none
    var connectorType: ConnectorType = .ts9
    var modSupportedBands: String = "4G + 5G (N78 / N41)"
    
    // بيانات الاستهلاك والاتصال
    var consumedGB: Double
    var quotaGB: Double
    var connectedDevicesCount: Int
    var isConnected: Bool
}

struct SignalMetrics {
    var rsrp: Int = -82       // قوة الإشارة dBm
    var sinr: Int = 21        // صفاوة الإشارة dB
    var rsrq: Int = -7        // جودة الإشارة dB
    var rssi: Int = -55       // إجمالي الإشارة
    var cellID: String = "42001-88412"
    var pci: String = "314"
    var operatorName: String = "STC 5G"
    var activeBands: [String] = ["B1", "B3", "B28", "N78"]
    var downloadMbps: Double = 640.5
    var uploadMbps: Double = 85.2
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
    @Published var selectedTheme: ThemeAccent = ThemeAccent.allThemes[0]
    @Published var appearanceMode: AppearanceMode = .dark
    @Published var selectedTab: Int = 0
    
    // سجل التردد السابق + تفعيل التوهج الأزرق على حواف الشاشة
    @Published var previousBands: [String] = []
    @Published var showBandChangedGlow: Bool = false
    
    @Published var routers: [RouterProfile] = [
        RouterProfile(
            name: "راوتر البيت الرئيسي",
            model: "Huawei 5G CPE 5 Ultra (H168-383)",
            brand: .huawei,
            ipAddress: "192.168.8.1",
            username: "admin",
            password: "",
            hasFactoryMIMO: false,
            factoryPortNote: "معدل بوصلات TS9 + صحن ميمو 90cm خارجي",
            isModified: true,
            modType: .mimo4x4,
            connectorType: .ts9,
            consumedGB: 184.6,
            quotaGB: 500.0,
            connectedDevicesCount: 9,
            isConnected: true
        ),
        RouterProfile(
            name: "راوتر ZTE 5G",
            model: "ZTE MC888 5G",
            brand: .zte,
            ipAddress: "192.168.0.1",
            username: "admin",
            password: "",
            hasFactoryMIMO: false,
            factoryPortNote: "هوائيات داخلية (يدعم تعديل TS9 / SMA)",
            consumedGB: 62.3,
            quotaGB: 300.0,
            connectedDevicesCount: 4,
            isConnected: false
        ),
        RouterProfile(
            name: "راوتر Brovi 5G",
            model: "Brovi 5G CPE Pro 5 (H158-381)",
            brand: .huawei,
            ipAddress: "192.168.8.1",
            username: "admin",
            password: "",
            hasFactoryMIMO: false,
            factoryPortNote: "يدعم تعديل 2x2 أو 4x4 MIMO",
            consumedGB: 41.0,
            quotaGB: 200.0,
            connectedDevicesCount: 2,
            isConnected: false
        )
    ]
    
    @Published var activeRouterIndex: Int = 0
    @Published var signal = SignalMetrics()
    @Published var devices: [ConnectedDevice] = [
        ConnectedDevice(name: "iPhone 11", ip: "192.168.8.101", mac: "A4:83:E7:12:44:01", consumedGB: 42.1),
        ConnectedDevice(name: "PlayStation 5", ip: "192.168.8.102", mac: "BC:30:5B:99:11:20", consumedGB: 88.4),
        ConnectedDevice(name: "Samsung 65\" M80H TV", ip: "192.168.8.103", mac: "D0:03:DF:77:21:88", consumedGB: 39.5),
        ConnectedDevice(name: "HP Windows 11 PC", ip: "192.168.8.104", mac: "3C:52:82:40:19:AA", consumedGB: 14.6)
    ]
    
    var activeRouter: RouterProfile {
        get { routers[activeRouterIndex] }
        set { routers[activeRouterIndex] = newValue }
    }
    
    @Published var favoriteServiceIDs: [String] = ["bands", "compass", "towers", "speedtest"]
    @Published var serviceUsageCount: [String: Int] = [
        "bands": 28, "compass": 24, "towers": 19, "speedtest": 15, "devices": 12, "wifi": 8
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
