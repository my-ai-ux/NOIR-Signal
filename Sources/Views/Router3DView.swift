import SwiftUI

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
                .fill(Color.black.opacity(0.12))
                .frame(width: 130, height: 22)
                .blur(radius: 7)
                .offset(y: 95)
            
            RouterHardwareBodyGraphic(brand: brand, model: model, scale: 1.35)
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

// رسم مجسم الراوتر الواقعي حسب الشركة بدون الاعتماد على روابط صور خارجية بطيئة
struct RouterHardwareBodyGraphic: View {
    let brand: RouterBrand
    let model: String
    var scale: CGFloat = 1.0
    
    var isZTEStyle: Bool {
        brand == .zte || model.lowercased().contains("zte") || model.lowercased().contains("mc888")
    }
    
    var isNokiaStyle: Bool {
        brand == .nokia || model.lowercased().contains("nokia")
    }
    
    var body: some View {
        ZStack {
            if isZTEStyle {
                // تصميم ZTE MC888 الأنيق
                RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#FFFFFF"), Color(hex: "#E5E7EB"), Color(hex: "#D1D5DB")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 78 * scale, height: 122 * scale)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20 * scale, style: .continuous)
                            .stroke(Color.black.opacity(0.14), lineWidth: 1.2)
                    )
                    .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
                
                VStack(spacing: 6 * scale) {
                    Text("5G")
                        .font(.system(size: 11 * scale, weight: .black))
                        .foregroundStyle(.black.opacity(0.75))
                    Capsule()
                        .fill(Color(hex: "#16A34A"))
                        .frame(width: 4 * scale, height: 28 * scale)
                    Text("ZTE")
                        .font(.system(size: 8 * scale, weight: .bold))
                        .foregroundStyle(.black.opacity(0.45))
                }
            } else if isNokiaStyle {
                // تصميم Nokia FastMile الأسطواني العريض
                RoundedRectangle(cornerRadius: 28 * scale, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#F9FAFB"), Color(hex: "#E5E7EB"), Color(hex: "#CBD5E1")],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 88 * scale, height: 115 * scale)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28 * scale, style: .continuous)
                            .stroke(Color.black.opacity(0.14), lineWidth: 1.2)
                    )
                    .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
                
                VStack(spacing: 8 * scale) {
                    HStack(spacing: 4 * scale) {
                        Circle().fill(.green).frame(width: 5 * scale, height: 5 * scale)
                        Circle().fill(.green).frame(width: 5 * scale, height: 5 * scale)
                        Circle().fill(.blue).frame(width: 5 * scale, height: 5 * scale)
                    }
                    Text("NOKIA")
                        .font(.system(size: 8 * scale, weight: .heavy))
                        .foregroundStyle(.black.opacity(0.5))
                }
            } else {
                // تصميم Huawei / Brovi 5G CPE الأسطواني الطويل
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#FFFFFF"), Color(hex: "#F3F4F6"), Color(hex: "#D1D5DB")],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 72 * scale, height: 128 * scale)
                    .overlay(
                        Capsule(style: .continuous)
                            .stroke(Color.black.opacity(0.14), lineWidth: 1.2)
                    )
                    .shadow(color: .black.opacity(0.12), radius: 10, y: 6)
                
                VStack(spacing: 8 * scale) {
                    Text("5G")
                        .font(.system(size: 10 * scale, weight: .black))
                        .foregroundStyle(.black.opacity(0.7))
                    Capsule()
                        .fill(Color(hex: "#16A34A"))
                        .frame(width: 3.5 * scale, height: 34 * scale)
                    Circle()
                        .stroke(Color.black.opacity(0.25), lineWidth: 1)
                        .frame(width: 12 * scale, height: 12 * scale)
                }
            }
        }
    }
}
