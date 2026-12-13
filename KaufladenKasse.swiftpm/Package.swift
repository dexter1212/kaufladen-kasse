// swift-tools-version: 5.9

import PackageDescription
import AppleProductTypes

let package = Package(
    name: "KaufladenKasse",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "KaufladenKasse",
            targets: ["AppModule"],
            bundleIdentifier: "de.dennis.kaufladenkasse",
            teamIdentifier: "",
            displayVersion: "0.1",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .heart),
            accentColor: .presetColor(.orange),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ],
            capabilities: [
                .camera(purposeString: "Die Kamera wird zum Scannen der Barcodes an der Kasse benutzt."),
                .microphone(purposeString: "Das Mikrofon wird für die Durchsage an der Kasse benutzt.")
            ]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "."
        )
    ]
)
