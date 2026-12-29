import CoreLocation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let compass = Compass()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    UNUserNotificationCenter.current().delegate = self
    if let registrar = registrar(forPlugin: "AlSafaNative") {
      let channel = FlutterMethodChannel(name: "alsafa/native", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { [weak self] call, result in self?.handle(call, result) }
      FlutterEventChannel(name: "alsafa/compass", binaryMessenger: registrar.messenger()).setStreamHandler(compass)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "schedule":
      center.removeAllPendingNotificationRequests()
      for alarm in (args?["alarms"] as? [[String: Any]]) ?? [] { add(alarm) }
      result(nil)
    case "test":
      if let alarm = args?["alarm"] as? [String: Any] { add(alarm) }
      result(nil)
    case "requestNotifications":
      center.requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
        DispatchQueue.main.async { result(ok) }
      }
    case "status":
      center.getNotificationSettings { s in
        DispatchQueue.main.async {
          result(["notifications": s.authorizationStatus == .authorized, "exact": true, "battery": true])
        }
      }
    case "openSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
      result(nil)
    case "filesDir":
      result(NSSearchPathForDirectoriesInDomains(.applicationSupportDirectory, .userDomainMask, true).first)
    case "pickAudio", "stopAdhan":
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func add(_ alarm: [String: Any]) {
    guard let id = alarm["id"] as? Int, let time = alarm["time"] as? NSNumber else { return }
    let delay = time.doubleValue / 1000 - Date().timeIntervalSince1970
    if delay <= 0 { return }
    let content = UNMutableNotificationContent()
    content.title = alarm["title"] as? String ?? ""
    content.body = alarm["body"] as? String ?? ""
    if alarm["sound"] as? Bool == true { content.sound = .default }
    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(identifier: "prayer-\(id)", content: content, trigger: trigger))
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .list, .sound])
    } else {
      completionHandler([.alert, .sound])
    }
  }
}

class Compass: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private var sink: FlutterEventSink?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    if !CLLocationManager.headingAvailable() {
      return FlutterError(code: "no_sensor", message: "No compass", details: nil)
    }
    sink = events
    manager.delegate = self
    manager.startUpdatingLocation()  // needed for true north
    manager.startUpdatingHeading()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    manager.stopUpdatingHeading()
    manager.stopUpdatingLocation()
    sink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
    let heading = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
    sink?(["heading": heading, "accurate": h.headingAccuracy >= 0 && h.headingAccuracy < 25])
    manager.stopUpdatingLocation()
  }
}
