import SwiftUI

private let limiteDescripcion = 2000

private enum CategoriaProblema: CaseIterable {
    case falloApp, anuncio, notificaciones, calendario, otro

    var titulo: String {
        switch self {
        case .falloApp: return "Fallo en la aplicación"
        case .anuncio: return "Problema con un anuncio"
        case .notificaciones: return "Notificaciones"
        case .calendario: return "Calendario"
        case .otro: return "Otro"
        }
    }

    var subtitulo: String {
        switch self {
        case .falloApp: return "La app se cierra, tarda en cargar o algo no funciona"
        case .anuncio: return "El anuncio contiene información incorrecta, enlaces rotos o no se ven las imágenes"
        case .notificaciones: return "No se reciben las notificaciones aunque el permiso este activado"
        case .calendario: return "No se guardan las fechas de los eventos en el calendario"
        case .otro: return "Sugerencia o cualquier otro inconveniente"
        }
    }
}

struct ReportarProblemaScreen: View {
    @Environment(AppViewModel.self) private var viewModel

    @State private var categoria: CategoriaProblema = .falloApp
    @State private var descripcionProblema = ""
    @State private var email = ""
    @State private var enviando = false
    @State private var mostrandoAlerta = false
    @State private var mensajeAlerta = ""

    private var puedeEnviar: Bool {
        !descripcionProblema.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !enviando
    }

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

                    ForEach(CategoriaProblema.allCases, id: \.self) { opcion in
                        fila(opcion)
                        Divider()
                    }

                    TextEditor(text: $descripcionProblema)
                        .frame(height: 200)
                        .border(Color.gray, width: 1)
                        .onChange(of: descripcionProblema) { _, valorNuevo in
                            if valorNuevo.count > limiteDescripcion {
                                descripcionProblema = String(valorNuevo.prefix(limiteDescripcion))
                            }
                        }
                    Text("\(descripcionProblema.count)/\(limiteDescripcion)")
                        .foregroundColor(.gray)
                    Divider()
                    TextField("Correo de contacto (opcional)", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder)
                    Divider()
                    Button {
                        enviar()
                    } label: {
                        Text(enviando ? "Enviando..." : "Enviar reporte")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(puedeEnviar ? Color.blue : Color.gray)
                            .cornerRadius(12)
                    }
                    .disabled(!puedeEnviar)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(30)
            }
        }
        .foregroundStyle(Color.ferOnSurface)
        .background(Color.ferBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .alert("Reportar un problema", isPresented: $mostrandoAlerta) {
            Button("Aceptar", role: .cancel) {}
        } message: {
            Text(mensajeAlerta)
        }
    }

    private func fila(_ opcion: CategoriaProblema) -> some View {
        Button {
            categoria = opcion
        } label: {
            HStack {
                VStack {
                    Text(opcion.titulo)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .bold()
                        .font(.title2)
                    Text(opcion.subtitulo)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .font(.body)
                }
                Image(systemName: categoria == opcion ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 40))
                    .foregroundColor(.blue)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(categoria == opcion ? .isSelected : [])
    }

    private func enviar() {
        let descripcion = descripcionProblema.trimmingCharacters(in: .whitespacesAndNewlines)
        let contacto = email.trimmingCharacters(in: .whitespacesAndNewlines)
        enviando = true
        Task {
            let resultado = await viewModel.enviarReporte(
                categoria: categoria.titulo,
                descripcion: descripcion,
                contacto: contacto
            )
            enviando = false
            switch resultado {
            case .enviado:
                mensajeAlerta = "Gracias, recibimos tu reporte."
                limpiar()
            case .pendiente:
                mensajeAlerta = "Tu reporte se guardó y se enviará en cuanto haya conexión."
                limpiar()
            case .error:
                mensajeAlerta = "No pudimos enviar el reporte. Se guardó en tu dispositivo; inténtalo de nuevo más tarde."
            }
            mostrandoAlerta = true
        }
    }

    private func limpiar() {
        descripcionProblema = ""
        email = ""
    }
}

#Preview {
    ReportarProblemaScreen()
        .environment(AppViewModel(perfil: PerfilUsuario()))
}
