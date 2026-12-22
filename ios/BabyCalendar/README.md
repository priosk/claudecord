# 아기 하루 한 장 달력 (iOS)

지정한 아기 앨범에서 하루 한 장을 골라 한 달 달력으로 만드는 개인용 앱. 이 저장소의 Discord 봇과는 무관한 별도 프로젝트다.

- iOS 18 이상, Xcode 16 이상. 외부 라이브러리와 서버 없음
- 실행: `BabyCalendar.xcodeproj`를 열고, Signing & Capabilities에서 Team과 고유한 Bundle Identifier를 지정한 뒤 ⌘R

## 진행 상황

- [x] 1단계: 앨범 읽기 + 날짜별 분류 (실기기 확인 전)
- [ ] 2단계: 점수 계산 + 베스트 선정 + 수동 교체
- [ ] 3단계: 달력 생성 + 내보내기

## 구조

| 폴더 | 역할 |
|---|---|
| `BabyCalendar/Core` | 화면·PhotoKit과 무관한 순수 날짜 계산 |
| `BabyCalendar/Services` | 사진 권한, 앨범 조회 |
| `BabyCalendar/Views` | SwiftUI 화면 |
