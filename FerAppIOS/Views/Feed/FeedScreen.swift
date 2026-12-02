import SwiftUI

struct FeedScreen: View {
    @Environment(AppViewModel.self) private var viewModel
    @State private var path: [FeedRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if viewModel.announcements.isEmpty {
                    EstadoCargaView(
                        estado: viewModel.estadoAnuncios,
                        textoVacio: "Aún no hay anuncios para ti.",
                        onReintentar: { viewModel.reintentarCargaAnuncios() }
                    )
                } else {
                    contenido
                }
            }
            .background(Color.ferBackground.ignoresSafeArea())
            .barraFER(
                onBusqueda: { path.append(.busqueda) },
                onNotificaciones: { path.append(.notificaciones) }
            )
            .navigationDestination(for: FeedRoute.self) { ruta in
                DestinoRuta(ruta: ruta, alAbrirDetalle: { path.append(.detalle(id: $0)) })
            }
        }
        // Si la app se abrió desde un push o un deep link, navega directo al anuncio.
        .onAppear { abrirPendiente() }
        .onChange(of: viewModel.anuncioPendiente) { _, _ in abrirPendiente() }
        .onChange(of: viewModel.todosLosAnuncios.count) { _, _ in abrirPendiente() }
        .onChange(of: viewModel.perfil.onboardingCompleto) { _, _ in abrirPendiente() }
    }

    private var contenido: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Para ti")
                    .font(.title2.bold())
                    .foregroundColor(.ferAzul)
                    .padding(.vertical, 8)

                if let featured = viewModel.featured {
                    FeaturedCard(
                        announcement: featured,
                        onTap: { path.append(.detalle(id: featured.id)) },
                        onSave: { viewModel.toggleSave(id: featured.id) }
                    )
                }

                HStack {
                    Text("Descubre más")
                        .font(.headline.bold())
                        .foregroundColor(.ferOnSurface)
                    Spacer()
                }
                .padding(.top, 8)

                GridAnuncios(
                    anuncios: viewModel.others,
                    onTap: { path.append(.detalle(id: $0.id)) },
                    onSave: { viewModel.toggleSave(id: $0.id) }
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private func abrirPendiente() {
        guard viewModel.perfil.onboardingCompleto,
              let destino = viewModel.anuncioPendiente,
              let id = viewModel.resolverDestino(destino) else { return }
        viewModel.anuncioPendiente = nil
        path.append(.detalle(id: id))
    }
}

#Preview {
    FeedScreen()
        .environment(AppViewModel(perfil: PerfilUsuario()))
}
