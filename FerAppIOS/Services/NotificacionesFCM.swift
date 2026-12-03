//
//  NotificacionesFCM.swift
//  FerAppIOS
//
//  Created by MAC on 02/12/26.
//

import UIKit
import UserNotifications
import FirebaseCore
import FirebaseMessaging

nonisolated enum DeepLink {
    static let esquema = "fer"
    static let prefijoTitulo = "titulo:"
    static let destinoReciente = "__reciente__"

    private static let clavesId = ["anuncioId", "anuncio_id", "announcementId", "announcement_id", "id"]
    private static let clavesLink = ["link", "deepLink", "url"]

    static func destino(en info: [AnyHashable: Any], tituloNotificacion: String? = nil) -> String? {
        for clave in clavesId {
            if let valor = (info[clave] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !valor.isEmpty {
                return valor
            }
        }
        for clave in clavesLink {
            if let texto = info[clave] as? String, let url = URL(string: texto), let id = id(en: url) {
                return id
            }
        }
        let titulo = (info["titulo"] as? String) ?? (info["title"] as? String) ?? tituloNotificacion
        if let titulo = titulo?.trimmingCharacters(in: .whitespacesAndNewlines), !titulo.isEmpty {
            return prefijoTitulo + titulo
        }
        if info["gcm.message_id"] != nil {
            return destinoReciente
        }
        return nil
    }

    static func id(en url: URL) -> String? {
        let nombresQuery = ["anuncioId", "anuncio_id", "announcementId", "id"]
        if let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
           let valor = items.first(where: { nombresQuery.contains($0.name) })?.value?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !valor.isEmpty {
            return valor
        }

        let segmentos = url.pathComponents.filter { $0 != "/" && !$0.isEmpty }
        if url.scheme == esquema {
            let host = url.host?.lowercased() ?? ""
            if ["anuncio", "detalle", "anuncios"].contains(host), let ultimo = segmentos.last {
                return ultimo
            }
        }
        if let indice = segmentos.firstIndex(where: { ["anuncio", "anuncios", "detalle"].contains($0.lowercased()) }),
           indice + 1 < segmentos.count {
            return segmentos[indice + 1]
        }
        return nil
    }
}

enum EnrutadorAnuncios {
    static let notificacion = Notification.Name("fer.abrirAnuncio")

    static var pendiente: String?

    static func abrir(_ destino: String) {
        pendiente = destino
        NotificationCenter.default.post(name: notificacion, object: nil, userInfo: ["destino": destino])
    }
}

enum TemasFCM {
    static func sincronizar(tipoUsuario: Int?) {
        guard FirebaseApp.app() != nil else { return }   // en previews Firebase no está configurado
        let mensajeria = Messaging.messaging()

        ["general", "todos"].forEach { mensajeria.subscribe(toTopic: $0) }

        if tipoUsuario == 1 {
            mensajeria.subscribe(toTopic: "becarios")
        } else {
            mensajeria.unsubscribe(fromTopic: "becarios")
        }
        if tipoUsuario == 2 {
            mensajeria.subscribe(toTopic: "aspirantes")
        } else {
            mensajeria.unsubscribe(fromTopic: "aspirantes")
        }
    }

    /// Android pide el permiso al terminar el flujo de preferencias; en iOS se hace igual.
    static func pedirPermiso() {
        Task {
            _ = try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .badge, .sound])
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        if FirebaseApp.app() != nil {
            Messaging.messaging().delegate = self
        }
        application.registerForRemoteNotifications()
        return true
    }
    
    func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ){
        Messaging.messaging().apnsToken = deviceToken
        #if DEBUG
        print("APN token registrado \(deviceToken.map {String(format: "%02x", $0)}.joined())")
        #endif
    }
    
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        #if DEBUG
        print("ERROR registrando en APNs: \(error.localizedDescription)")
        #endif
    }
    
    nonisolated func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        #if DEBUG
        print("FCM token: \(fcmToken ?? "nil")")
        #endif
    }

    // Con la app abierta, el push se muestra como banner.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound, .badge])
    }

    // Al tocar el push se abre el anuncio.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let contenido = response.notification.request.content
        let destino = DeepLink.destino(en: contenido.userInfo, tituloNotificacion: contenido.title)
        if let destino {
            Task { @MainActor in EnrutadorAnuncios.abrir(destino) }
        }
        completionHandler()
    }
}
