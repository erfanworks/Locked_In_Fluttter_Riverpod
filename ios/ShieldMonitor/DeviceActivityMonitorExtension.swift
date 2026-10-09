import DeviceActivity
import ManagedSettings

let store = ManagedSettingsStore()

// Class name must match NSExtensionPrincipalClass in this target's Info.plist
class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        store.shield.applications = nil
        store.shield.applicationCategories = nil
    }
}