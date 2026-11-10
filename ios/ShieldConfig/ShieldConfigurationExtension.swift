import ManagedSettings
import ManagedSettingsUI
import UIKit

class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        return buildConfiguration(name: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        return buildConfiguration(name: application.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        return buildConfiguration(name: webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        return buildConfiguration(name: webDomain.domain)
    }

    private func buildConfiguration(name: String?) -> ShieldConfiguration {
        let target: String
        if let name = name, !name.isEmpty {
            target = "'\(name)'"
        } else {
            target = "this app"
        }

        return ShieldConfiguration(
            backgroundBlurStyle: .none,
            backgroundColor: .white,
            icon: UIImage(named: "ShieldLock"),
            title: ShieldConfiguration.Label(
                text: "Locked In 🔒",
                color: UIColor { trait in
                    trait.userInterfaceStyle == .dark
                        ? UIColor.white
                        : UIColor(red: 0x37/255.0, green: 0x37/255.0, blue: 0x37/255.0, alpha: 1.0)
                }
            ),
            subtitle: ShieldConfiguration.Label(
                text: "You've temporarily locked \(target) to stay focused on your goals.",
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
