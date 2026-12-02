import SwiftUI

struct AnnouncementImage: View {
    var name: String? = nil
    var url: String? = nil
    let placeholderColor: Color

    var body: some View {
        Color.clear
            .overlay { contenido }
            .clipped()
    }

    @ViewBuilder
    private var contenido: some View {
        if let name, UIImage(named: name) != nil {
            Image(name)
                .resizable()
                .scaledToFill()
        } else if let url, let direccion = URL(string: url) {
            AsyncImage(url: direccion) { fase in
                switch fase {
                case .success(let imagen):
                    imagen
                        .resizable()
                        .scaledToFill()
                case .failure:
                    Color(hex: 0x8A8FA3)
                default:
                    placeholderColor.opacity(0.5)
                }
            }
        } else {
            ZStack {
                placeholderColor
                Text("FOTO")
                    .font(.system(size: 11))
                    .tracking(1.5)
                    .foregroundColor(.white.opacity(0.85))
            }
        }
    }
}
