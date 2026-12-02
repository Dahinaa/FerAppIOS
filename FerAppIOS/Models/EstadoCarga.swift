//
//  EstadoCarga.swift
//  FerAppIOS
//
//  Created by MAC on 02/12/26.
//

import Foundation

enum EstadoCarga: Equatable {
    case cargando
    case listo
    case error(String)
}
