import SwiftUI

struct AlbumPickerView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var isLoaded = false

    var body: some View {
        List(library.albums) { album in
            Button {
                Task {
                    await library.selectAlbum(album.id)
                    dismiss()
                }
            } label: {
                HStack {
                    VStack(alignment: .leading) {
                        Text(album.title)
                        if album.isShared {
                            Text("공유 앨범").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text("\(album.photoCount)장").foregroundStyle(.secondary)
                    if album.id == library.selectedAlbumID {
                        Image(systemName: "checkmark").foregroundStyle(.tint)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .overlay {
            if !isLoaded {
                ProgressView()
            } else if library.albums.isEmpty {
                ContentUnavailableView(
                    "앨범이 없어요",
                    systemImage: "rectangle.stack",
                    description: Text("사진 앱에서 아기 앨범을 만든 뒤 이 화면을 아래로 당겨 주세요.")
                )
            }
        }
        .navigationTitle("아기 앨범 선택")
        .refreshable { await library.loadAlbums() }
        .task {
            await library.loadAlbums()
            isLoaded = true
        }
    }
}
