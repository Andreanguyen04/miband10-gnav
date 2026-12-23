import Foundation
import CoreLocation
import MapKit
import SwiftUI

@MainActor
final class NavigationManager: NSObject, ObservableObject {
    @Published var navState = NavState()
    @Published var mapFrame = BandMapFrame()
    @Published var searchResults: [SearchPlace] = []
    @Published var routeCoordinates: [CLLocationCoordinate2D] = []
    @Published var userCoordinate: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 10.7769, longitude: 106.7009)
    @Published var statusMessage: String = "Sẵn sàng • Bật thông báo GNav Band trong Mi Fitness"
    @Published var notificationsEnabled: Bool = false
    @Published var pushToBandEnabled: Bool = true
    @Published var isSearching: Bool = false
    @Published var mapZoom: Int = 16

    private let locationManager = CLLocationManager()
    private var activeRoute: MKRoute?
    private var destinationName: String = ""
    private var demoTimer: Timer?
    private var demoIndex: Int = 0

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        locationManager.distanceFilter = 4
        locationManager.allowsBackgroundLocationUpdates = true
        locationManager.pausesLocationUpdatesAutomatically = false

        NotificationBridge.shared.checkPermissionStatus { [weak self] ok in
            self?.notificationsEnabled = ok
        }
    }

    func requestPermissions() {
        locationManager.requestAlwaysAuthorization()
        locationManager.startUpdatingLocation()
        NotificationBridge.shared.requestPermission { [weak self] granted in
            guard let self else { return }
            self.notificationsEnabled = granted
            self.statusMessage = granted
                ? "Đã bật thông báo • Nhớ bật GNav Band trong Mi Fitness"
                : "Chưa cấp quyền thông báo (vào Cài đặt iPhone để bật)"
        }
    }

    func searchPlaces(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isSearching = true
        statusMessage = "Đang tìm \"\(trimmed)\"..."

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.region = MKCoordinateRegion(
            center: userCoordinate,
            latitudinalMeters: 25_000,
            longitudinalMeters: 25_000
        )

        MKLocalSearch(request: request).start { [weak self] response, error in
            Task { @MainActor in
                guard let self else { return }
                self.isSearching = false
                if let error = error {
                    self.statusMessage = "Lỗi tìm kiếm: \(error.localizedDescription)"
                    self.searchResults = []
                    return
                }
                let items = response?.mapItems ?? []
                self.searchResults = items.prefix(6).map { item in
                    let sub = [
                        item.placemark.thoroughfare,
                        item.placemark.subLocality,
                        item.placemark.locality
                    ]
                    .compactMap { $0 }
                    .joined(separator: ", ")
                    return SearchPlace(
                        name: item.name ?? trimmed,
                        subtitle: sub.isEmpty ? "Điểm đến" : sub,
                        coordinate: item.placemark.coordinate
                    )
                }
                self.statusMessage = self.searchResults.isEmpty
                    ? "Không tìm thấy địa điểm"
                    : "Tìm thấy \(self.searchResults.count) kết quả — chạm để dẫn đường"
            }
        }
    }

    func startRoute(to place: SearchPlace) {
        stopDemo()
        searchResults = []
        destinationName = place.name
        statusMessage = "Đang tính đường tới \(place.name)..."

        let req = MKDirections.Request()
        req.source = MKMapItem(placemark: MKPlacemark(coordinate: userCoordinate))
        req.destination = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate))
        req.transportType = .automobile

        MKDirections(request: req).calculate { [weak self] response, error in
            Task { @MainActor in
                guard let self else { return }
                if let error = error {
                    self.statusMessage = "Không tính được đường: \(error.localizedDescription)"
                    return
                }
                guard let route = response?.routes.first else {
                    self.statusMessage = "Không có tuyến đường phù hợp"
                    return
                }
                self.activeRoute = route
                self.routeCoordinates = Self.extractCoordinates(from: route.polyline)
                self.locationManager.startUpdatingLocation()
                NotificationBridge.shared.resetDedup()
                self.updateProgress(from: CLLocation(latitude: self.userCoordinate.latitude, longitude: self.userCoordinate.longitude))
                self.statusMessage = "Đang dẫn đường tới \(place.name)"
            }
        }
    }

    func stopNavigation() {
        stopDemo()
        activeRoute = nil
        routeCoordinates = []
        navState = NavState()
        statusMessage = "Đã dừng dẫn đường"
    }

    func adjustZoom(delta: Int) {
        mapZoom = min(18, max(14, mapZoom + delta))
        mapFrame.zoom = mapZoom
        if let route = activeRoute {
            rebuildMapFrame(
                userCoord: userCoordinate,
                headingDeg: 0,
                nextTurnCoord: route.steps.dropFirst().first?.polyline.coordinate,
                distanceText: navState.distanceText,
                maneuver: navState.maneuver
            )
        }
    }

    func sendTestNotificationToBand() {
        if !notificationsEnabled {
            requestPermissions()
            return
        }
        let sample = navState.isActive ? navState : NavState(
            isActive: true,
            isDemo: true,
            maneuver: .right,
            distanceToTurnMeters: 120,
            distanceText: "120 m",
            streetName: "Rẽ phải vào Pasteur",
            remainingDistanceText: "1.1 km",
            etaText: Self.etaString(secondsFromNow: 300),
            remainingTimeText: "5 phút",
            progressPercent: 38,
            speedKmh: 24
        )
        NotificationBridge.shared.sendTurnAlert(for: sample, force: true)
        statusMessage = "Đã bắn thông báo thử → kiểm tra Mi Band 10!"
    }

    func toggleDemo() {
        if demoTimer != nil {
            stopDemo()
            statusMessage = "Đã tắt chế độ Demo"
            return
        }
        activeRoute = nil
        demoIndex = 0
        applyDemoStep()
        demoTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.demoIndex = (self.demoIndex + 1) % Self.demoSteps.count
                self.applyDemoStep()
            }
        }
        statusMessage = "Đang chạy Demo (tự đổi bước mỗi 3 giây)"
    }

    private func stopDemo() {
        demoTimer?.invalidate()
        demoTimer = nil
    }

    private func applyDemoStep() {
        let step = Self.demoSteps[demoIndex]
        navState = step.state
        mapFrame = BandMapFrame(
            zoom: mapZoom,
            userPoint: step.user,
            nextTurnPoint: step.turn,
            routePoints: step.points,
            distanceText: step.state.isArrived ? "Đến nơi" : step.state.distanceText,
            maneuver: step.state.maneuver
        )
        if pushToBandEnabled && notificationsEnabled {
            NotificationBridge.shared.sendTurnAlert(for: step.state, force: false)
        }
    }

    private func updateProgress(from location: CLLocation) {
        guard let route = activeRoute, !route.steps.isEmpty else { return }
        let steps = route.steps.filter { !$0.instructions.isEmpty }
        guard !steps.isEmpty else { return }

        var closestIdx = 0
        var minDist = CLLocationDistance.greatestFiniteMagnitude
        for (idx, step) in steps.enumerated() {
            let loc = CLLocation(latitude: step.polyline.coordinate.latitude, longitude: step.polyline.coordinate.longitude)
            let d = location.distance(from: loc)
            if d < minDist {
                minDist = d
                closestIdx = idx
            }
        }

        let nextIdx = min(closestIdx + 1, steps.count - 1)
        let nextStep = steps[nextIdx]
        let nextLoc = CLLocation(latitude: nextStep.polyline.coordinate.latitude, longitude: nextStep.polyline.coordinate.longitude)
        let distToTurn = Int(location.distance(from: nextLoc))

        let destCoord = routeCoordinates.last ?? nextStep.polyline.coordinate
        let remDist = Int(location.distance(from: CLLocation(latitude: destCoord.latitude, longitude: destCoord.longitude)))
        let arrived = remDist <= 25

        let speedKmh = max(0, Int(location.speed * 3.6))
        let estSpeedMps = location.speed > 2 ? location.speed : 8.3
        let remSeconds = max(30.0, Double(remDist) / estSpeedMps)
        let remMin = max(1, Int(remSeconds / 60.0))

        let progress = route.distance > 1
            ? min(100, max(0, Int(((route.distance - Double(remDist)) / route.distance) * 100.0)))
            : 0

        let maneuver: ManeuverType = arrived ? .arrive : ManeuverType.fromInstruction(nextStep.instructions)
        let newState = NavState(
            isActive: true,
            isArrived: arrived,
            isDemo: false,
            maneuver: maneuver,
            distanceToTurnMeters: arrived ? 0 : distToTurn,
            distanceText: arrived ? "0 m" : NavState.formatDistance(distToTurn),
            streetName: arrived ? destinationName : nextStep.instructions,
            remainingDistanceText: NavState.formatDistance(remDist),
            etaText: Self.etaString(secondsFromNow: remSeconds),
            remainingTimeText: arrived ? "Đã đến" : "\(remMin) phút",
            progressPercent: arrived ? 100 : progress,
            speedKmh: speedKmh
        )
        navState = newState

        rebuildMapFrame(
            userCoord: location.coordinate,
            headingDeg: location.course >= 0 ? location.course : 0,
            nextTurnCoord: nextStep.polyline.coordinate,
            distanceText: arrived ? "Đến nơi" : newState.distanceText,
            maneuver: maneuver
        )

        if pushToBandEnabled && notificationsEnabled {
            NotificationBridge.shared.sendTurnAlert(for: newState, force: false)
        }
    }

    private func rebuildMapFrame(
        userCoord: CLLocationCoordinate2D,
        headingDeg: Double,
        nextTurnCoord: CLLocationCoordinate2D?,
        distanceText: String,
        maneuver: ManeuverType
    ) {
        let metersPerPx: Double
        switch mapZoom {
        case 14: metersPerPx = 7.0
        case 15: metersPerPx = 3.8
        case 16: metersPerPx = 2.1
        case 17: metersPerPx = 1.15
        default: metersPerPx = 0.65
        }

        let rad = -headingDeg * .pi / 180.0
        let cosH = cos(rad)
        let sinH = sin(rad)
        let mLat = 111_320.0
        let mLon = mLat * cos(userCoord.latitude * .pi / 180.0)

        func project(_ c: CLLocationCoordinate2D) -> BandMapPoint {
            let east = (c.longitude - userCoord.longitude) * mLon
            let north = (c.latitude - userCoord.latitude) * mLat
            let rx = east * cosH - north * sinH
            let ry = east * sinH + north * cosH
            return BandMapPoint(
                x: CGFloat(100.0 + rx / metersPerPx),
                y: CGFloat(192.0 - ry / metersPerPx)
            )
        }

        let totalCount: Int = routeCoordinates.count
        let step: Int = max(1, totalCount / 24)
        let indices: StrideTo<Int> = stride(from: 0, to: totalCount, by: step)

        var sampled: [BandMapPoint] = []
        for idx in indices {
            let pt: BandMapPoint = project(routeCoordinates[idx])
            let inX: Bool = pt.x >= -60 && pt.x <= 260
            let inY: Bool = pt.y >= -60 && pt.y <= 330
            if inX && inY {
                sampled.append(pt)
            }
        }

        mapFrame = BandMapFrame(
            zoom: mapZoom,
            userPoint: BandMapPoint(x: 100, y: 192),
            nextTurnPoint: nextTurnCoord.map(project),
            routePoints: sampled,
            distanceText: distanceText,
            maneuver: maneuver
        )
    }

    private static func extractCoordinates(from polyline: MKPolyline) -> [CLLocationCoordinate2D] {
        var coords = Array(repeating: kCLLocationCoordinate2DInvalid, count: polyline.pointCount)
        polyline.getCoordinates(&coords, range: NSRange(location: 0, length: polyline.pointCount))
        return coords
    }

    private static func etaString(secondsFromNow: Double) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm"
        return fmt.string(from: Date().addingTimeInterval(secondsFromNow))
    }

    private struct DemoStep {
        let state: NavState
        let user: BandMapPoint
        let turn: BandMapPoint
        let points: [BandMapPoint]
    }

    private static let demoSteps: [DemoStep] = [
        DemoStep(
            state: NavState(
                isActive: true, isDemo: true, maneuver: .straight,
                distanceToTurnMeters: 260, distanceText: "260 m",
                streetName: "Lê Lợi", remainingDistanceText: "1.4 km",
                etaText: "13:22", remainingTimeText: "6 phút",
                progressPercent: 18, speedKmh: 28
            ),
            user: BandMapPoint(x: 100, y: 208),
            turn: BandMapPoint(x: 100, y: 112),
            points: [
                BandMapPoint(x: 100, y: 255),
                BandMapPoint(x: 100, y: 208),
                BandMapPoint(x: 100, y: 112),
                BandMapPoint(x: 156, y: 78),
                BandMapPoint(x: 176, y: 36)
            ]
        ),
        DemoStep(
            state: NavState(
                isActive: true, isDemo: true, maneuver: .right,
                distanceToTurnMeters: 120, distanceText: "120 m",
                streetName: "Pasteur", remainingDistanceText: "1.1 km",
                etaText: "13:22", remainingTimeText: "5 phút",
                progressPercent: 42, speedKmh: 24
            ),
            user: BandMapPoint(x: 100, y: 192),
            turn: BandMapPoint(x: 100, y: 132),
            points: [
                BandMapPoint(x: 100, y: 252),
                BandMapPoint(x: 100, y: 192),
                BandMapPoint(x: 100, y: 132),
                BandMapPoint(x: 164, y: 132),
                BandMapPoint(x: 164, y: 52)
            ]
        ),
        DemoStep(
            state: NavState(
                isActive: true, isDemo: true, maneuver: .left,
                distanceToTurnMeters: 45, distanceText: "45 m",
                streetName: "Nguyễn Thị Minh Khai", remainingDistanceText: "640 m",
                etaText: "13:20", remainingTimeText: "3 phút",
                progressPercent: 74, speedKmh: 18
            ),
            user: BandMapPoint(x: 104, y: 202),
            turn: BandMapPoint(x: 100, y: 118),
            points: [
                BandMapPoint(x: 112, y: 254),
                BandMapPoint(x: 104, y: 202),
                BandMapPoint(x: 100, y: 118),
                BandMapPoint(x: 46, y: 86),
                BandMapPoint(x: 34, y: 34)
            ]
        ),
        DemoStep(
            state: NavState(
                isActive: true, isArrived: true, isDemo: true, maneuver: .arrive,
                distanceToTurnMeters: 0, distanceText: "0 m",
                streetName: "Nhà thờ Đức Bà", remainingDistanceText: "0 m",
                etaText: "13:19", remainingTimeText: "Đã đến",
                progressPercent: 100, speedKmh: 0
            ),
            user: BandMapPoint(x: 100, y: 136),
            turn: BandMapPoint(x: 100, y: 136),
            points: [
                BandMapPoint(x: 100, y: 232),
                BandMapPoint(x: 100, y: 136)
            ]
        )
    ]
}

extension NavigationManager: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            self.userCoordinate = loc.coordinate
            if self.activeRoute != nil {
                self.updateProgress(from: loc)
            }
        }
    }
}
