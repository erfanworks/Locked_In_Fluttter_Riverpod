import Flutter
import UIKit
import FamilyControls
import ManagedSettings
import DeviceActivity
import SwiftUI
import UserNotifications
import FirebaseCore

private let shieldChannelName = "com.lockedinlimited.locked_in/shield"
private let appGroupId = "group.com.lockedinlimited.locked_in"
private let selectionKey = "locked_apps_selection"
private let lockUntilKey = "lock_until_timestamp"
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
    FirebaseApp.configure()
    UIApplication.shared.registerForRemoteNotifications()

    // Fallback: clear an expired shield whenever the app becomes active
    NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      self?.unlockIfExpired()
    }

    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // MARK: - Silent push (APNs)

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    print("Failed to register for remote notifications: \(error.localizedDescription)")
  }

  override func application(
    _ application: UIApplication,
    didReceiveRemoteNotification userInfo: [AnyHashable: Any],
    fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
  ) {
    // Clear the shield natively even if Flutter isn't running
    unlockIfExpired()
    super.application(
      application,
      didReceiveRemoteNotification: userInfo,
      fetchCompletionHandler: completionHandler
    )
  }

  private func unlockIfExpired() {
    let defaults = UserDefaults(suiteName: appGroupId)
    guard let lockUntil = defaults?.object(forKey: lockUntilKey) as? Date else { return }
    if Date() >= lockUntil {
      store.shield.applications = nil
      store.shield.applicationCategories = nil
      DeviceActivityCenter().stopMonitoring([activityName])
      defaults?.removeObject(forKey: lockUntilKey)
    }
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
    registrar.register(SelectedAppsViewFactory(), withId: "locked_in/selected_apps")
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

    // Shared with the silent-push handler so it knows when to clear the shield
    UserDefaults(suiteName: appGroupId)?.set(end, forKey: lockUntilKey)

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
    UserDefaults(suiteName: appGroupId)?.removeObject(forKey: lockUntilKey)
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

// MARK: - Selected apps native view (Flutter PlatformView)

private final class SelectedAppsViewFactory: NSObject, FlutterPlatformViewFactory {
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    let mode = (args as? [String: Any])?["mode"] as? String ?? "list"
    return SelectedAppsPlatformView(frame: frame, mode: mode)
  }
}

private final class SelectedAppsPlatformView: NSObject, FlutterPlatformView {
  private let host: UIHostingController<SelectedAppsContent>

  init(frame: CGRect, mode: String) {
    host = UIHostingController(rootView: SelectedAppsContent(mode: mode))
    host.view.backgroundColor = .clear
    host.view.overrideUserInterfaceStyle = .light
    host.view.frame = frame
    super.init()
  }

  func view() -> UIView { host.view }
}

private struct SelectedAppsContent: View {
  let mode: String
  private let selection: FamilyActivitySelection
  private let textColor = Color(red: 0x37/255.0, green: 0x37/255.0, blue: 0x37/255.0)
  private let primary = Color(red: 0xFE/255.0, green: 0x5A/255.0, blue: 0x4E/255.0)

  init(mode: String) {
    self.mode = mode
    let defaults = UserDefaults(suiteName: appGroupId)
    if let data = defaults?.data(forKey: selectionKey),
       let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
      selection = s
    } else {
      selection = FamilyActivitySelection()
    }
  }

  var body: some View {
    Group {
      switch mode {
      case "icon": iconView
      case "title": titleView
      case "tileIcon": tileIconView
      case "tileName": tileNameView
      default: listView
      }
    }
    .environment(\.colorScheme, .light)
  }

  @ViewBuilder private var iconView: some View {
    if let t = selection.applicationTokens.first {
      Label(t).labelStyle(.iconOnly).scaleEffect(3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    } else if let c = selection.categoryTokens.first {
      Label(c).labelStyle(.iconOnly).scaleEffect(3)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }

  @ViewBuilder private var titleView: some View {
    HStack(spacing: 6) {
      if let t = selection.applicationTokens.first {
        Label(t).labelStyle(.titleOnly).colorMultiply(textColor)
      } else if let c = selection.categoryTokens.first {
        Label(c).labelStyle(.titleOnly).colorMultiply(textColor)
      }
      Text("is locked")
    }
    .font(.system(size: 22, weight: .bold))
    .foregroundColor(textColor)
    .frame(maxWidth: .infinity)
  }

  @ViewBuilder private var tileIconView: some View {
    if let t = selection.applicationTokens.first {
      Label(t).labelStyle(.iconOnly).scaleEffect(1.4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    } else if let c = selection.categoryTokens.first {
      Label(c).labelStyle(.iconOnly).scaleEffect(1.4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }

  @ViewBuilder private var tileNameView: some View {
    Group {
      if let t = selection.applicationTokens.first {
        Label(t).labelStyle(.titleOnly).colorMultiply(textColor)
      } else if let c = selection.categoryTokens.first {
        Label(c).labelStyle(.titleOnly).colorMultiply(textColor)
      }
    }
    .font(.system(size: 15, weight: .semibold))
    .foregroundColor(textColor)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var listView: some View {
    VStack(spacing: 10) {
      ForEach(Array(selection.applicationTokens), id: \.self) { token in
        row { Label(token) }
      }
      ForEach(Array(selection.categoryTokens), id: \.self) { token in
        row { Label(token) }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
  }

  private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
    HStack {
      content()
        .font(.system(size: 14, weight: .semibold))
        .foregroundColor(textColor)
      Spacer()
      HStack(spacing: 4) {
        Image(systemName: "lock.fill").font(.system(size: 10))
        Text("Locked").font(.system(size: 11, weight: .semibold))
      }
      .foregroundColor(primary)
      .padding(.horizontal, 10)
      .padding(.vertical, 4)
      .background(Capsule().fill(primary.opacity(0.1)))
    }
    .padding(.horizontal, 14)
    .frame(height: 52)
    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
    .overlay(
      RoundedRectangle(cornerRadius: 12)
        .stroke(Color(red: 0xEE/255.0, green: 0xEE/255.0, blue: 0xEE/255.0), lineWidth: 1)
    )
  }
}
