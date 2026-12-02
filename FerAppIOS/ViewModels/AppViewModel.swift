import SwiftUI
import Observation

private enum ClaveLocal {
    static let tamanoTexto = "tamano_texto"
    static let modoOscuro = "modo_oscuro"
}

@Observable
final class AppViewModel {
    var perfil: PerfilUsuario

    private(set) var todosLosAnuncios: [Announcement] = []
    private(set) var estadoAnuncios: EstadoCarga = .cargando
    private(set) var leidas: Set<String> = []
    private(set) var tamanoTexto: TamanoTexto
    private(set) var modoOscuro: Bool

    var anuncioPendiente: String?

    @ObservationIgnored private let repositorio: AnnouncementRepository
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var iniciado = false

    init(
        perfil: PerfilUsuario = PerfilUsuario.cargar(),
        repositorio: AnnouncementRepository = AnnouncementRepositoryFake(),
        defaults: UserDefaults = .standard
    ) {
        self.defaults = defaults
        self.perfil = perfil
        self.repositorio = repositorio
        self.tamanoTexto = defaults.string(forKey: ClaveLocal.tamanoTexto)
            .flatMap { TamanoTexto(rawValue: $0) } ?? .normal
        self.modoOscuro = defaults.bool(forKey: ClaveLocal.modoOscuro)

        aplicar(repositorio.estadoActual)
        repositorio.alCambiar = { [weak self] nuevo in
            self?.aplicar(nuevo)
        }
    }

    var announcements: [Announcement] {
        todosLosAnuncios.filter { Self.esParaAudiencia($0, tipoUsuario: perfil.tipoUsuario) }
    }

    var featured: Announcement? {
        announcements.first { $0.isFeatured }
    }

    var others: [Announcement] {
        announcements.filter { $0.id != featured?.id }
    }

    var saved: [Announcement] {
        announcements.filter { $0.isSaved }
    }

    func announcement(id: String) -> Announcement? {
        announcements.first { $0.id == id } ?? todosLosAnuncios.first { $0.id == id }
    }

    func iniciar() {
        guard !iniciado else { return }
        iniciado = true
        repositorio.iniciar()
        TemasFCM.sincronizar(tipoUsuario: perfil.tipoUsuario)
        if let pendiente = EnrutadorAnuncios.pendiente {
            anuncioPendiente = pendiente
            EnrutadorAnuncios.pendiente = nil
        }
    }

    func actualizarPerfil(_ nuevo: PerfilUsuario) {
        let terminoOnboarding = nuevo.onboardingCompleto && !perfil.onboardingCompleto
        perfil = nuevo
        TemasFCM.sincronizar(tipoUsuario: nuevo.tipoUsuario)
        if terminoOnboarding {
            TemasFCM.pedirPermiso()
        }
    }

    func toggleSave(id: String) {
        repositorio.alternarGuardado(id: id)
    }

    func toggleLike(id: String) {
        repositorio.alternarLike(id: id)
    }

    func marcarLeida(id: String) {
        repositorio.marcarLeida(id: id)
    }

    func refrescarAnuncio(id: String) {
        repositorio.refrescar(id: id)
    }

    func reintentarCargaAnuncios() {
        repositorio.reintentar()
    }

    func resolverDestino(_ destino: String) -> String? {
        if destino == DeepLink.destinoReciente {
            return (announcements.first ?? todosLosAnuncios.first)?.id
        }
        if destino.hasPrefix(DeepLink.prefijoTitulo) {
            guard !todosLosAnuncios.isEmpty else { return nil }
            let buscado = String(destino.dropFirst(DeepLink.prefijoTitulo.count))
            let coincidencia = todosLosAnuncios.first {
                $0.title.caseInsensitiveCompare(buscado) == .orderedSame
            } ?? announcements.first ?? todosLosAnuncios.first
            return coincidencia?.id
        }
        return destino
    }

    func cambiarTamanoTexto(_ tamano: TamanoTexto) {
        tamanoTexto = tamano
        defaults.set(tamano.rawValue, forKey: ClaveLocal.tamanoTexto)
    }

    func cambiarModoOscuro(_ activado: Bool) {
        modoOscuro = activado
        defaults.set(activado, forKey: ClaveLocal.modoOscuro)
    }

    func enviarReporte(categoria: String, descripcion: String, contacto: String) async -> ResultadoReporte {
        let tipo: String
        switch perfil.tipoUsuario {
        case 1: tipo = "BECARIO"
        case 2: tipo = "ASPIRANTE"
        default: tipo = "SIN_DEFINIR"
        }
        return await ReportesFirestore.enviar(
            categoria: categoria,
            descripcion: descripcion,
            contacto: contacto,
            tipoUsuario: tipo
        )
    }

    private func aplicar(_ estado: EstadoAnuncios) {
        todosLosAnuncios = estado.anuncios
        estadoAnuncios = estado.estado
        leidas = estado.leidas
    }

    private static func esParaAudiencia(_ anuncio: Announcement, tipoUsuario: Int?) -> Bool {
        guard let tipoUsuario, !anuncio.audiences.isEmpty else { return true }
        let buscada = tipoUsuario == 1 ? "becario" : "aspirante"
        return anuncio.audiences.contains { audiencia in
            var a = audiencia.normalizado
            if a.hasSuffix("s") { a.removeLast() }   // "Becarios" -> "becario", "Todos" -> "todo"
            return a == buscada || a == "todo" || a == "general"
        }
    }
}
