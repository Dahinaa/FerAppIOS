import SwiftUI
import FirebaseCore

@main
struct FerAppIOSApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var viewModel: AppViewModel

    init() {
        // Firebase debe estar configurado antes de crear el repositorio de Firestore.
        FirebaseApp.configure()
        _viewModel = State(initialValue: AppViewModel(repositorio: AnnouncementRepositoryFirestore()))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(viewModel)
                .modifier(TamanoTextoModifier(tamano: viewModel.tamanoTexto))
                .preferredColorScheme(viewModel.modoOscuro ? .dark : .light)
                .task { viewModel.iniciar() }
                .onOpenURL { url in
                    if let id = DeepLink.id(en: url) {
                        viewModel.anuncioPendiente = id
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: EnrutadorAnuncios.notificacion)) { aviso in
                    if let destino = aviso.userInfo?["destino"] as? String {
                        viewModel.anuncioPendiente = destino
                    }
                }
        }
    }
}
