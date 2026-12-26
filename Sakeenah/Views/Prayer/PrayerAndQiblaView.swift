import SwiftUI
import CoreLocation

struct PrayerAndQiblaView: View {
    @EnvironmentObject private var store: DhikrStore
    @StateObject private var locationManager = LocationCompassManager()
    @State private var showCityPicker = false
    @AppStorage("sakeenah.useGPS") private var useGPS = false

    private var activeCoordinates: (lat: Double, lon: Double, name: String, timeZone: TimeZone) {
        if useGPS, let loc = locationManager.currentLocation {
            return (loc.coordinate.latitude, loc.coordinate.longitude, "موقعي الحالي (GPS)", .current)
        }
        let city = store.selectedCity
        return (city.latitude, city.longitude, city.name, city.timeZone)
    }

    private var qiblaBearing: Double {
        let coords = activeCoordinates
        return PrayerTimeCalculator.qiblaBearing(latitude: coords.lat, longitude: coords.lon)
    }

    private var distanceKm: Int {
        let coords = activeCoordinates
        return Int(PrayerTimeCalculator.distanceToMakkahKm(latitude: coords.lat, longitude: coords.lon).rounded())
    }

    private func timeFormatter(timeZone: TimeZone) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_SA")
        f.timeZone = timeZone
        f.dateFormat = "h:mm a"
        return f
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let coords = activeCoordinates
                let schedule = PrayerTimeCalculator.calculate(
                    date: context.date,
                    latitude: coords.lat,
                    longitude: coords.lon,
                    timeZone: coords.timeZone
                )
                let next = schedule.nextPrayer(after: context.date)
                let formatter = timeFormatter(timeZone: coords.timeZone)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        locationHeader(name: coords.name)
                        nextPrayerHero(next: next, now: context.date, timeText: formatter.string(from: next.entry.time))
                        prayerTimesCard(schedule: schedule, nextID: next.entry.id, formatter: formatter)
                        qiblaCompassCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .background(SakeenahTheme.background.ignoresSafeArea())
            .navigationTitle("المواقيت والقبلة")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                locationManager.startCompass()
            }
            .onDisappear {
                locationManager.stopCompass()
            }
            .sheet(isPresented: $showCityPicker) {
                cityPickerSheet
            }
        }
    }

    private func locationHeader(name: String) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    showCityPicker = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.and.ellipse")
                            .foregroundStyle(SakeenahTheme.gold)
                        Text(name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(SakeenahTheme.textPrimary)
                        Image(systemName: "chevron.down")
                            .font(.caption2)
                            .foregroundStyle(SakeenahTheme.textMuted)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(SakeenahTheme.surface))
                    .overlay(Capsule().strokeBorder(SakeenahTheme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    useGPS = true
                    locationManager.requestLocationAccess()
                } label: {
                    Label("GPS", systemImage: "location.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(SakeenahTheme.emerald)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(SakeenahTheme.emeraldSoft))
                }
                .buttonStyle(.plain)
            }

            if let note = locationManager.statusNote {
                Text(note)
                    .font(.caption2)
                    .foregroundStyle(SakeenahTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func nextPrayerHero(next: (entry: PrayerTimesResult.Entry, isTomorrow: Bool), now: Date, timeText: String) -> some View {
        let remaining = max(0, Int(next.entry.time.timeIntervalSince(now)))
        let h = remaining / 3600
        let m = (remaining % 3600) / 60
        let s = remaining % 60
        let countdown = String(format: "%02d:%02d:%02d", h, m, s)

        return ZStack {
            SakeenahTheme.heroGradient
            GeometricPatternView(tint: Color(hex: "#E4C580"), opacity: 0.12)

            VStack(spacing: 8) {
                Text(next.isTomorrow ? "الصلاة القادمة (غداً)" : "الصلاة القادمة")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(hex: "#E9CC89"))

                HStack(spacing: 10) {
                    Image(systemName: next.entry.icon)
                        .font(.title2)
                        .foregroundStyle(Color(hex: "#E9CC89"))
                    Text(next.entry.name)
                        .font(.title.weight(.bold))
                        .foregroundStyle(Color(hex: "#FAF6EE"))
                }

                Text(countdown)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "#FAF6EE"))
                    .monospacedDigit()

                Text("الموعد: \(timeText) • تقويم أم القرى (دون إنترنت)")
                    .font(.caption)
                    .foregroundStyle(Color(hex: "#FAF6EE").opacity(0.75))
            }
            .padding(22)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func prayerTimesCard(schedule: PrayerTimesResult, nextID: String, formatter: DateFormatter) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(schedule.allEntries.enumerated()), id: \.element.id) { idx, entry in
                let isNext = entry.id == nextID
                HStack(spacing: 12) {
                    Image(systemName: entry.icon)
                        .frame(width: 24)
                        .foregroundStyle(isNext ? SakeenahTheme.emerald : SakeenahTheme.gold)

                    Text(entry.name)
                        .font(.subheadline.weight(isNext ? .bold : .medium))
                        .foregroundStyle(isNext ? SakeenahTheme.emerald : SakeenahTheme.textPrimary)

                    if isNext {
                        Text("القادمة")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(SakeenahTheme.emerald)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(SakeenahTheme.emeraldSoft))
                    }

                    Spacer()

                    Text(formatter.string(from: entry.time))
                        .font(.subheadline.weight(isNext ? .bold : .semibold))
                        .foregroundStyle(isNext ? SakeenahTheme.emerald : SakeenahTheme.textPrimary)
                        .monospacedDigit()
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 6)
                .background(
                    isNext
                        ? RoundedRectangle(cornerRadius: 12, style: .continuous).fill(SakeenahTheme.emeraldSoft.opacity(0.6))
                        : nil
                )

                if idx < schedule.allEntries.count - 1 {
                    Divider().overlay(SakeenahTheme.border.opacity(0.55))
                }
            }
        }
        .sakeenahCard(padding: 14, cornerRadius: 22)
    }

    private var qiblaCompassCard: some View {
        let needleAngle = qiblaBearing - locationManager.headingDegrees
        let normalizedDiff = abs(((needleAngle + 180).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) - 180)
        let isAligned = locationManager.isHeadingAvailable && normalizedDiff <= 6

        return VStack(spacing: 16) {
            HStack {
                Label("اتجاه القبلة", systemImage: "safari.fill")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(SakeenahTheme.textPrimary)
                Spacer()
                Text("\(Int(qiblaBearing.rounded()))°")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(SakeenahTheme.gold)
                    .monospacedDigit()
            }

            ZStack {
                Circle()
                    .strokeBorder(
                        isAligned ? SakeenahTheme.success : SakeenahTheme.border,
                        lineWidth: isAligned ? 3 : 2
                    )
                    .frame(width: 210, height: 210)
                    .background(Circle().fill(SakeenahTheme.surfaceSecondary.opacity(0.45)))

                // Rotating compass cardinal ring
                ZStack {
                    Text("ش")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SakeenahTheme.gold)
                        .offset(y: -86)
                    Text("ج")
                        .font(.caption2)
                        .foregroundStyle(SakeenahTheme.textMuted)
                        .offset(y: 86)
                    Text("ق")
                        .font(.caption2)
                        .foregroundStyle(SakeenahTheme.textMuted)
                        .offset(x: 86)
                    Text("غ")
                        .font(.caption2)
                        .foregroundStyle(SakeenahTheme.textMuted)
                        .offset(x: -86)
                }
                .rotationEffect(.degrees(-locationManager.headingDegrees))

                // Qibla needle
                VStack(spacing: 4) {
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 38))
                        .foregroundStyle(isAligned ? SakeenahTheme.success : SakeenahTheme.emerald)
                    Rectangle()
                        .fill(SakeenahTheme.gold)
                        .frame(width: 3, height: 42)
                    Spacer()
                }
                .frame(height: 150)
                .rotationEffect(.degrees(needleAngle))
                .animation(.easeOut(duration: 0.2), value: needleAngle)

                Circle()
                    .fill(SakeenahTheme.gold)
                    .frame(width: 12, height: 12)
            }
            .padding(.vertical, 4)
            // البوصلة اتجاهات حقيقية فلا تُعكس مع RTL
            .environment(\.layoutDirection, .leftToRight)

            HStack {
                Label("المسافة إلى مكة: \(distanceKm) كم", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                    .font(.caption)
                    .foregroundStyle(SakeenahTheme.textSecondary)
                Spacer()
                if isAligned {
                    Label("محاذٍ للقبلة", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SakeenahTheme.success)
                } else if !locationManager.isHeadingAvailable {
                    Text("زاوية ثابتة من الشمال")
                        .font(.caption2)
                        .foregroundStyle(SakeenahTheme.textMuted)
                }
            }
        }
        .sakeenahCard(padding: 18, cornerRadius: 22)
    }

    private var cityPickerSheet: some View {
        NavigationStack {
            List(CityDirectory.all) { city in
                Button {
                    useGPS = false
                    store.selectedCityID = city.id
                    showCityPicker = false
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(city.name)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(SakeenahTheme.textPrimary)
                            Text(city.country)
                                .font(.caption)
                                .foregroundStyle(SakeenahTheme.textSecondary)
                        }
                        Spacer()
                        if city.id == store.selectedCityID {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(SakeenahTheme.emerald)
                        }
                    }
                }
            }
            .navigationTitle("اختر المدينة")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") { showCityPicker = false }
                }
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}
