import SwiftUI
import SceneKit

struct Router3DInspectorView: View {
    @EnvironmentObject var appState: AppState
    @Binding var router: RouterProfile
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // مشهد 3D تفاعلي 360 درجة
                    ZStack(alignment: .bottomTrailing) {
                        RouterSceneKitContainer(router: router, accentHex: appState.selectedTheme.hex)
                            .frame(height: 320)
                            .background(.ultraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .stroke(appState.selectedTheme.color.opacity(0.4), lineWidth: 1)
                            )
                        
                        Label("اسحب للتدوير 360°", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                            .padding(12)
                    }
                    
                    // بطاقة فحص دعم انتينا الميمو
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
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    
                    // قسم تعديل الراوتر وتركيب منافذ انتينا
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle(isOn: $router.isModified.animation()) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("تعديل الراوتر (مركب منافذ انتينا)")
                                    .font(.headline)
                                Text("فعّل هذا الخيار لإظهار المنافذ على المجسم 3D وتفعيل فحص الميمو")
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
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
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

struct RouterSceneKitContainer: UIViewRepresentable {
    let router: RouterProfile
    let accentHex: String
    
    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.allowsCameraControl = true
        scnView.autoenablesDefaultLighting = true
        scnView.backgroundColor = .clear
        scnView.scene = buildRouterScene()
        return scnView
    }
    
    func updateUIView(_ uiView: SCNView, context: Context) {
        uiView.scene = buildRouterScene()
    }
    
    private func buildRouterScene() -> SCNScene {
        let scene = SCNScene()
        let bodyNode = SCNNode()
        
        // جسم الراوتر حسب الشركة
        let geometry: SCNGeometry
        switch router.brand {
        case .huawei:
            let cylinder = SCNCylinder(radius: 0.75, height: 2.3)
            cylinder.radialSegmentCount = 48
            geometry = cylinder
        case .zte:
            let box = SCNBox(width: 1.4, height: 2.1, length: 0.65, chamferRadius: 0.18)
            geometry = box
        default:
            let box = SCNBox(width: 1.5, height: 2.0, length: 0.8, chamferRadius: 0.22)
            geometry = box
        }
        
        let bodyMaterial = SCNMaterial()
        bodyMaterial.diffuse.contents = UIColor(white: 0.94, alpha: 1.0)
        bodyMaterial.roughness.contents = 0.25
        bodyMaterial.metalness.contents = 0.1
        geometry.materials = [bodyMaterial]
        bodyNode.geometry = geometry
        
        // شريط إضاءة LED أمامي بلون الثيم المختار
        let ledBox = SCNBox(width: 0.08, height: 0.65, length: 0.05, chamferRadius: 0.02)
        let ledMat = SCNMaterial()
        ledMat.diffuse.contents = UIColor(Color(hex: accentHex))
        ledMat.emission.contents = UIColor(Color(hex: accentHex))
        ledBox.materials = [ledMat]
        let ledNode = SCNNode(geometry: ledBox)
        ledNode.position = SCNVector3(0, 0.2, 0.74)
        bodyNode.addChildNode(ledNode)
        
        // إضافة منافذ الانتينا الذهبية في الخلف عند تفعيل التعديل أو الدعم المصنعي
        if router.isModified || router.hasFactoryMIMO {
            let portCount = (router.modType == .mimo4x4) ? 4 : 2
            let goldMat = SCNMaterial()
            goldMat.diffuse.contents = UIColor(red: 0.85, green: 0.68, blue: 0.2, alpha: 1.0)
            goldMat.metalness.contents = 0.9
            goldMat.roughness.contents = 0.2
            
            for i in 0..<portCount {
                let portCyl = SCNCylinder(radius: 0.07, height: 0.25)
                portCyl.materials = [goldMat]
                let portNode = SCNNode(geometry: portCyl)
                portNode.eulerAngles.x = .pi / 2
                let yOffset = Float(i) * 0.32 - Float(portCount - 1) * 0.16
                portNode.position = SCNVector3(0, yOffset, -0.78)
                bodyNode.addChildNode(portNode)
            }
        }
        
        // تدوير مبدئي لإظهار الزاوية الثلاثية الأبعاد
        bodyNode.eulerAngles = SCNVector3(0.15, -0.55, 0)
        scene.rootNode.addChildNode(bodyNode)
        return scene
    }
}
