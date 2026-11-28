import SwiftUI

struct RealRouterPhotoResolver {
    static func photoURL(for brand: RouterBrand, model: String) -> URL? {
        let lower = model.lowercased()
        let urlString: String
        if brand == .zte || lower.contains("zte") || lower.contains("mc888") || lower.contains("mc801") {
            urlString = "https://upload.wikimedia.org/wikipedia/commons/thumb/3/3a/ZTE_5G_CPE_MC801A.png/480px-ZTE_5G_CPE_MC801A.png"
        } else if brand == .nokia || lower.contains("nokia") || lower.contains("fastmile") {
            urlString = "https://upload.wikimedia.org/wikipedia/commons/thumb/8/87/Nokia_FastMile_5G_Gateway.png/480px-Nokia_FastMile_5G_Gateway.png"
        } else if brand == .tplink || lower.contains("tp-link") || lower.contains("deco") {
            urlString = "https://upload.wikimedia.org/wikipedia/commons/thumb/5/5d/TP-Link_Archer_AX50.png/480px-TP-Link_Archer_AX50.png"
        } else {
            // صورة راوتر 5G CPE الأصلي (Huawei / Brovi 5G CPE)
            urlString = "https://upload.wikimedia.org/wikipedia/commons/thumb/6/6b/Huawei_5G_CPE_Pro_2.png/480px-Huawei_5G_CPE_Pro_2.png"
        }
        return URL(string: urlString)
    }
}

struct RouterHardwareBodyGraphic: View {
    let brand: RouterBrand
    let model: String
    var scale: CGFloat = 1.0
    
    var body: some View {
        AsyncImage(url: RealRouterPhotoResolver.photoURL(for: brand, model: model)) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFit()
                    .frame(height: 115 * scale)
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 5)
            case .failure(_):
                Image(systemName: "wifi.router.fill")
                    .font(.system(size: 56 * scale))
                    .foregroundStyle(.black)
            case .empty:
                ProgressView()
                    .tint(.black)
            @unknown default:
                EmptyView()
            }
        }
    }
}

struct Interactive3DRouterImageView: View {
    let brand: RouterBrand
    let model: String
    let isModified: Bool
    let portCount: Int
    
    @State private var yaw: Double = 0
    @State private var pitch: Double = 0
    @State private var lastDrag: CGSize = .zero
    
    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.14))
                .frame(width: 140, height: 22)
                .blur(radius: 7)
                .offset(y: 100)
            
            RouterHardwareBodyGraphic(brand: brand, model: model, scale: 1.65)
                .overlay(alignment: .bottom) {
                    if isModified {
                        HStack(spacing: 8) {
                            ForEach(0..<portCount, id: \.self) { idx in
                                VStack(spacing: 2) {
                                    Circle()
                                        .fill(Color(hex: "#D97706"))
                                        .frame(width: 13, height: 13)
                                        .overlay(Circle().stroke(.white, lineWidth: 1.5))
                                    Text("ANT\(idx + 1)")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundStyle(.black)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.95), in: Capsule())
                        .overlay(Capsule().stroke(Color.black.opacity(0.15), lineWidth: 1))
                        .offset(y: 18)
                    }
                }
                .rotation3DEffect(.degrees(yaw), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
                .rotation3DEffect(.degrees(pitch), axis: (x: 1, y: 0, z: 0), perspective: 0.55)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            yaw = lastDrag.width + Double(value.translation.width) * 0.65
                            pitch = max(-25, min(25, lastDrag.height - Double(value.translation.height) * 0.45))
                        }
                        .onEnded { _ in
                            lastDrag = CGSize(width: yaw, height: pitch)
                        }
                )
        }
    }
}
