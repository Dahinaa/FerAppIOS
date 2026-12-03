//
//  AnnouncementMapper.swift
//  FerAppIOS
//
//  Created by MAC on 02/12/26.
//

import Foundation
import FirebaseFirestore
import os

private let log = Logger(subsystem: "FER", category: "anuncios")
private let toleranciaReloj: TimeInterval = 5 * 60

private let formatoFecha: DateFormatter = {
    let formato = DateFormatter()
    formato.locale = Locale(identifier: "es_MX")
    formato.dateFormat = "d 'de' MMMM 'del' yyyy"
    return formato
}()

private extension DocumentSnapshot {
    func texto(_ campo: String) -> String? { get(campo) as? String }
    func marca(_ campo: String) -> Timestamp? { get(campo) as? Timestamp }
    func booleano(_ campo: String) -> Bool? { get(campo) as? Bool }
    func entero(_ campo: String) -> Int? { (get(campo) as? NSNumber)?.intValue }
    func lista(_ campo: String) -> [String] {
        (get(campo) as? [Any])?.compactMap { $0 as? String } ?? []
    }
    /// `audiencias` puede venir como arreglo o, si el panel lo guardó mal, como un solo texto.
    func audiencias() -> [String] {
        if let texto = get("audiencias") as? String {
            return texto.split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
        return lista("audiencias")
    }
}

private func milisegundos(_ fecha: Date) -> Int64 {
    Int64((fecha.timeIntervalSince1970 * 1000).rounded())
}

extension Announcement {
    static func desde(documento doc: DocumentSnapshot, ahora: Date = Date()) -> Announcement? {
        guard let titulo = doc.texto("titulo")?.trimmingCharacters(in: .whitespacesAndNewlines),
              !titulo.isEmpty else {
            log.warning("[\(doc.documentID)] descartado: sin título")
            return nil
        }

        // Publicación programada: si todavía no llega la hora, no se muestra.
        let publicarEn = doc.marca("publicarEn")?.dateValue()
        if let publicarEn, publicarEn.timeIntervalSince(ahora) > toleranciaReloj {
            log.warning("[\(doc.documentID)] '\(titulo)' descartado: publicarEn es futuro")
            return nil
        }

        let fecha = (doc.marca("fecha") ?? doc.marca("publicarEn"))?.dateValue()
        if fecha == nil {
            log.warning("[\(doc.documentID)] '\(titulo)': 'fecha' no es Timestamp, se mostrará al final")
        }
        let tags = doc.lista("tags")
        #if DEBUG
        if doc.audiencias().isEmpty {
            print("'\(titulo)' sin audiencias legibles. Campos del documento: \(doc.data()?.keys.sorted() ?? [])")
        }
        #endif

        return Announcement(
            id: doc.documentID,
            title: titulo,
            summary: doc.texto("resumen") ?? "",
            description: doc.texto("descripcion") ?? "",
            author: doc.texto("autor") ?? "",
            date: fecha.map { formatoFecha.string(from: $0) } ?? "",
            category: .desde(tag: tags.first),
            profile: "FERLogo",
            mainImage: nil,
            isFeatured: doc.booleano("isFeatured") ?? false,
            likes: doc.entero("likes") ?? 0,
            eventStartMillis: doc.marca("fechaEvento").map { milisegundos($0.dateValue()) },
            eventEndMillis: doc.marca("fechaFin").map { milisegundos($0.dateValue()) },
            location: doc.texto("lugar")?.sinVacio,
            imageURL: doc.texto("imagenPrincipal")?.sinVacio,
            profileURL: doc.texto("autorFotoUrl")?.sinVacio,
            secondaryImageURLs: doc.lista("imagenesSecundarias").filter { $0.sinVacio != nil },
            tags: tags,
            audiences: doc.audiencias(),
            segmentos: doc.lista("segmentos"),
            isUrgent: doc.texto("prioridad") == "urgente",
            timestampMillis: fecha.map(milisegundos) ?? 0
        )
    }
}
