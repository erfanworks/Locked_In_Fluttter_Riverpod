import ManagedSettings
import ManagedSettingsUI
import UIKit

class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        return buildConfiguration()
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        return buildConfiguration()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        return buildConfiguration()
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        return buildConfiguration()
    }

    private func buildConfiguration() -> ShieldConfiguration {
        return ShieldConfiguration(
            backgroundBlurStyle: .none,
            backgroundColor: .white,
            icon: UIImage(named: "ShieldLock"),
            title: ShieldConfiguration.Label(
                text: "Locked In 🔒",
                color: UIColor(red: 0x37/255.0, green: 0x37/255.0, blue: 0x37/255.0, alpha: 1.0)
            ),
            subtitle: ShieldConfiguration.Label(
                text: "This app is temporarily locked. Stay focused on your goals!",
                color: UIColor(red: 0x67/255.0, green: 0x6E/255.0, blue: 0x79/255.0, alpha: 1.0)
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "GOT IT",
                color: .white
            ),
            primaryButtonBackgroundColor: UIColor(red: 0xFE/255.0, green: 0x5A/255.0, blue: 0x4E/255.0, alpha: 1.0)
        )
    }
}