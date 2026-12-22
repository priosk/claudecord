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
        #if DEBUG && targetEnvironment(simulator)
        .safeAreaInset(edge: .bottom) { SampleAlbumButton { dismiss() } }
        #endif
    }
}

#if DEBUG && targetEnvironment(simulator)
/// 시뮬레이터에서만 보이는 버튼. 샘플 앨범을 만들고 바로 선택한다.
private struct SampleAlbumButton: View {
    @Environment(PhotoLibrary.self) private var library
    @State private var isWorking = false
    @State private var errorText: String?
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            if let errorText {
                Text(errorText).font(.footnote).foregroundStyle(.red)
            }
            Button {
                Task { await create() }
            } label: {
                if isWorking {
                    ProgressView("샘플 사진을 만드는 중…")
                } else {
                    Text("샘플 사진 넣기 (시뮬레이터 전용)")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isWorking)
        }
        .padding()
    }

    private func create() async {
        isWorking = true
        errorText = nil
        defer { isWorking = false }
        do {
            let id = try await Task.detached { try await SampleAlbum.create() }.value
            await library.selectAlbum(id)
            onDone()
        } catch {
            errorText = "샘플을 만들지 못했어요: \(error.localizedDescription)"
        }
    }
}
#endif
