import Foundation

public enum SupportedModelPreset: String, CaseIterable, Sendable, Equatable {
    case gemma4 = "gemma4"
    case medgemma2 = "medgemma2"
}

public struct SupportedModelDescriptor: Equatable, Sendable {
    public let preset: SupportedModelPreset
    public let displayName: String
    public let repoID: String
    public let revision: String
    public let sourceIndexSHA256: String
    public let approximateDownloadBytes: UInt64
    public let installedBytes: UInt64
    public let reserveBytes: UInt64
    public let supportsVisionCompanion: Bool

    public init(
        preset: SupportedModelPreset,
        displayName: String,
        repoID: String,
        revision: String,
        sourceIndexSHA256: String,
        approximateDownloadBytes: UInt64,
        installedBytes: UInt64,
        reserveBytes: UInt64,
        supportsVisionCompanion: Bool
    ) {
        self.preset = preset
        self.displayName = displayName
        self.repoID = repoID
        self.revision = revision
        self.sourceIndexSHA256 = sourceIndexSHA256
        self.approximateDownloadBytes = approximateDownloadBytes
        self.installedBytes = installedBytes
        self.reserveBytes = reserveBytes
        self.supportsVisionCompanion = supportsVisionCompanion
    }

    public func installOptions(outputDirectory: URL,
                               overwrite: Bool,
                               token: String?,
                               resume: Bool = false)
        -> RemoteStreamingRepackOptions {
        RemoteStreamingRepackOptions(
            repoID: repoID,
            revision: revision,
            outputDir: outputDirectory.path,
            token: token,
            requireKnownSource: true,
            minFreeReserveBytes: reserveBytes,
            overwrite: overwrite,
            resume: resume)
    }
}

public enum SupportedModelSource {
    public static let gemma4 = SupportedModelDescriptor(
        preset: .gemma4,
        displayName: "Gemma 4 26B-A4B IT 4-bit",
        repoID: "mlx-community/gemma-4-26b-a4b-it-4bit",
        revision: "0d77464eeb233a2da68ebf9d7dc4edaac7db956d",
        sourceIndexSHA256:
            "bf198c9f5ea6462addca1966e5dd669c407537a876e82cf06db9084c5c850b13",
        approximateDownloadBytes: 14_620_479_420,
        installedBytes: 14_291_921_884,
        reserveBytes: 1_073_741_824,
        supportsVisionCompanion: true)

    public static let medgemma2 = SupportedModelDescriptor(
        preset: .medgemma2,
        displayName: "MedGemma 2 26B-A4B IT 4-bit",
        repoID: "nativ-community/medgemma-2-26B-A4B-it-4bit",
        revision: "399439b15050517423968583d61dbaed2d640a5a",
        sourceIndexSHA256:
            "2e483aeaacb5f0062a6da90aec0cdfff5eb3cb7631dc78c0d2f2d35b1b422c53",
        approximateDownloadBytes: 14_620_479_420,
        installedBytes: 14_291_922_618,
        reserveBytes: 1_073_741_824,
        supportsVisionCompanion: false)

    public static let allDescriptors: [SupportedModelDescriptor] = [
        gemma4,
        medgemma2,
    ]

    public static func descriptor(for preset: SupportedModelPreset)
        -> SupportedModelDescriptor {
        switch preset {
        case .gemma4: return gemma4
        case .medgemma2: return medgemma2
        }
    }

    public static let displayName = gemma4.displayName
    public static let repoID = gemma4.repoID
    public static let revision = gemma4.revision
    public static let sourceIndexSHA256 = gemma4.sourceIndexSHA256
    public static let approximateDownloadBytes: UInt64 = gemma4.approximateDownloadBytes
    public static let installedBytes: UInt64 = gemma4.installedBytes
    public static let reserveBytes: UInt64 = gemma4.reserveBytes

    public static func installOptions(outputDirectory: URL,
                                      overwrite: Bool,
                                      token: String?,
                                      resume: Bool = false)
        -> RemoteStreamingRepackOptions {
        gemma4.installOptions(
            outputDirectory: outputDirectory,
            overwrite: overwrite,
            token: token,
            resume: resume)
    }
}
