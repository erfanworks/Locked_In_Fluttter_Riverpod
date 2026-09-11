import Flutter
import UIKit
import FamilyControls
import ManagedSettings
import DeviceActivity
import SwiftUI

private let shieldChannelName = "com.lockedinlimited.locked_in/shield"
private let appGroupId = "group.com.lockedinlimited.locked_in"
private let selectionKey = "locked_apps_selection"
private let activityName = DeviceActivityName("com.lockedinlimited.locked_in.lockSession")

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

  private let store = ManagedSettingsStore()
  private let center = AuthorizationCenter.shared
  private var pendingPickerResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

   guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ShieldChannel") else {
     return
   }
   let channel = FlutterMethodChannel(
     name: shieldChannelName,
     binaryMessenger: registrar.messenger()
   )
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "requestAuthorization":
      requestAuthorization(result: result)
    case "isAuthorized":
      result(center.authorizationStatus == .approved)
    case "showAppPicker":
      showAppPicker(result: result)
    case "lockApps":
      guard let args = call.arguments as? [String: Any],
            let durationMinutes = args["durationMinutes"] as? Int else {
        result(FlutterError(code: "BAD_ARGS", message: "durationMinutes required", details: nil))
        return
      }
      lockApps(durationMinutes: durationMinutes, result: result)
    case "unlockApps":
      unlockApps(result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func requestAuthorization(result: @escaping FlutterResult) {
    Task {
      do {
        try await center.requestAuthorization(for: .individual)
        result(true)
      } catch {
        result(FlutterError(code: "AUTH_FAILED", message: error.localizedDescription, details: nil))
      }
    }
  }

private func showAppPicker(result: @escaping FlutterResult) {
    guard let topVC = topViewController() else {
      result(FlutterError(code: "NO_VC", message: "No root view controller found", details: nil))
      return
    }

    var selection = loadSelection() ?? FamilyActivitySelection()

    let picker = FamilyActivityPickerView(selection: selection) { [weak self] newSelection in
      self?.saveSelection(newSelection)
      topVC.dismiss(animated: true) {
        result([
          "apps": newSelection.applicationTokens.count,
          "categories": newSelection.categoryTokens.count
        ])
      }
    }
    let hosting = UIHostingController(rootView: picker)
    hosting.modalPresentationStyle = .formSheet
    topVC.present(hosting, animated: true)
}

  private func lockApps(durationMinutes: Int, result: @escaping FlutterResult) {
    guard let selection = loadSelection() else {
      result(FlutterError(code: "NO_SELECTION", message: "No apps selected", details: nil))
      return
    }

    store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
    store.shield.applicationCategories = selection.categoryTokens.isEmpty
      ? nil
      : ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)

    let now = Date()
    let end = Calendar.current.date(byAdding: .minute, value: durationMinutes, to: now) ?? now

    let startComp = Calendar.current.dateComponents([.hour, .minute, .second], from: now)
    let endComp = Calendar.current.dateComponents([.hour, .minute, .second], from: end)
    let schedule = DeviceActivitySchedule(
      intervalStart: startComp,
      intervalEnd: endComp,
      repeats: false
    )

    let deviceActivityCenter = DeviceActivityCenter()
    do {
      try deviceActivityCenter.startMonitoring(activityName, during: schedule)
      result(true)
    } catch {
      result(FlutterError(code: "MONITOR_FAILED", message: error.localizedDescription, details: nil))
    }
  }

  private func unlockApps(result: @escaping FlutterResult) {
    store.shield.applications = nil
    store.shield.applicationCategories = nil
    DeviceActivityCenter().stopMonitoring([activityName])
    result(true)
  }

  private func saveSelection(_ selection: FamilyActivitySelection) {
    let defaults = UserDefaults(suiteName: appGroupId)
    if let data = try? JSONEncoder().encode(selection) {
      defaults?.set(data, forKey: selectionKey)
    }
  }

  private func loadSelection() -> FamilyActivitySelection? {
    let defaults = UserDefaults(suiteName: appGroupId)
    guard let data = defaults?.data(forKey: selectionKey) else { return nil }
    return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
  }

  private func topViewController() -> UIViewController? {
    guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
          let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
      return nil
    }
    var top = root
    while let presented = top.presentedViewController {
      top = presented
    }
    return top
  }
}

private struct FamilyActivityPickerView: View {
  @State var selection: FamilyActivitySelection
  let onDone: (FamilyActivitySelection) -> Void

  var body: some View {
    NavigationView {
      FamilyActivityPicker(selection: $selection)
        .navigationBarItems(trailing: Button("Done") {
          onDone(selection)
        })
    }
  }
}
