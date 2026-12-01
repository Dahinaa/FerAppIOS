//
//  ReportarProblemaScreen.swift
//  FerAppIOS
//
//  Created by MAC on 01/12/26.
//

import SwiftUI

struct ReportarProblemaScreen: View {
    @State private var falloApp = false
    @State private var problemaAnuncio = false
    @State private var notificaciones = false
    @State private var calendario = false
    @State private var otro = false
    @State private var seleccion = true
    @State private var descripcionProblema = ""
    @State private var email = ""
    
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("Reportar un problema")
                    .multilineTextAlignment(.center)
                    .bold()
                    .font(.largeTitle)
                    .padding(.horizontal, 52)
                HStack {
                    BotonAtras()
                    Spacer()
                }
            }
            .padding()
            ScrollView {
                
                VStack(spacing: 16) {
                    Text("Selecciona el tipo de problema y describelo para que podamos ayudarte.")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .font(.title3)
                        .padding(.bottom, 20)
                    Button {
                        falloApp.toggle()
                    } label: {
                        HStack {
                            VStack {
                                Text("Fallo en la aplicación")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .bold()
                                    .font(.title2)
                                Text("La app se cierra, tarda en cargar o algo no funciona")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .font(.body)
                            }
                            Image(systemName: seleccion == falloApp ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 40))
                                .foregroundColor(.blue)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider()
                    Button {
                        problemaAnuncio.toggle()
                    } label: {
                        HStack {
                            VStack {
                                Text("Problema con un anuncio")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .bold()
                                    .font(.title2)
                                Text("El anuncio contiene información incorrecta, enlaces rotos o no se ven las imágenes")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .font(.body)
                            }
                            Image(systemName: seleccion == problemaAnuncio ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 40))
                                .foregroundColor(.blue)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider()
                    Button {
                        notificaciones.toggle()
                    } label: {
                        HStack {
                            VStack {
                                Text("Notificaciones")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .bold()
                                    .font(.title2)
                                Text("No se reciben las notificaciones aunque el permiso este activado")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .font(.body)
                            }
                            Image(systemName: seleccion == notificaciones ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 40))
                                .foregroundColor(.blue)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider()
                    Button {
                        calendario.toggle()
                    } label: {
                        HStack {
                            VStack {
                                Text("Calendario")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .bold()
                                    .font(.title2)
                                Text("No se guardan las fechas de los eventos en el calendario")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .font(.body)
                            }
                            Image(systemName: seleccion == calendario ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 40))
                                .foregroundColor(.blue)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider()
                    Button {
                        otro.toggle()
                    } label: {
                        HStack {
                            VStack {
                                Text("Otro")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .bold()
                                    .font(.title2)
                                Text("Sugerencia o cualquier otro inconveniente")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .font(.body)
                            }
                            Image(systemName: seleccion == otro ? "largecircle.fill.circle" : "circle")
                                .font(.system(size: 40))
                                .foregroundColor(.blue)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider()
                    TextEditor(text: $descripcionProblema)
                        .frame(height: 200)
                        .border(Color.gray, width: 1)
                        .onChange(of: descripcionProblema) { valorNuevo in
                            if valorNuevo.count > 2000 {
                                descripcionProblema = String(valorNuevo.prefix(2000))
                            }
                            
                        }
                    Text("\(descripcionProblema.count)/2000")
                        .foregroundColor(.gray)
                    Divider()
                    TextField("Correo de contacto (opcional)", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                    Divider()
                    Button {
                        
                    } label: {
                        Text("Enviar reporte")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.blue)
                            .cornerRadius(12)
                    }
                    
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(30)
            }
        }
        .foregroundStyle(Color.ferOnSurface)
        .background(Color.ferBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
    }
}

#Preview {
    ReportarProblemaScreen()
}
