//
//  AnnouncementRepositoryFirestore.swift
//  FerAppIOS
//
//  Created by MAC on 02/12/26.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore
import os

final class AnnouncementRepositoryFirestore: AnnouncementRepository {
    var alCambiar: ((EstadoAnuncios) -> Void)?
    private(set) var estadoActual: EstadoAnuncios

    private static let coleccion = "anuncios"

    private let firestore: Firestore
    private let auth: Auth
    private let almacen: AlmacenLocalAnuncios
    private let log = Logger(subsystem: "FER", category: "anuncios")

    private var registro: ListenerRegistration?
    private var reloj: Timer?

    private var documentos: [DocumentSnapshot] = []
    private var remotos: [Announcement] = []
    private var likesEnVuelo = Set<String>()
    private var likesBaseServidor: [String: Int] = [:]

    init(
        firestore: Firestore = Firestore.firestore(),
        auth: Auth = Auth.auth(),
        almacen: AlmacenLocalAnuncios = AlmacenLocalAnuncios()
    ) {
        self.firestore = firestore
        self.auth = auth
        self.almacen = almacen
        self.estadoActual = EstadoAnuncios(anuncios: [], estado: .cargando, leidas: almacen.leidas)
    }

    func iniciar() {
        guard reloj == nil else { return }
        reloj = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.reconstruir() }
        }
        asegurarSesionYEscuchar()
    }

    func reintentar() {
        asegurarSesionYEscuchar()
    }

    func refrescar(id: String) {
        firestore.collection(Self.coleccion).document(id)
            .getDocument(source: .server) { [weak self] doc, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let error {
                        self.log.warning("No se pudo refrescar el anuncio \(id): \(error.localizedDescription)")
                        return
                    }
                    guard let doc, doc.exists else { return }
                    self.documentos = self.documentos.map { $0.documentID == doc.documentID ? doc : $0 }
                    self.reconstruir()
                }
            }
    }

    func alternarLike(id: String) {
        let leGustaAhora = !almacen.conLike.contains(id)
        almacen.setLike(id, leGustaAhora)
        publicar()

        let sincronizadoEnServidor = almacen.likesSincronizados.contains(id)
        if leGustaAhora == sincronizadoEnServidor { return }

        let delta = leGustaAhora ? 1 : -1
        likesEnVuelo.insert(id)
        firestore.collection(Self.coleccion).document(id)
            .updateData(["likes": FieldValue.increment(Int64(delta))]) { [weak self] error in
                Task { @MainActor in
                    guard let self else { return }
                    self.likesEnVuelo.remove(id)
                    if let error {
                        self.log.warning("No se pudo sincronizar el like de \(id); se conserva localmente: \(error.localizedDescription)")
                    } else {
                        self.likesBaseServidor[id] = max(0, (self.likesBaseServidor[id] ?? 0) + delta)
                        self.almacen.setLikeSincronizado(id, leGustaAhora)
                    }
                    self.reconstruir()
                }
            }
    }

    func alternarGuardado(id: String) {
        almacen.setGuardado(id, !almacen.guardados.contains(id))
        publicar()
    }

    func marcarLeida(id: String) {
        guard !almacen.leidas.contains(id) else { return }
        almacen.setLeida(id)
        publicar()
    }

    private func asegurarSesionYEscuchar() {
        cambiarEstado(.cargando)
        if let usuario = auth.currentUser {
            log.debug("Sesión ya existente, uid=\(usuario.uid)")
            escuchar()
            return
        }
        auth.signInAnonymously { [weak self] _, error in
            Task { @MainActor in
                guard let self else { return }
                if let error {
                    self.log.warning("No se pudo iniciar sesión anónima (¿está activada en Firebase Auth?): \(error.localizedDescription)")
                }
                self.escuchar()
            }
        }
    }

    private func escuchar() {
        registro?.remove()
        registro = firestore.collection(Self.coleccion)
            .whereField("estado", isEqualTo: "publicado")
            .addSnapshotListener { [weak self] instantanea, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let error {
                        self.log.error("Error leyendo '\(Self.coleccion)': \(error.localizedDescription)")
                        self.cambiarEstado(.error("No se pudieron cargar los anuncios."))
                        return
                    }
                    guard let instantanea else { return }
                    self.documentos = instantanea.documents
                    self.reconstruir()
                    self.cambiarEstado(.listo)
                }
            }
    }

    private func deltaLikeLocal(_ id: String) -> Int {
        (almacen.conLike.contains(id) ? 1 : 0) - (almacen.likesSincronizados.contains(id) ? 1 : 0)
    }

    private func reconstruir() {
        let ahora = Date()
        remotos = documentos
            .compactMap { doc -> Announcement? in
                guard var anuncio = Announcement.desde(documento: doc, ahora: ahora) else { return nil }
                let id = doc.documentID
                let tieneEscrituraPendiente = likesEnVuelo.contains(id) || doc.metadata.hasPendingWrites
                if !tieneEscrituraPendiente {
                    if anuncio.likes == 0 && almacen.likesSincronizados.contains(id) {
                        almacen.setLikeSincronizado(id, false)
                    }
                    likesBaseServidor[id] = anuncio.likes
                } else {
                    let base = likesBaseServidor[id] ?? max(0, anuncio.likes - deltaLikeLocal(id))
                    likesBaseServidor[id] = base
                    anuncio.likes = base
                }
                return anuncio
            }
            .sorted { $0.timestampMillis > $1.timestampMillis }
        publicar()
    }

    private func publicar() {
        estadoActual.anuncios = remotos.map { remoto in
            let leGusta = almacen.conLike.contains(remoto.id)
            var anuncio = remoto
            anuncio.isSaved = almacen.guardados.contains(remoto.id)
            anuncio.isLikedByUser = leGusta
            anuncio.likes = max(leGusta ? 1 : 0, remoto.likes + deltaLikeLocal(remoto.id))
            return anuncio
        }
        estadoActual.leidas = almacen.leidas
        alCambiar?(estadoActual)
    }

    private func cambiarEstado(_ nuevo: EstadoCarga) {
        estadoActual.estado = nuevo
        alCambiar?(estadoActual)
    }
}
