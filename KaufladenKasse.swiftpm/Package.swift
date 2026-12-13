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
            displayVersion: "0.1",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .heart),
            accentColor: .presetColor(.orange),
            capabilities: [
                .camera(purposeString: "Die Kamera wird zum Scannen der Barcodes an der Kasse benutzt.")
            ],
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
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
