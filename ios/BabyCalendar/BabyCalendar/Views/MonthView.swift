import Photos
import SwiftUI

/// 1단계 확인용 달력: 날짜마다 첫 사진과 장수를 보여준다.
struct MonthView: View {
    @Environment(PhotoLibrary.self) private var library
    @State private var month = DayKey(Date(), calendar: .baby).monthKey
    @State private var isPickingAlbum = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let weekdays = ["일", "월", "화", "수", "목", "금", "토"]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(weekdays, id: \.self) { name in
                        Text(name).font(.caption).foregroundStyle(.secondary)
                    }
                    let cells = month.gridDays(calendar: .baby)
                    ForEach(cells.indices, id: \.self) { index in
                        if let day = cells[index] {
                            dayCell(day)
                        } else {
                            Color.clear.aspectRatio(1, contentMode: .fit)
                        }
                    }
                }
                summary
            }
            .padding(.horizontal, 12)
        }
        .overlay {
            if library.isLoading && library.photosByDay.isEmpty { ProgressView() }
        }
        .navigationTitle(library.albumTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("앨범 변경", systemImage: "rectangle.stack") { isPickingAlbum = true }
        }
        .navigationDestination(for: DayKey.self) { DayPhotosView(day: $0) }
        .sheet(isPresented: $isPickingAlbum) {
            NavigationStack {
                AlbumPickerView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("닫기") { isPickingAlbum = false }
                        }
                    }
            }
        }
    }

    private var header: some View {
        HStack {
            Button("이전 달", systemImage: "chevron.left") { month = month.adding(-1) }
            Spacer()
            Text(verbatim: "\(month.year)년 \(month.month)월").font(.title2.bold())
            Spacer()
            Button("다음 달", systemImage: "chevron.right") { month = month.adding(1) }
        }
        .labelStyle(.iconOnly)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private func dayCell(_ day: DayKey) -> some View {
        if let photos = library.photosByDay[day], let first = photos.first {
            NavigationLink(value: day) {
                AssetThumbnail(asset: first)
                    .overlay(alignment: .topLeading) { badge("\(day.day)") }
                    .overlay(alignment: .bottomTrailing) { badge("\(photos.count)장") }
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
        } else {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(.secondarySystemBackground))
                .aspectRatio(1, contentMode: .fit)
                .overlay(alignment: .topLeading) {
                    Text("\(day.day)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(4)
                }
        }
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.caption2.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 4)
            .background(.black.opacity(0.5), in: Capsule())
            .padding(2)
    }

    private var summary: some View {
        let days = library.photosByDay.filter { $0.key.monthKey == month }
        let count = days.values.reduce(0) { $0 + $1.count }
        return VStack(spacing: 8) {
            Text("이 달 사진 \(count)장 · 사진 있는 날 \(days.count)일")
            if library.undatedCount > 0 {
                Text("촬영일 정보가 없는 사진 \(library.undatedCount)장은 달력에서 뺐어요.")
            }
            if count == 0, let latest = library.latestMonth, latest != month {
                Button("사진이 있는 최근 달로 이동") { month = latest }
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
}

/// 하루치 사진을 촬영 시각 순으로 보여준다.
struct DayPhotosView: View {
    @Environment(PhotoLibrary.self) private var library
    let day: DayKey

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 3)

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(library.photosByDay[day] ?? [], id: \.localIdentifier) { asset in
                    VStack(spacing: 4) {
                        AssetThumbnail(asset: asset)
                        if let date = asset.creationDate {
                            Text(date, format: .dateTime.hour().minute())
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(4)
        }
        .navigationTitle(Text(verbatim: "\(day.year)년 \(day.month)월 \(day.day)일"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
