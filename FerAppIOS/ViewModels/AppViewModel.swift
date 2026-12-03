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
        todosLosAnuncios.filter { Self.esParaAudiencia($0, perfil: perfil) }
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
        #if DEBUG
        depurarFiltro()
        #endif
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
        #if DEBUG
        depurarFiltro()
        #endif
    }

    #if DEBUG
    private func depurarFiltro() {
        print("perfil: tipo=\(perfil.tipoUsuario.map(String.init) ?? "nil") nivel=\(perfil.nivelEducativo.map(String.init) ?? "nil") tipoUni=\(perfil.tipoUniversidad.map(String.init) ?? "nil") uni=\(perfil.universidadId.map(String.init) ?? "nil")")
        print("claves del perfil: \(Self.clavesDeAudiencia(perfil).sorted())")
        for anuncio in todosLosAnuncios {
            let visible = Self.esParaAudiencia(anuncio, perfil: perfil)
            print("[\(visible ? "VISIBLE" : "oculto ")] \(anuncio.title) — audiencias: \(anuncio.audiences) segmentos: \(anuncio.segmentos)")
        }
    }
    #endif
    private static func esParaAudiencia(_ anuncio: Announcement, perfil: PerfilUsuario) -> Bool {
        guard perfil.tipoUsuario != nil else { return true }
        let claves = clavesDeAudiencia(perfil)
        if !anuncio.segmentos.isEmpty {
            return anuncio.segmentos.contains { claves.contains(clave($0)) }
        }
        guard !anuncio.audiences.isEmpty else { return true }
        return anuncio.audiences.contains { claves.contains(clave($0)) }
    }
    
    private static func clavesDeAudiencia(_ perfil: PerfilUsuario) -> Set<String> {
        var segmentos: [String] = ["todos", "general"]

        if perfil.tipoUsuario == 2 {
            segmentos.append("aspirantes")
            return Set(segmentos.map(clave))
        }
        segmentos.append("becarios")

        switch perfil.nivelEducativo {
        case 1:
            segmentos.append("becarios_prepa")
        case 2:
            switch (perfil.tipoUniversidad, perfil.universidadId) {
            case (1, _):  segmentos.append("becarios_uni_publica")
            case (2, 1):  segmentos.append("becarios_udem")
            case (2, 2):  segmentos.append("becarios_cetys")
            case (2, 3):  segmentos.append("becarios_tec")
            default:      break
            }
        case 3:
            segmentos.append("becarios_maestria")
        default:
            break
        }
        return Set(segmentos.map(clave))
    }

    private static func clave(_ texto: String) -> String {
        texto.normalizado
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map { palabra -> String in
                var p = String(palabra)
                if p.hasSuffix("ades") { p.removeLast(2) }
                else if p.count > 3, p.hasSuffix("s") { p.removeLast() }
                return p
            }
            .joined(separator: " ")
    }
}
