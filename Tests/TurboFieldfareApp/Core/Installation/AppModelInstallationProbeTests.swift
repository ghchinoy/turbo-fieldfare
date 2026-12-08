import Foundation
import Testing
@testable import TurboFieldfareAppCore

@Suite struct AppModelInstallationProbeTests {
    @Test func storageMetricsUseMetadataAndExcludeSymlinks() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("storage-metrics-\(UUID())", isDirectory: true)
        let nested = root.appendingPathComponent("nested", isDirectory: true)
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data("abc".utf8).write(to: root.appendingPathComponent("a"))
        try Data("12345".utf8).write(to: nested.appendingPathComponent("b"))
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("alias"),
            withDestinationURL: nested.appendingPathComponent("b"))

        let metrics = try AppModelStorageMetrics.measure(at: root)
        #expect(metrics.logicalBytes == 8)
        #expect(metrics.allocatedBytes >= metrics.logicalBytes)
        #expect(metrics.availableBytes != nil)
    }

    @Test func missingDirectoryIsMissing() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("turbofieldfare-missing-\(UUID().uuidString).gturbo")
        #expect(AppModelInstallationProbe.status(at: url) == .missing)
    }

    @Test func manifestWithoutFinalMetadataIsPartial() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("turbofieldfare-partial-\(UUID().uuidString).gturbo")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("{}".utf8).write(to: url.appendingPathComponent("manifest.json"))
        guard case .partial = AppModelInstallationProbe.status(at: url) else {
            Issue.record("expected partial status")
            return
        }
    }

    @Test func validBoundedMetadataIsComplete() throws {
        let url = try makeCompleteModelInstall("probe")
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(AppModelInstallationProbe.status(at: url) == .complete)
    }

    @Test func loadFailureFixturePassesProbeButOmitsResidentWeights() throws {
        let output = try makeCompleteModelInstall("load-failure")
        defer { try? FileManager.default.removeItem(at: output) }
        #expect(AppModelInstallationProbe.status(at: output) == .complete)
        #expect(!FileManager.default.fileExists(
            atPath: output.appendingPathComponent("model_weights.bin").path))
    }

    @Test func receiptBoundToDifferentPathIsPartial() throws {
        let url = try makeCompleteModelInstall("wrong-path")
        defer { try? FileManager.default.removeItem(at: url) }
        let receiptURL = url.appendingPathComponent("verified-install.json")
        var receipt = try JSONSerialization.jsonObject(with: Data(contentsOf: receiptURL)) as! [String: Any]
        receipt["modelDirectoryPath"] = "/different/model.gturbo"
        try JSONSerialization.data(withJSONObject: receipt, options: [.sortedKeys]).write(to: receiptURL)
        guard case .partial = AppModelInstallationProbe.status(at: url) else {
            Issue.record("expected partial status")
            return
        }
    }

    @Test func differentCheckpointIsPartial() throws {
        let url = try makeCompleteModelInstall("wrong-checkpoint")
        defer { try? FileManager.default.removeItem(at: url) }
        let descriptor = AppModelInstallDescriptor(
            displayName: "different",
            repoID: "example/different",
            revision: "revision",
            sourceIndexSHA256: String(repeating: "f", count: 64),
            approximateDownloadBytes: 1,
            installedBytes: 1,
            rangeStagingBytes: 1,
            reserveBytes: 1)
        guard case .partial = AppModelInstallationProbe.status(at: url, descriptor: descriptor) else {
            Issue.record("expected checkpoint mismatch to be partial")
            return
        }
    }

    @Test func medgemma2MatchesSupportedTextModelsButStillFailsStrictDefaultProbe() throws {
        let medgemmaURL = try makeCompleteModelInstall("medgemma2-probe", descriptor: .medgemma2)
        let gemma4URL = try makeCompleteModelInstall("gemma4-probe", descriptor: .default)
        defer {
            try? FileManager.default.removeItem(at: medgemmaURL)
            try? FileManager.default.removeItem(at: gemma4URL)
        }

        #expect(
            AppModelInstallationProbe.status(
                at: medgemmaURL,
                matchingAny: AppModelInstallDescriptor.supportedTextModels) == .complete)
        #expect(AppModelInstallationProbe.matchedDescriptor(at: medgemmaURL) == .medgemma2)
        #expect(AppModelInstallationProbe.status(at: medgemmaURL, descriptor: .medgemma2) == .complete)
        #expect(AppModelInstallationProbe.matchedDescriptor(at: gemma4URL) == .default)
        #expect(
            AppModelInstallationProbe.status(at: medgemmaURL)
                == .partial("installed checkpoint does not match Gemma 4 26B-A4B IT 4-bit"))

        let missingURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("turbofieldfare-missing-any-\(UUID().uuidString).gturbo")
        #expect(
            AppModelInstallationProbe.status(
                at: missingURL,
                matchingAny: AppModelInstallDescriptor.supportedTextModels) == .missing)
        #expect(AppModelInstallationProbe.matchedDescriptor(at: missingURL) == nil)

        let unknownDescriptor = AppModelInstallDescriptor(
            displayName: "Unknown Model",
            repoID: "example/unknown",
            revision: "rev",
            sourceIndexSHA256: String(repeating: "e", count: 64),
            approximateDownloadBytes: 1,
            installedBytes: 1,
            rangeStagingBytes: 1,
            reserveBytes: 1)
        let unknownURL = try makeCompleteModelInstall("unknown-probe", descriptor: unknownDescriptor)
        defer { try? FileManager.default.removeItem(at: unknownURL) }
        guard case .partial(let reason) = AppModelInstallationProbe.status(
            at: unknownURL,
            matchingAny: AppModelInstallDescriptor.supportedTextModels) else {
            Issue.record("expected unrecognized checkpoint to be partial")
            return
        }
        #expect(reason.contains("Gemma 4 26B-A4B IT 4-bit"))
        #expect(reason.contains("MedGemma 2 26B-A4B IT 4-bit"))
        #expect(AppModelInstallationProbe.matchedDescriptor(at: unknownURL) == nil)
    }
}
