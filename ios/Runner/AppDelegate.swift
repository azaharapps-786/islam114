import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let headingStream = TrueHeadingStream()
  private var headingChannel: FlutterEventChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "Islam114TrueHeading") {
      let channel = FlutterEventChannel(
        name: "islam114/true_heading", binaryMessenger: registrar.messenger()
      )
      channel.setStreamHandler(headingStream)
      headingChannel = channel
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

private final class TrueHeadingStream: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private var sink: FlutterEventSink?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError? {
    guard CLLocationManager.headingAvailable() else {
      events(nil)
      events(FlutterEndOfEventStream)
      return nil
    }
    sink = events
    manager.delegate = self
    manager.headingFilter = 1
    let orientation = UIDevice.current.orientation
    switch orientation {
    case .portraitUpsideDown: manager.headingOrientation = .portraitUpsideDown
    case .landscapeLeft: manager.headingOrientation = .landscapeLeft
    case .landscapeRight: manager.headingOrientation = .landscapeRight
    default: manager.headingOrientation = .portrait
    }
    manager.startUpdatingHeading()
    // True north requires a location fix. The Flutter flow obtains permission first.
    let status = CLLocationManager.authorizationStatus()
    if status == .authorizedWhenInUse || status == .authorizedAlways {
      manager.desiredAccuracy = kCLLocationAccuracyKilometer
      manager.requestLocation()
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    manager.stopUpdatingHeading()
    manager.delegate = nil
    sink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
    if heading.headingAccuracy >= 0 && heading.trueHeading >= 0 {
      sink?(heading.trueHeading)
    } else {
      sink?(nil)
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {}
  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
