import Photos
import SwiftUI
import UIKit

/// 정사각형 썸네일. 1단계에서는 가운데를 기준으로 자르고, 얼굴 기준 크롭은 3단계에서 붙인다.
struct AssetThumbnail: View {
    let asset: PHAsset
    @State private var image: UIImage?

    var body: some View {
        Color(.secondarySystemBackground)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .task(id: asset) {
                for await next in Self.images(for: asset) { image = next }
            }
    }

    /// 흐린 미리보기가 먼저, 선명한 이미지가 나중에 온다. 화면에서 사라지면 요청을 취소한다.
    private static func images(for asset: PHAsset) -> AsyncStream<UIImage> {
        AsyncStream { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .opportunistic
            options.resizeMode = .fast
            // 원본이 iCloud에만 있으면 내 iCloud에서 내려받는다. 업로드는 하지 않는다.
            options.isNetworkAccessAllowed = true

            let request = PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: 400, height: 400),
                contentMode: .aspectFill,
                options: options
            ) { image, info in
                if let image { continuation.yield(image) }
                let isPreview = info?[PHImageResultIsDegradedKey] as? Bool ?? false
                if !isPreview { continuation.finish() }
            }
            continuation.onTermination = { reason in
                if case .cancelled = reason {
                    PHImageManager.default().cancelImageRequest(request)
                }
            }
        }
    }
}
