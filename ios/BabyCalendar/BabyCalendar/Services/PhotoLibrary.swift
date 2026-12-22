import Observation
import Photos

struct AlbumInfo: Identifiable, Sendable {
    let id: String
    let title: String
    let photoCount: Int
    let isShared: Bool
}

/// 사진 보관함 접근 권한, 선택한 앨범, 날짜별로 묶은 사진을 관리한다.
@MainActor
@Observable
final class PhotoLibrary {
    private(set) var authorization = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    private(set) var albums: [AlbumInfo] = []
    private(set) var selectedAlbumID: String?
    private(set) var albumTitle = ""
    private(set) var photosByDay: [DayKey: [PHAsset]] = [:]
    private(set) var undatedCount = 0
    private(set) var isLoading = false

    private static let albumKey = "selectedAlbumID"
    /// 늦게 끝난 이전 읽기가 최신 결과를 덮어쓰지 않도록 매기는 번호.
    private var loadNumber = 0

    init() {
        selectedAlbumID = UserDefaults.standard.string(forKey: Self.albumKey)
    }

    var latestMonth: MonthKey? { photosByDay.keys.max()?.monthKey }

    /// 앱이 화면에 나올 때마다 부른다. 설정 앱에서 바뀐 권한과 새로 추가된 사진이 이때 반영된다.
    func refresh() async {
        authorization = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if authorization == .authorized { await loadPhotos() }
    }

    func requestAccess() async {
        authorization = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        if authorization == .authorized { await loadPhotos() }
    }

    func loadAlbums() async {
        albums = await Task.detached { PhotoFetcher.albums() }.value
    }

    func selectAlbum(_ id: String) async {
        if id != selectedAlbumID {
            photosByDay = [:]
            undatedCount = 0
            albumTitle = ""
        }
        setAlbum(id)
        await loadPhotos()
    }

    private func loadPhotos() async {
        guard let id = selectedAlbumID else { return }
        loadNumber += 1
        let number = loadNumber
        isLoading = true
        let result = await Task.detached { PhotoFetcher.photos(inAlbum: id) }.value
        guard number == loadNumber else { return }
        isLoading = false

        guard let result else {
            // 앨범이 삭제된 경우: 앨범 선택 화면으로 돌아간다.
            setAlbum(nil)
            photosByDay = [:]
            undatedCount = 0
            albumTitle = ""
            return
        }
        albumTitle = result.title
        photosByDay = result.days
        undatedCount = result.undatedCount
    }

    private func setAlbum(_ id: String?) {
        selectedAlbumID = id
        UserDefaults.standard.set(id, forKey: Self.albumKey)
    }
}

/// 메인 스레드 밖에서 실행하는 PhotoKit 조회.
private enum PhotoFetcher {
    struct AlbumPhotos: @unchecked Sendable {
        let title: String
        let days: [DayKey: [PHAsset]]
        let undatedCount: Int
    }

    static func albums() -> [AlbumInfo] {
        let collections = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)
        var albums: [AlbumInfo] = []
        collections.enumerateObjects { collection, _, _ in
            albums.append(AlbumInfo(
                id: collection.localIdentifier,
                title: collection.localizedTitle ?? "이름 없는 앨범",
                photoCount: PHAsset.fetchAssets(in: collection, options: imagesOnly()).count,
                isShared: collection.assetCollectionSubtype == .albumCloudShared
            ))
        }
        return albums.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    /// 앨범이 더 이상 없으면 nil.
    static func photos(inAlbum id: String) -> AlbumPhotos? {
        let found = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [id], options: nil)
        guard let collection = found.firstObject else { return nil }

        var assets: [PHAsset] = []
        PHAsset.fetchAssets(in: collection, options: imagesOnly()).enumerateObjects { asset, _, _ in
            assets.append(asset)
        }
        let grouped = groupByDay(assets, calendar: .baby) { $0.creationDate }
        return AlbumPhotos(
            title: collection.localizedTitle ?? "이름 없는 앨범",
            days: grouped.days,
            undatedCount: grouped.undated.count
        )
    }

    private static func imagesOnly() -> PHFetchOptions {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        return options
    }
}
