//
//  ReportesFirebase.swift
//  FerAppIOS
//
//  Created by MAC on 02/12/26.
//

import Foundation
import UIKit
import FirebaseFirestore

enum ResultadoReporte {
    case enviado
    case pendiente
    case error
}

enum ReportesFirestore {
    private static let claveLocal = "reportes_locales"

    static func enviar(
        categoria: String,
        descripcion: String,
        contacto: String,
        tipoUsuario: String
    ) async -> ResultadoReporte {
        let ahora = Int64((Date().timeIntervalSince1970 * 1000).rounded())
        guardarLocal("\(ahora)|\(categoria)|\(contacto)|\(descripcion)")

        let datos: [String: Any] = [
            "categoria": categoria,
            "descripcion": descripcion,
            "contacto": contacto,
            "tipoUsuario": tipoUsuario,
            "dispositivo": dispositivo(),
            "fecha": FieldValue.serverTimestamp(),
            "timestampMillis": ahora
        ]

        return await withCheckedContinuation { continuacion in
            let guardia = RespuestaUnica(continuacion)
            Task {
                try? await Task.sleep(for: .seconds(10))
                guardia.responder(.pendiente)
            }
            Firestore.firestore().collection("reportes").addDocument(data: datos) { error in
                guardia.responder(error == nil ? .enviado : .error)
            }
        }
    }

    private static func guardarLocal(_ linea: String) {
        var guardados = UserDefaults.standard.stringArray(forKey: claveLocal) ?? []
        guardados.append(linea)
        UserDefaults.standard.set(guardados, forKey: claveLocal)
    }

    private static func dispositivo() -> String {
        var info = utsname()
        uname(&info)
        let modelo = withUnsafePointer(to: &info.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
        return "Apple \(modelo) · iOS \(UIDevice.current.systemVersion)"
    }
}

/// Garantiza que la continuación se reanude una sola vez (lo que pase primero: respuesta o tiempo).
private final class RespuestaUnica: @unchecked Sendable {
    private var continuacion: CheckedContinuation<ResultadoReporte, Never>?
    private let candado = NSLock()

    init(_ continuacion: CheckedContinuation<ResultadoReporte, Never>) {
        self.continuacion = continuacion
    }

    func responder(_ resultado: ResultadoReporte) {
        candado.lock()
        let pendiente = continuacion
        continuacion = nil
        candado.unlock()
        pendiente?.resume(returning: resultado)
    }
}
