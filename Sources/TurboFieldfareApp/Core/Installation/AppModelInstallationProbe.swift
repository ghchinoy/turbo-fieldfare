import Foundation
import TurboFieldfare

public enum AppModelInstallationStatus: Equatable, Sendable {
    case missing
    case partial(String)
    case complete
}

public enum AppModelInstallationProbe {
    public static func status(
        at directory: URL,
        descriptor: AppModelInstallDescriptor = .default
    ) -> AppModelInstallationStatus {
        probe(at: directory, matchingAny: [descriptor]).status
    }

    public static func status(
        at directory: URL,
        matchingAny descriptors: [AppModelInstallDescriptor]
    ) -> AppModelInstallationStatus {
        probe(at: directory, matchingAny: descriptors).status
    }

    public static func matchedDescriptor(
        at directory: URL,
        in descriptors: [AppModelInstallDescriptor] = AppModelInstallDescriptor.supportedTextModels
    ) -> AppModelInstallDescriptor? {
        probe(at: directory, matchingAny: descriptors).matched
    }

    private static func probe(
        at directory: URL,
        matchingAny descriptors: [AppModelInstallDescriptor]
    ) -> (status: AppModelInstallationStatus, matched: AppModelInstallDescriptor?) {
        let directory = directory.standardizedFileURL
        let manifestURL = directory.appendingPathComponent("manifest.json")
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            return (.missing, nil)
        }

        do {
            let manifest = try ManifestReader.load(directoryURL: directory, expecting: .gemma4_26B_A4B)
            guard let matched = descriptors.first(where: {
                "sha256:" + $0.sourceIndexSHA256 == manifest.sourceSnapshotHash
            }) else {
                if descriptors.count == 1 {
                    return (.partial("installed checkpoint does not match \(descriptors[0].displayName)"), nil)
                }
                if descriptors.isEmpty {
                    return (.partial("installed checkpoint does not match any supported model"), nil)
                }
                let names = descriptors.map(\.displayName).joined(separator: " or ")
                return (.partial("installed checkpoint does not match any supported model (\(names))"), nil)
            }
            let layout = directory.appendingPathComponent("packed_experts/layout.json")
            guard FileManager.default.fileExists(atPath: layout.path) else {
                return (.partial("packed_experts/layout.json is missing"), nil)
            }
            let receipt = try VerifiedInstallReceiptReader.load(directoryURL: directory)
            let manifestHash = try Sha256Verifier.hashFile(at: manifestURL, chunkBytes: 65_536)
            try VerifiedInstallReceiptReader.validateManifestBinding(
                receipt,
                directoryURL: directory,
                manifestSha256: manifestHash)
            return (.complete, matched)
        } catch {
            return (.partial("\(error)"), nil)
        }
    }
}
