import CoreLocation
import Foundation

final class ServicoLocalizacao: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var coordenada: CLLocationCoordinate2D?
    @Published private(set) var mensagem: String?

    private let manager = CLLocationManager()
    private var pediu = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }

    func pedir() {
        guard !pediu else { return }
        pediu = true
        mensagem = "Aguardando GPS…"
        manager.requestWhenInUseAuthorization()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            mensagem = "Aguardando GPS…"
            manager.requestLocation()
        case .denied, .restricted:
            mensagem = "Localização negada. A amostra segue sem GPS."
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let local = locations.last else { return }
        coordenada = local.coordinate
        mensagem = "Coordenada recebida."
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if coordenada == nil {
            mensagem = "Não foi possível obter o GPS. A amostra será salva sem coordenadas."
        }
    }
}
