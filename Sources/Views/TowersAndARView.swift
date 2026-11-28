import SwiftUI
import MapKit
import CoreLocation
import AVFoundation

struct CarrierSignalSummary: Identifiable {
    let id = UUID()
    let group: SaudiCarrierGroup
    let rsrp: Int
    let sinr: Int
    let loadPercent: Int
    let barsCount: Int      // من 1 إلى 4 شرطات لأيقونة الأبراج
    let isBestInArea: Bool
}

struct CellTowerInfo: Identifiable {
    let id = UUID()
    let name: String
    let carrierGroup: SaudiCarrierGroup
    let subCarrierNote: String
    let tech: String
    let coordinate: CLLocationCoordinate2D
    let distanceMeters: Int
    let loadPercent: Int
    let estimatedSINR: Int
    let bearingDegrees: Double
    
    var isWorthPointing: Bool {
        loadPercent < 65 && estimatedSINR >= 18
    }
    
    var recommendationText: String {
        if loadPercent >= 75 {
            return "مزدحم (\(loadPercent)%) — ما يستاهل توجه عليه"
        } else if isWorthPointing {
            return "الزين في موقعك! (ضغط خفيف \(loadPercent)%)"
        } else {
            return "متوسط — يصلح كخيار بديل (\(loadPercent)%)"
        }
    }
}

class CompassAndAudioManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    @Published var heading: Double = 0.0
    @Published var userCoordinate = CLLocationCoordinate2D(latitude: 25.8694, longitude: 43.4973)
    @Published var isSoundEnabled: Bool = false {
        didSet {
            if isSoundEnabled { startBeepLoop() } else { stopBeepLoop() }
        }
    }
    
    private var beepTimer: Timer?
    var currentSINR: Int = 21
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        locationManager.startUpdatingHeading()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        DispatchQueue.main.async {
            self.heading = newHeading.magneticHeading
        }
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let loc = locations.last {
            DispatchQueue.main.async {
                self.userCoordinate = loc.coordinate
            }
        }
    }
    
    func startBeepLoop() {
        stopBeepLoop()
        let interval = max(0.18, 1.2 - (Double(max(0, min(currentSINR, 30))) * 0.033))
        beepTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self, self.isSoundEnabled else { return }
            AudioServicesPlaySystemSound(1103)
        }
    }
    
    func stopBeepLoop() {
        beepTimer?.invalidate()
        beepTimer = nil
    }
    
    deinit {
        stopBeepLoop()
    }
}

// أيقونة شرطات الأبراج الديناميكية لكل شركة اتصالات
struct SignalBarsIcon: View {
    let bars: Int
    let color: Color
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 2.5) {
            ForEach(1...4, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(index <= bars ? color : Color.secondary.opacity(0.25))
                    .frame(width: 4, height: CGFloat(index * 4 + 3))
            }
        }
    }
}

struct NearbyTowersRadarView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var tracker = CompassAndAudioManager()
    @Environment(\.dismiss) var dismiss
    @State private var selectedFilter: SaudiCarrierGroup? = nil
    @State private var selectedTower: CellTowerInfo?
    @State private var showARCamera = false
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    
    // تقييم الشركات الثلاث والتابعين لها + أيقونة الأبراج لكل شركة
    let carrierSummaries: [CarrierSignalSummary] = [
        CarrierSignalSummary(group: .zain, rsrp: -76, sinr: 25, loadPercent: 26, barsCount: 4, isBestInArea: true),
        CarrierSignalSummary(group: .stc, rsrp: -81, sinr: 21, loadPercent: 44, barsCount: 3, isBestInArea: false),
        CarrierSignalSummary(group: .mobily, rsrp: -89, sinr: 15, loadPercent: 68, barsCount: 2, isBestInArea: false)
    ]
    
    var nearbyTowers: [CellTowerInfo] {
        let base = tracker.userCoordinate
        let all = [
            CellTowerInfo(
                name: "برج زين / ياقوت 5G N78",
                carrierGroup: .zain,
                subCarrierNote: "يشمل: زين + ياقوت (Yaqoot)",
                tech: "5G N78 + B3 + B1",
                coordinate: CLLocationCoordinate2D(latitude: base.latitude + 0.0042, longitude: base.longitude + 0.0031),
                distanceMeters: 490,
                loadPercent: 26,
                estimatedSINR: 25,
                bearingDegrees: 38
            ),
            CellTowerInfo(
                name: "برج STC / جوّي 5G N78",
                carrierGroup: .stc,
                subCarrierNote: "يشمل: STC + جوّي + فيرجن + ليبارا",
                tech: "5G SA/NSA (N78 + B3)",
                coordinate: CLLocationCoordinate2D(latitude: base.latitude - 0.0032, longitude: base.longitude + 0.0048),
                distanceMeters: 610,
                loadPercent: 44,
                estimatedSINR: 21,
                bearingDegrees: 122
            ),
            CellTowerInfo(
                name: "برج موبايلي / سلام 5G",
                carrierGroup: .mobily,
                subCarrierNote: "يشمل: موبايلي + سلام + ريد بُل",
                tech: "5G N78",
                coordinate: CLLocationCoordinate2D(latitude: base.latitude + 0.0021, longitude: base.longitude - 0.0062),
                distanceMeters: 740,
                loadPercent: 68,
                estimatedSINR: 15,
                bearingDegrees: 288
            )
        ]
        if let filter = selectedFilter {
            return all.filter { $0.carrierGroup == filter }
        }
        return all
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Map(position: $cameraPosition) {
                    UserAnnotation()
                    ForEach(nearbyTowers) { tower in
                        Annotation(tower.name, coordinate: tower.coordinate) {
                            Button {
                                selectedTower = tower
                            } label: {
                                VStack(spacing: 3) {
                                    Image(systemName: "antenna.radiowaves.left.and.right")
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                        .padding(10)
                                        .background(tower.carrierGroup.brandColor)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(.white, lineWidth: 2))
                                        .shadow(radius: 4)
                                    Text("\(tower.carrierGroup.rawValue) • \(tower.distanceMeters)م")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(.ultraThinMaterial)
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    }
                }
                .ignoresSafeArea(edges: .bottom)
                
                VStack(spacing: 10) {
                    // شريط البوصلة + زر الكاميرا AR
                    HStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "location.north.fill")
                                .rotationEffect(.degrees(-tracker.heading))
                                .foregroundStyle(appState.currentCarrierColor)
                            Text("البوصلة: \(Int(tracker.heading))°")
                                .font(.caption.bold())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                        
                        Spacer()
                        
                        Button {
                            showARCamera = true
                        } label: {
                            Label("كاميرا البرج AR", systemImage: "camera.viewfinder")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(appState.currentCarrierColor.gradient, in: Capsule())
                        }
                    }
                    
                    // بطاقات الشركات الثلاث + التابعين + أيقونة الأبراج + وش الزين
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(carrierSummaries) { summary in
                                let isCurrentConnected = appState.signal.carrierInfo.group == summary.group
                                Button {
                                    selectedFilter = (selectedFilter == summary.group) ? nil : summary.group
                                    if let match = nearbyTowers.first(where: { $0.carrierGroup == summary.group }) {
                                        selectedTower = match
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Text(summary.group.rawValue)
                                                .font(.subheadline.bold())
                                                .foregroundStyle(summary.group.brandColor)
                                            Spacer()
                                            // أيقونة الأبراج حسب قوة كل شبكة
                                            SignalBarsIcon(bars: summary.barsCount, color: summary.group.brandColor)
                                        }
                                        
                                        // التابعين تحت كل شركة
                                        Text("التابعين: \(summary.group.subBrands.joined(separator: "، "))")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                        
                                        HStack(spacing: 6) {
                                            if summary.isBestInArea {
                                                Text("★ الزين في موقعك")
                                                    .font(.caption2.bold())
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(.green.opacity(0.2))
                                                    .foregroundStyle(.green)
                                                    .clipShape(Capsule())
                                            }
                                            if isCurrentConnected {
                                                Text("شابك عليه")
                                                    .font(.caption2.bold())
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(summary.group.brandColor.opacity(0.22))
                                                    .foregroundStyle(summary.group.brandColor)
                                                    .clipShape(Capsule())
                                            }
                                        }
                                    }
                                    .padding(10)
                                    .frame(width: 215)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(isCurrentConnected ? summary.group.brandColor : Color.white.opacity(0.2), lineWidth: isCurrentConnected ? 2 : 1)
                                    )
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
                
                // بطاقة تفاصيل البرج المختار أسفل الخريطة
                if let tower = selectedTower ?? nearbyTowers.first {
                    VStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tower.name)
                                        .font(.headline)
                                        .foregroundStyle(tower.carrierGroup.brandColor)
                                    Text(tower.subCarrierNote)
                                        .font(.caption2.bold())
                                        .foregroundStyle(.secondary)
                                    Text("\(tower.tech) • المسافة \(tower.distanceMeters)م • زاوية \(Int(tower.bearingDegrees))°")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("الازدحام \(tower.loadPercent)%")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background((tower.isWorthPointing ? Color.green : Color.red).opacity(0.2))
                                    .foregroundStyle(tower.isWorthPointing ? .green : .red)
                                    .clipShape(Capsule())
                            }
                            
                            HStack {
                                Image(systemName: tower.isWorthPointing ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .foregroundStyle(tower.isWorthPointing ? .green : .orange)
                                Text(tower.recommendationText)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(tower.isWorthPointing ? .green : .orange)
                            }
                            
                            Button {
                                selectedTower = tower
                                showARCamera = true
                            } label: {
                                Label("افتح الكاميرا لتحديد مكان البرج AR", systemImage: "viewfinder")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(tower.carrierGroup.brandColor)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding()
                        .liquidGlass(cornerRadius: 24, accent: tower.carrierGroup.brandColor)
                        .padding()
                    }
                }
            }
            .navigationTitle("الأبراج والشبكات")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $showARCamera) {
                ARTowerCameraView(
                    targetTower: selectedTower ?? nearbyTowers[0],
                    tracker: tracker,
                    accent: (selectedTower ?? nearbyTowers[0]).carrierGroup.brandColor
                )
            }
        }
    }
}

struct ARTowerCameraView: View {
    let targetTower: CellTowerInfo
    @ObservedObject var tracker: CompassAndAudioManager
    let accent: Color
    @Environment(\.dismiss) var dismiss
    
    var angleDifference: Double {
        (targetTower.bearingDegrees - tracker.heading + 540).truncatingRemainder(dividingBy: 360) - 180
    }
    
    var isAligned: Bool {
        abs(angleDifference) <= 8.0
    }
    
    var body: some View {
        ZStack {
            CameraPreviewView()
                .ignoresSafeArea()
            
            VStack {
                HStack {
                    Button {
                        tracker.isSoundEnabled = false
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(.black.opacity(0.5), in: Circle())
                    }
                    
                    Spacer()
                    
                    Button {
                        tracker.isSoundEnabled.toggle()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: tracker.isSoundEnabled ? "speaker.wave.3.fill" : "speaker.slash.fill")
                            Text(tracker.isSoundEnabled ? "الصوت مفعل" : "صامت")
                                .font(.caption.bold())
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(tracker.isSoundEnabled ? accent : Color.black.opacity(0.6), in: Capsule())
                    }
                }
                .padding()
                
                Spacer()
                
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(isAligned ? Color.green : accent, lineWidth: 4)
                            .frame(width: 150, height: 150)
                        
                        VStack(spacing: 4) {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .font(.system(size: 42))
                                .foregroundStyle(isAligned ? .green : .white)
                            Text(targetTower.carrierGroup.rawValue)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                            Text(targetTower.subCarrierNote)
                                .font(.system(size: 9))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                    .offset(x: CGFloat(max(-130, min(130, angleDifference * 2.5))))
                    .animation(.easeOut(duration: 0.15), value: angleDifference)
                    
                    Text(isAligned
                         ? "ممتاز! موجه على البرج تماماً"
                         : (angleDifference > 0 ? "لف يمين \(Int(abs(angleDifference)))°" : "لف يسار \(Int(abs(angleDifference)))°"))
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(isAligned ? Color.green.opacity(0.85) : Color.black.opacity(0.75), in: Capsule())
                }
                
                Spacer()
                
                HStack(spacing: 16) {
                    VStack {
                        Text("المسافة").font(.caption2).foregroundStyle(.white.opacity(0.7))
                        Text("\(targetTower.distanceMeters)م").font(.headline.bold()).foregroundStyle(.white)
                    }
                    Divider().frame(height: 28).background(.white.opacity(0.4))
                    VStack {
                        Text("الازدحام").font(.caption2).foregroundStyle(.white.opacity(0.7))
                        Text("\(targetTower.loadPercent)%").font(.headline.bold()).foregroundStyle(targetTower.isWorthPointing ? .green : .orange)
                    }
                    Divider().frame(height: 28).background(.white.opacity(0.4))
                    VStack {
                        Text("SINR المتوقع").font(.caption2).foregroundStyle(.white.opacity(0.7))
                        Text("\(targetTower.estimatedSINR) dB").font(.headline.bold()).foregroundStyle(.cyan)
                    }
                }
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                .padding()
            }
        }
        .onDisappear {
            tracker.isSoundEnabled = false
        }
    }
}

struct CameraPreviewView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: UIScreen.main.bounds)
        let session = AVCaptureSession()
        session.sessionPreset = .high
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
            let previewLayer = AVCaptureVideoPreviewLayer(session: session)
            previewLayer.videoGravity = .resizeAspectFill
            previewLayer.frame = view.bounds
            view.layer.addSublayer(previewLayer)
            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
            }
        }
        return view
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}

struct AntennaCompassView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var tracker = CompassAndAudioManager()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("وجّه انتينا الميمو نحو السهم")
                    .font(.headline)
                
                ZStack {
                    Circle()
                        .stroke(appState.currentCarrierColor.opacity(0.25), lineWidth: 16)
                        .frame(width: 220, height: 220)
                    
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(appState.currentCarrierColor)
                        .rotationEffect(.degrees(-tracker.heading))
                }
                
                HStack(spacing: 16) {
                    MetricBox(label: "SINR", value: "\(appState.signal.sinr) dB", color: .green)
                    MetricBox(label: "RSRP", value: "\(appState.signal.rsrp) dBm", color: appState.currentCarrierColor)
                    MetricBox(label: "RSRQ", value: "\(appState.signal.rsrq) dB", color: .orange)
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding(.top, 30)
            .navigationTitle("بوصلة انتينا MIMO")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        tracker.currentSINR = appState.signal.sinr
                        tracker.isSoundEnabled.toggle()
                    } label: {
                        Image(systemName: tracker.isSoundEnabled ? "speaker.wave.3.fill" : "speaker.slash.fill")
                            .foregroundStyle(tracker.isSoundEnabled ? appState.currentCarrierColor : .secondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("تم") {
                        tracker.isSoundEnabled = false
                        dismiss()
                    }
                }
            }
        }
    }
}
