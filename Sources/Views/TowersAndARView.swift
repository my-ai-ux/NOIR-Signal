import SwiftUI
import MapKit
import CoreLocation
import AVFoundation

struct CellTowerInfo: Identifiable {
    let id = UUID()
    let name: String
    let operatorName: String
    let tech: String
    let coordinate: CLLocationCoordinate2D
    let distanceMeters: Int
    let loadPercent: Int          // نسبة الازدحام على البرج
    let estimatedSINR: Int
    let bearingDegrees: Double
    
    var isWorthPointing: Bool {
        loadPercent < 65 && estimatedSINR >= 18
    }
    
    var recommendationText: String {
        if loadPercent >= 75 {
            return "مزدحم جداً (\(loadPercent)%) — لا ينصح بتوجيه الانتينا عليه"
        } else if isWorthPointing {
            return "ممتاز ويستاهل التوجيه! (ضغط خفيف \(loadPercent)%)"
        } else {
            return "متوسط — يصلح كخيار بديل (\(loadPercent)%)"
        }
    }
}

class CompassAndAudioManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()
    @Published var heading: Double = 0.0
    @Published var userCoordinate = CLLocationCoordinate2D(latitude: 26.3260, longitude: 43.9750)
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
        // تتسارع النبضات الصوتية كل ما ارتفع الـ SINR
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

struct NearbyTowersRadarView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var tracker = CompassAndAudioManager()
    @Environment(\.dismiss) var dismiss
    @State private var selectedTower: CellTowerInfo?
    @State private var showARCamera = false
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    
    // قائمة الأبراج القريبة مع تحليل الازدحام والجدوى
    var nearbyTowers: [CellTowerInfo] {
        let base = tracker.userCoordinate
        return [
            CellTowerInfo(
                name: "برج STC 5G N78 الرئيسي",
                operatorName: "STC",
                tech: "5G SA/NSA (N78 + B3)",
                coordinate: CLLocationCoordinate2D(latitude: base.latitude + 0.0045, longitude: base.longitude + 0.0032),
                distanceMeters: 540,
                loadPercent: 28,
                estimatedSINR: 25,
                bearingDegrees: 38
            ),
            CellTowerInfo(
                name: "برج STC الحي الشرقي",
                operatorName: "STC",
                tech: "5G + 4G (N78 + B1)",
                coordinate: CLLocationCoordinate2D(latitude: base.latitude - 0.0030, longitude: base.longitude + 0.0050),
                distanceMeters: 620,
                loadPercent: 84,
                estimatedSINR: 14,
                bearingDegrees: 122
            ),
            CellTowerInfo(
                name: "برج موبايلي 5G",
                operatorName: "Mobily",
                tech: "5G N78",
                coordinate: CLLocationCoordinate2D(latitude: base.latitude + 0.0020, longitude: base.longitude - 0.0065),
                distanceMeters: 710,
                loadPercent: 41,
                estimatedSINR: 22,
                bearingDegrees: 288
            ),
            CellTowerInfo(
                name: "برج زين 5G",
                operatorName: "Zain",
                tech: "5G N78 + N41",
                coordinate: CLLocationCoordinate2D(latitude: base.latitude - 0.0055, longitude: base.longitude - 0.0025),
                distanceMeters: 680,
                loadPercent: 35,
                estimatedSINR: 23,
                bearingDegrees: 205
            )
        ]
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
                                VStack(spacing: 2) {
                                    Image(systemName: "antenna.radiowaves.left.and.right")
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                        .padding(10)
                                        .background(tower.isWorthPointing ? Color.green : Color.red)
                                        .clipShape(Circle())
                                        .shadow(radius: 4)
                                    Text("\(tower.distanceMeters)م")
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
                
                // شريط البوصلة المدمج + زر الكاميرا AR فوق الخريطة
                HStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "location.north.fill")
                            .rotationEffect(.degrees(-tracker.heading))
                            .foregroundStyle(appState.selectedTheme.color)
                        Text("البوصلة: \(Int(tracker.heading))°")
                            .font(.subheadline.bold())
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    
                    Spacer()
                    
                    Button {
                        showARCamera = true
                    } label: {
                        Label("كاميرا البرج AR", systemImage: "camera.viewfinder")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(appState.selectedTheme.color.gradient, in: Capsule())
                    }
                }
                .padding()
                
                // بطاقة تحليل البرج المختار (هل يستاهل التوجيه + الازدحام)
                if let tower = selectedTower ?? nearbyTowers.first {
                    VStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tower.name)
                                        .font(.headline)
                                    Text("\(tower.tech) • المسافة \(tower.distanceMeters) متر • زاوية \(Int(tower.bearingDegrees))°")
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
                                Label("توجيه الانتينا بالكاميرا نحو هذا البرج", systemImage: "viewfinder")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(appState.selectedTheme.color)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        .padding()
                        .liquidGlass(cornerRadius: 24, accent: appState.selectedTheme.color)
                        .padding()
                    }
                }
            }
            .navigationTitle("الأبراج القريبة والازدحام")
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
                    accent: appState.selectedTheme.color
                )
            }
        }
    }
}

// شاشة توجيه الكاميرا للبرج (AR) + أيقونة تفعيل/إيقاف الصوت
struct ARTowerCameraView: View {
    let targetTower: CellTowerInfo
    @ObservedObject var tracker: CompassAndAudioManager
    let accent: Color
    @Environment(\.dismiss) var dismiss
    
    var angleDifference: Double {
        let diff = (targetTower.bearingDegrees - tracker.heading + 540).truncatingRemainder(dividingBy: 360) - 180
        return diff
    }
    
    var isAligned: Bool {
        abs(angleDifference) <= 8.0
    }
    
    var body: some View {
        ZStack {
            CameraPreviewView()
                .ignoresSafeArea()
            
            // طبقة التوجيه البصري فوق الكاميرا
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
                    
                    // أيقونة الصوت: تشتغل عند التفعيل وتطفى عند الإلغاء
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
                
                // مؤشر البرج في السماء داخل الكاميرا
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(isAligned ? Color.green : accent, lineWidth: 4)
                            .frame(width: 140, height: 140)
                        
                        VStack(spacing: 4) {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .font(.system(size: 40))
                                .foregroundStyle(isAligned ? .green : .white)
                            Text(targetTower.operatorName)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                        }
                    }
                    .offset(x: CGFloat(max(-130, min(130, angleDifference * 2.5))))
                    .animation(.easeOut(duration: 0.15), value: angleDifference)
                    
                    Text(isAligned
                         ? "ممتاز! الانتينا موجهة على البرج تماماً"
                         : (angleDifference > 0 ? "لف يمين \(Int(abs(angleDifference)))°" : "لف يسار \(Int(abs(angleDifference)))°"))
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(isAligned ? Color.green.opacity(0.85) : Color.black.opacity(0.75), in: Capsule())
                }
                
                Spacer()
                
                // قراءات الإشارة الحية أسفل الكاميرا
                HStack(spacing: 16) {
                    VStack {
                        Text("البرج").font(.caption2).foregroundStyle(.white.opacity(0.7))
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
                        .stroke(appState.selectedTheme.color.opacity(0.25), lineWidth: 16)
                        .frame(width: 220, height: 220)
                    
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 72))
                        .foregroundStyle(appState.selectedTheme.color)
                        .rotationEffect(.degrees(-tracker.heading))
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
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        tracker.currentSINR = appState.signal.sinr
                        tracker.isSoundEnabled.toggle()
                    } label: {
                        Image(systemName: tracker.isSoundEnabled ? "speaker.wave.3.fill" : "speaker.slash.fill")
                            .foregroundStyle(tracker.isSoundEnabled ? appState.selectedTheme.color : .secondary)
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
