import SwiftUI

struct Router3DInspectorView: View {
    @EnvironmentObject var appState: AppState
    @Binding var router: RouterProfile
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // عارض صورة الراوتر الحقيقية من الإنترنت مع تدوير 3D تفاعلي 360°
                    ZStack(alignment: .bottomTrailing) {
                        Interactive3DRouterImageView(
                            imageURL: router.imageURL,
                            isModified: router.isModified || router.hasFactoryMIMO,
                            portCount: (router.modType == .mimo4x4) ? 4 : 2,
                            accent: appState.selectedTheme.color
                        )
                        .frame(height: 310)
                        .frame(maxWidth: .infinity)
                        .liquidGlass(cornerRadius: 24, accent: appState.selectedTheme.color)
                        
                        Label("اسحب لتحريك الراوتر 3D", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .padding(12)
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: (router.hasFactoryMIMO || router.isModified) ? "antenna.radiowaves.left.and.right" : "exclamationmark.triangle.fill")
                                .font(.title2)
                                .foregroundStyle((router.hasFactoryMIMO || router.isModified) ? .green : .orange)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("حالة دعم انتينا MIMO")
                                    .font(.headline)
                                Text(router.isModified ? "معدل — \(router.modType.rawValue)" : (router.hasFactoryMIMO ? "مدعوم من المصنع" : "غير مدعوم من المصنع"))
                                    .font(.subheadline.bold())
                                    .foregroundStyle((router.hasFactoryMIMO || router.isModified) ? .green : .orange)
                            }
                            Spacer()
                        }
                        
                        Text(router.factoryPortNote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .liquidGlass(cornerRadius: 20, accent: appState.selectedTheme.color)
                    
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle(isOn: $router.isModified.animation()) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("تعديل الراوتر (مركب منافذ انتينا)")
                                    .font(.headline)
                                Text("فعّل هذا الخيار لإظهار المنافذ الذهبية على مجسم الراوتر وتفعيل فحص الميمو")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(appState.selectedTheme.color)
                        
                        if router.isModified {
                            Divider()
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("عدد منافذ التعديل (MIMO)")
                                    .font(.subheadline.bold())
                                Picker("نوع التعديل", selection: $router.modType) {
                                    Text("2x2 MIMO (منفذين)").tag(AntennaModType.mimo2x2)
                                    Text("4x4 MIMO (4 منافذ)").tag(AntennaModType.mimo4x4)
                                }
                                .pickerStyle(.segmented)
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("نوع الوصلات المركبة")
                                    .font(.subheadline.bold())
                                Picker("نوع الوصلة", selection: $router.connectorType) {
                                    ForEach(ConnectorType.allCases, id: \.self) { type in
                                        Text(type.rawValue).tag(type)
                                    }
                                }
                                .pickerStyle(.segmented)
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("الترددات المربوطة بالانتينا")
                                    .font(.subheadline.bold())
                                TextField("مثال: 4G + 5G N78", text: $router.modSupportedBands)
                                    .textFieldStyle(.roundedBorder)
                            }
                        }
                    }
                    .padding()
                    .liquidGlass(cornerRadius: 20, accent: appState.selectedTheme.color)
                }
                .padding()
            }
            .navigationTitle(router.model)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("تم") { dismiss() }
                        .bold()
                }
            }
        }
    }
}

// عارض صور الراوتر الحقيقية من الإنترنت مع تحريك ثلاثي الأبعاد تفاعلي (3D Gyro/Drag)
struct Interactive3DRouterImageView: View {
    let imageURL: String
    let isModified: Bool
    let portCount: Int
    let accent: Color
    
    @State private var yaw: Double = 0
    @State private var pitch: Double = 0
    @State private var lastDrag: CGSize = .zero
    
    var body: some View {
        ZStack {
            // ظل أرضي ثلاثي الأبعاد تحت الراوتر
            Ellipse()
                .fill(accent.opacity(0.18))
                .frame(width: 150, height: 26)
                .blur(radius: 8)
                .offset(y: 105)
            
            AsyncImage(url: URL(string: imageURL)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFit()
                        .frame(height: 210)
                        .shadow(color: .black.opacity(0.22), radius: 16, x: CGFloat(yaw * 0.3), y: 14)
                case .failure(_):
                    Image(systemName: "wifi.router.fill")
                        .font(.system(size: 110))
                        .foregroundStyle(accent.gradient)
                case .empty:
                    ProgressView()
                        .tint(accent)
                @unknown default:
                    EmptyView()
                }
            }
            .overlay(alignment: .bottom) {
                // إظهار منافذ الانتينا الذهبية عند التعديل
                if isModified {
                    HStack(spacing: 10) {
                        ForEach(0..<portCount, id: \.self) { idx in
                            VStack(spacing: 2) {
                                Circle()
                                    .fill(Color(hex: "#EAB308"))
                                    .frame(width: 14, height: 14)
                                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
                                Text("ANT\(idx + 1)")
                                    .font(.system(size: 8, weight: .bold))
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
                    .offset(y: 16)
                }
            }
            .rotation3DEffect(.degrees(yaw), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
            .rotation3DEffect(.degrees(pitch), axis: (x: 1, y: 0, z: 0), perspective: 0.55)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        yaw = lastDrag.width + Double(value.translation.width) * 0.6
                        pitch = max(-25, min(25, lastDrag.height - Double(value.translation.height) * 0.4))
                    }
                    .onEnded { _ in
                        lastDrag = CGSize(width: yaw, height: pitch)
                    }
            )
        }
    }
}
