import SwiftUI
import EventKit

struct NewsDetailView: View {
    let announcement: Announcement
    var onLike: () -> Void = {}
    var onCalendar: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    
    @State private var showCalendarSheet = false
    @State private var eventStore = EKEventStore()
    
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "arrow.backward")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(.secondarySystemFill))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Regresar")
                    Spacer()
                }
                .zIndex(1)
                AnnouncementImage(
                    name: announcement.mainImage,
                    url: announcement.imageURL,
                    placeholderColor: announcement.category.placeholderColor
                )
                .aspectRatio(16 / 9, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                Text(announcement.title)
                    .font(.title)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 12) {
                    
                    Group {
                        if let direccion = announcement.profileURL {
                            AnnouncementImage(
                                url: direccion,
                                placeholderColor: announcement.category.placeholderColor
                            )
                        } else {
                            Image(announcement.profile)
                                .resizable()
                                .scaledToFit()
                                .padding(7)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(Color(hex: 0x1A3989))
                        }
                    }
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
                    
                    Text(announcement.author)
                        .foregroundStyle(.secondary)

                    Spacer()
                    Text(announcement.date)
                        .foregroundStyle(.secondary)
                }
                Text(announcement.description)
                let secundariasLocales = [announcement.secondaryImage, announcement.tertiaryImage].compactMap { $0 }
                if !announcement.secondaryImageURLs.isEmpty || !secundariasLocales.isEmpty {
                    HStack(spacing: 12) {
                        ForEach(announcement.secondaryImageURLs, id: \.self) { direccion in
                            AnnouncementImage(url: direccion, placeholderColor: announcement.category.placeholderColor)
                                .frame(height: 100)
                                .clipShape(RoundedRectangle(cornerRadius: 24))
                        }
                        ForEach(secundariasLocales, id: \.self) { nombre in
                            AnnouncementImage(name: nombre, placeholderColor: announcement.category.placeholderColor)
                                .frame(height: 100)
                                .clipShape(RoundedRectangle(cornerRadius: 24))
                        }
                    }
                }
                HStack(spacing: 12) {
                    Button(action: onLike) {
                        Image(systemName: announcement.isLikedByUser ? "heart.fill" : "heart")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(announcement.isLikedByUser ? Color.red : Color.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(.secondarySystemFill))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel(announcement.isLikedByUser ? "Quitar me gusta" : "Me gusta")
                    Text(String(announcement.likes))
                    
                    if announcement.hasEvent{
                        Button {
                            onCalendar()
                            showCalendarSheet = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "calendar")
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundStyle(.primary)
                                    .frame(width: 40, height: 40)
                                    .background(Color(.secondarySystemFill))
                                    .clipShape(Circle())
                                Text("Agregar a calendario")
                            }
                            .foregroundStyle(.primary)
                            .contentShape(Rectangle())
                        }
                    }
                }
            }
        }
        .padding()
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .sheet(isPresented: $showCalendarSheet) {
            EventEditView(eventStore: eventStore, announcement: announcement, isPresented: $showCalendarSheet)
                .ignoresSafeArea()
        }
    }
}

#Preview {
    NewsDetailView(announcement: Announcement.sample[0])
}
