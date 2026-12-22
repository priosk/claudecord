#if DEBUG
import Foundation

/// 시뮬레이터 확인용 샘플 사진 한 장의 계획.
struct SamplePhoto: Sendable {
    enum Look: Sendable { case normal, dark, blurry }
    let date: Date
    let look: Look
}

/// 최근 세 달 치. 6의 배수 날짜는 일부러 비우고, 아직 오지 않은 시각은 만들지 않는다.
func samplePlan(now: Date, calendar: Calendar) -> [SamplePhoto] {
    let thisMonth = DayKey(now, calendar: calendar).monthKey
    var photos: [SamplePhoto] = []
    for month in [thisMonth.adding(-2), thisMonth.adding(-1), thisMonth] {
        for case let day? in month.gridDays(calendar: calendar) where day.day % 6 != 0 {
            for index in 0..<(1 + day.day % 4) {
                let parts = DateComponents(
                    year: day.year, month: day.month, day: day.day,
                    hour: 8 + index * 3, minute: (day.day * 7 + index * 11) % 60
                )
                guard let date = calendar.date(from: parts), date <= now else { continue }
                // 하루 두 번째는 어둡게, 세 번째는 흐리게 만들어 2단계 점수 확인에도 쓴다.
                let look: SamplePhoto.Look = index == 1 ? .dark : index == 2 ? .blurry : .normal
                photos.append(SamplePhoto(date: date, look: look))
            }
        }
    }
    return photos
}
#endif
