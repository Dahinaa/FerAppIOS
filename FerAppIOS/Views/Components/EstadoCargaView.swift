//
//  EstadoCargaView.swift
//  FerAppIOS
//
//  Created by MAC on 02/12/26.
//

import SwiftUI

struct EstadoCargaView: View {
    let estado: EstadoCarga
    let textoVacio: String
    let onReintentar: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            switch estado {
            case .cargando:
                ProgressView()
            case .error(let mensaje):
                Text(mensaje)
                    .font(.subheadline)
                    .foregroundColor(.ferMuted)
                    .multilineTextAlignment(.center)
                Button("Reintentar", action: onReintentar)
            case .listo:
                Text(textoVacio)
                    .font(.subheadline)
                    .foregroundColor(.ferMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
