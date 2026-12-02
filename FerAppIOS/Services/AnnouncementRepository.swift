//
//  AnnouncementRepository.swift
//  FerAppIOS
//
//  Created by MAC on 02/12/26.
//

import Foundation

struct EstadoAnuncios {
    var anuncios: [Announcement] = []
    var estado: EstadoCarga = .cargando
    var leidas: Set<String> = []
}

protocol AnnouncementRepository: AnyObject {
    var alCambiar: ((EstadoAnuncios) -> Void)? { get set }
    var estadoActual: EstadoAnuncios { get }

    func iniciar()
    func reintentar()
    func refrescar(id: String)
    func alternarLike(id: String)
    func alternarGuardado(id: String)
    func marcarLeida(id: String)
}

final class AlmacenLocalAnuncios {
    private enum Clave {
        static let guardados = "saved_announcement_ids"
        static let likes = "liked_announcement_ids"
        static let likesSincronizados = "synced_liked_announcement_ids"
        static let leidas = "read_announcement_ids"
    }

    private let defaults: UserDefaults
    private(set) var guardados: Set<String>
    private(set) var conLike: Set<String>
    private(set) var likesSincronizados: Set<String>
    private(set) var leidas: Set<String>

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.guardados = Set(defaults.stringArray(forKey: Clave.guardados) ?? [])
        self.conLike = Set(defaults.stringArray(forKey: Clave.likes) ?? [])
        self.likesSincronizados = Set(defaults.stringArray(forKey: Clave.likesSincronizados) ?? [])
        self.leidas = Set(defaults.stringArray(forKey: Clave.leidas) ?? [])
    }

    func setGuardado(_ id: String, _ incluir: Bool) { cambiar(&guardados, Clave.guardados, id, incluir) }
    func setLike(_ id: String, _ incluir: Bool) { cambiar(&conLike, Clave.likes, id, incluir) }
    func setLikeSincronizado(_ id: String, _ incluir: Bool) { cambiar(&likesSincronizados, Clave.likesSincronizados, id, incluir) }
    func setLeida(_ id: String, _ incluir: Bool = true) { cambiar(&leidas, Clave.leidas, id, incluir) }

    private func cambiar(_ conjunto: inout Set<String>, _ clave: String, _ id: String, _ incluir: Bool) {
        if incluir { conjunto.insert(id) } else { conjunto.remove(id) }
        defaults.set(Array(conjunto), forKey: clave)
    }
}

/// Anuncios de prueba (`Announcement.sample`). No toca la red.
final class AnnouncementRepositoryFake: AnnouncementRepository {
    var alCambiar: ((EstadoAnuncios) -> Void)?

    private let base: [Announcement]
    private let almacen: AlmacenLocalAnuncios

    init(base: [Announcement] = Announcement.sample, almacen: AlmacenLocalAnuncios = AlmacenLocalAnuncios()) {
        self.base = base
        self.almacen = almacen
    }

    var estadoActual: EstadoAnuncios {
        let anuncios = base.map { original -> Announcement in
            var anuncio = original
            anuncio.isSaved = almacen.guardados.contains(anuncio.id)
            if almacen.conLike.contains(anuncio.id) {
                anuncio.isLikedByUser = true
                anuncio.likes += 1
            }
            return anuncio
        }
        return EstadoAnuncios(anuncios: anuncios, estado: .listo, leidas: almacen.leidas)
    }

    func iniciar() { alCambiar?(estadoActual) }
    func reintentar() { alCambiar?(estadoActual) }
    func refrescar(id: String) {}

    func alternarLike(id: String) {
        almacen.setLike(id, !almacen.conLike.contains(id))
        alCambiar?(estadoActual)
    }

    func alternarGuardado(id: String) {
        almacen.setGuardado(id, !almacen.guardados.contains(id))
        alCambiar?(estadoActual)
    }

    func marcarLeida(id: String) {
        guard !almacen.leidas.contains(id) else { return }
        almacen.setLeida(id)
        alCambiar?(estadoActual)
    }
}
