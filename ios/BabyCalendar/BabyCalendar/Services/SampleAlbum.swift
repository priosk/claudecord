#if DEBUG && targetEnvironment(simulator)
import Photos
import UIKit

/// 시뮬레이터 사진첩에 샘플 앨범을 만든다. 실제 iPhone 빌드에는 포함되지 않는다.
enum SampleAlbum {
    static let title = "아기 샘플"

    private final class IDs: @unchecked Sendable { var values: [String] = [] }

    /// 앨범 ID를 돌려준다. 이미 만든 앨범이 있으면 그대로 쓴다.
    static func create() async throws -> String {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "localizedTitle == %@", title)
        let existing = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: options)
        if let album = existing.firstObject { return album.localIdentifier }

        let plan = samplePlan(now: Date(), calendar: .baby)
        let assetIDs = IDs()
        for start in stride(from: 0, to: plan.count, by: 20) {
            let batch = plan[start..<min(start + 20, plan.count)].map { ($0.date, draw($0)) }
            try await PHPhotoLibrary.shared().performChanges {
                for (date, image) in batch {
                    let request = PHAssetChangeRequest.creationRequestForAsset(from: image)
                    request.creationDate = date
                    if let id = request.placeholderForCreatedAsset?.localIdentifier {
                        assetIDs.values.append(id)
                    }
                }
            }
        }

        // 앨범은 마지막에 만든다. 중간에 실패하면 덜 채워진 앨범이 남지 않는다.
        let albumIDs = IDs()
        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: title)
            request.addAssets(PHAsset.fetchAssets(withLocalIdentifiers: assetIDs.values, options: nil))
            albumIDs.values.append(request.placeholderForCreatedAssetCollection.localIdentifier)
        }
        return albumIDs.values[0]
    }

    /// 사진에 날짜를 적어 두어, 달력 칸의 날짜와 맞는지 눈으로 비교할 수 있다.
    private static func draw(_ photo: SamplePhoto) -> UIImage {
        let size = CGSize(width: 900, height: 1200)
        let calendar = Calendar.baby
        let day = DayKey(photo.date, calendar: calendar)
        let time = calendar.dateComponents([.hour, .minute], from: photo.date)
        let label = "\(day.month)월 \(day.day)일\n" + String(format: "%02d:%02d", time.hour ?? 0, time.minute ?? 0)
        let hue = CGFloat((day.month * 31 + day.day) * 47 % 360) / 360

        let picture = render(size) { context in
            UIColor(hue: hue, saturation: 0.35, brightness: 0.95, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            drawCentered("👶", fontSize: 480, top: 170, width: size.width)
            drawCentered(label, fontSize: 110, top: 830, width: size.width)
            if photo.look == .dark {
                UIColor(white: 0, alpha: 0.7).setFill()
                context.cgContext.fill(CGRect(origin: .zero, size: size))
            }
        }
        guard photo.look == .blurry else { return picture }

        // 작게 줄였다가 다시 키워 흐린 사진을 만든다.
        let smallSize = CGSize(width: 60, height: 80)
        let small = render(smallSize) { _ in picture.draw(in: CGRect(origin: .zero, size: smallSize)) }
        return render(size) { _ in small.draw(in: CGRect(origin: .zero, size: size)) }
    }

    private static func render(_ size: CGSize, actions: (UIGraphicsImageRendererContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image(actions: actions)
    }

    private static func drawCentered(_ text: String, fontSize: CGFloat, top: CGFloat, width: CGFloat) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        (text as NSString).draw(
            in: CGRect(x: 0, y: top, width: width, height: 600),
            withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: fontSize),
                .foregroundColor: UIColor.black,
                .paragraphStyle: style,
            ]
        )
    }
}
#endif
