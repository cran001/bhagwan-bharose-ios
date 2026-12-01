import CoreLocation
import Foundation

public enum GeocodeResult: Sendable {
    case success(latitude: Double, longitude: Double, displayName: String)
    case noMatch
    case networkError
    case unavailable
}

public struct LocationCoordinateFix: Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

@MainActor
public final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var locationContinuation: CheckedContinuation<LocationCoordinateFix?, Never>?
    private var authContinuation: CheckedContinuation<Bool, Never>?

    public override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    public var authorizationStatus: CLAuthorizationStatus {
        manager.authorizationStatus
    }

    public var isAuthorized: Bool {
        let status = manager.authorizationStatus
        return status == .authorizedWhenInUse || status == .authorizedAlways
    }

    public func requestWhenInUseAuthorization() async -> Bool {
        if isAuthorized { return true }
        let current = manager.authorizationStatus
        if current == .denied || current == .restricted {
            return false
        }
        return await withCheckedContinuation { continuation in
            self.authContinuation = continuation
            manager.requestWhenInUseAuthorization()
        }
    }

    public func getCurrentLocation() async -> LocationCoordinateFix? {
        guard isAuthorized else { return nil }
        if let cached = manager.location,
           abs(cached.timestamp.timeIntervalSinceNow) < 600 {
            return LocationCoordinateFix(
                latitude: cached.coordinate.latitude,
                longitude: cached.coordinate.longitude
            )
        }

        return await withCheckedContinuation { continuation in
            self.locationContinuation = continuation
            manager.requestLocation()
        }
    }

    public func coordinatesToCity(latitude: Double, longitude: Double) async -> String? {
        let geocoder = CLGeocoder()
        let location = CLLocation(latitude: latitude, longitude: longitude)
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            guard let place = placemarks.first else { return nil }
            let parts = [place.locality, place.administrativeArea, place.country]
                .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            return parts.isEmpty ? nil : parts.prefix(2).joined(separator: ", ")
        } catch {
            return nil
        }
    }

    public func cityToCoordinates(_ city: String) async -> GeocodeResult {
        let trimmed = city.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .noMatch }
        let geocoder = CLGeocoder()
        do {
            let placemarks = try await geocoder.geocodeAddressString(trimmed)
            guard let place = placemarks.first, let loc = place.location else {
                return .noMatch
            }
            let display = [place.locality ?? place.name, place.country]
                .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: ", ")
            return .success(
                latitude: loc.coordinate.latitude,
                longitude: loc.coordinate.longitude,
                displayName: display.isEmpty ? trimmed : display
            )
        } catch let error as CLError {
            if error.code == .network {
                return .networkError
            }
            return .noMatch
        } catch {
            return .unavailable
        }
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor [weak self] in
            guard let self, let continuation = self.authContinuation else { return }
            if status != .notDetermined {
                self.authContinuation = nil
                continuation.resume(returning: status == .authorizedWhenInUse || status == .authorizedAlways)
            }
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let fix = locations.last.map {
            LocationCoordinateFix(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
        }
        Task { @MainActor [weak self] in
            guard let self, let continuation = self.locationContinuation else { return }
            self.locationContinuation = nil
            continuation.resume(returning: fix)
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor [weak self] in
            guard let self, let continuation = self.locationContinuation else { return }
            self.locationContinuation = nil
            continuation.resume(returning: nil)
        }
    }
}
