import Photos
import SwiftUI
import UIKit

/// 권한과 앨범 선택 상태에 따라 보여줄 화면을 고른다.
struct RootView: View {
    @Environment(PhotoLibrary.self) private var library
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch library.authorization {
            case .authorized:
                NavigationStack {
                    if library.selectedAlbumID == nil {
                        AlbumPickerView()
                    } else {
                        MonthView()
                    }
                }
            case .notDetermined:
                ContentUnavailableView {
                    Label("사진 접근이 필요해요", systemImage: "photo.on.rectangle")
                } description: {
                    Text("다음 창에서 '전체 접근 허용'을 선택해 주세요.\n사진은 이 기기 안에서만 처리합니다.")
                } actions: {
                    Button("계속") { Task { await library.requestAccess() } }
                        .buttonStyle(.borderedProminent)
                }
            default:
                ContentUnavailableView {
                    Label("전체 접근 권한이 필요해요", systemImage: "lock")
                } description: {
                    Text("일부 사진만 허용하면 앨범을 읽을 수 없어요.\n설정 > 사진에서 '전체 접근'으로 바꿔 주세요.")
                } actions: {
                    Button("설정 열기") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await library.refresh() } }
        }
    }
}
