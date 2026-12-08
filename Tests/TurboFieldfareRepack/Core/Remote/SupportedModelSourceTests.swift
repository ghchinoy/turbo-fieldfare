import Foundation
import Testing
import TurboFieldfareRepackCore

@Suite
struct SupportedModelSourceTests {
    @Test func presetsAndDescriptorsExposeGemma4AndMedGemma2() {
        #expect(SupportedModelPreset.allCases == [.gemma4, .medgemma2])
        #expect(SupportedModelPreset(rawValue: "gemma4") == .gemma4)
        #expect(SupportedModelPreset(rawValue: "medgemma2") == .medgemma2)
        #expect(SupportedModelPreset(rawValue: "unknown") == nil)

        #expect(SupportedModelSource.allDescriptors == [
            SupportedModelSource.gemma4,
            SupportedModelSource.medgemma2,
        ])
        #expect(SupportedModelSource.descriptor(for: .gemma4) == SupportedModelSource.gemma4)
        #expect(SupportedModelSource.descriptor(for: .medgemma2) == SupportedModelSource.medgemma2)

        let gemma4 = SupportedModelSource.gemma4
        #expect(gemma4.preset == .gemma4)
        #expect(gemma4.displayName == "Gemma 4 26B-A4B IT 4-bit")
        #expect(gemma4.repoID == "mlx-community/gemma-4-26b-a4b-it-4bit")
        #expect(gemma4.revision == "0d77464eeb233a2da68ebf9d7dc4edaac7db956d")
        #expect(
            gemma4.sourceIndexSHA256
                == "bf198c9f5ea6462addca1966e5dd669c407537a876e82cf06db9084c5c850b13")
        #expect(gemma4.approximateDownloadBytes == 14_620_479_420)
        #expect(gemma4.installedBytes == 14_291_921_884)
        #expect(gemma4.reserveBytes == 1_073_741_824)
        #expect(gemma4.supportsVisionCompanion)

        let medgemma2 = SupportedModelSource.medgemma2
        #expect(medgemma2.preset == .medgemma2)
        #expect(medgemma2.displayName == "MedGemma 2 26B-A4B IT 4-bit")
        #expect(medgemma2.repoID == "nativ-community/medgemma-2-26B-A4B-it-4bit")
        #expect(medgemma2.revision == "399439b15050517423968583d61dbaed2d640a5a")
        #expect(
            medgemma2.sourceIndexSHA256
                == "2e483aeaacb5f0062a6da90aec0cdfff5eb3cb7631dc78c0d2f2d35b1b422c53")
        #expect(medgemma2.approximateDownloadBytes == 14_620_479_420)
        #expect(medgemma2.installedBytes == 14_291_922_618)
        #expect(medgemma2.reserveBytes == 1_073_741_824)
        #expect(!medgemma2.supportsVisionCompanion)
    }

    @Test func legacyStaticDefaultsDelegateToGemma4() {
        let gemma4 = SupportedModelSource.gemma4
        #expect(SupportedModelSource.displayName == gemma4.displayName)
        #expect(SupportedModelSource.repoID == gemma4.repoID)
        #expect(SupportedModelSource.revision == gemma4.revision)
        #expect(SupportedModelSource.sourceIndexSHA256 == gemma4.sourceIndexSHA256)
        #expect(SupportedModelSource.approximateDownloadBytes == gemma4.approximateDownloadBytes)
        #expect(SupportedModelSource.installedBytes == gemma4.installedBytes)
        #expect(SupportedModelSource.reserveBytes == gemma4.reserveBytes)

        let output = URL(fileURLWithPath: "/tmp/gemma4.gturbo")
        let legacyOptions = SupportedModelSource.installOptions(
            outputDirectory: output,
            overwrite: true,
            token: "test-token",
            resume: true)
        let descriptorOptions = gemma4.installOptions(
            outputDirectory: output,
            overwrite: true,
            token: "test-token",
            resume: true)
        #expect(legacyOptions.repoID == descriptorOptions.repoID)
        #expect(legacyOptions.revision == descriptorOptions.revision)
        #expect(legacyOptions.outputDir == descriptorOptions.outputDir)
        #expect(legacyOptions.token == descriptorOptions.token)
        #expect(legacyOptions.requireKnownSource == descriptorOptions.requireKnownSource)
        #expect(legacyOptions.minFreeReserveBytes == descriptorOptions.minFreeReserveBytes)
        #expect(legacyOptions.overwrite == descriptorOptions.overwrite)
        #expect(legacyOptions.resume == descriptorOptions.resume)
    }

    @Test func medgemma2InstallOptionsPinRepoRevisionAndKnownSource() {
        let output = URL(fileURLWithPath: "/tmp/medgemma2.gturbo")
        let options = SupportedModelSource.medgemma2.installOptions(
            outputDirectory: output,
            overwrite: false,
            token: "med-token",
            resume: true)

        #expect(options.repoID == SupportedModelSource.medgemma2.repoID)
        #expect(options.revision == SupportedModelSource.medgemma2.revision)
        #expect(options.outputDir == output.path)
        #expect(options.token == "med-token")
        #expect(options.requireKnownSource)
        #expect(options.minFreeReserveBytes == SupportedModelSource.medgemma2.reserveBytes)
        #expect(!options.overwrite)
        #expect(options.resume)
    }

    @Test func sourceFingerprintResolvesBothSupportedModelsAndRejectsUnknown() {
        #expect(SourceFingerprint.knownFingerprints.count == SupportedModelSource.allDescriptors.count)
        #expect(
            SourceFingerprint.modelID(forIndexSha256: SupportedModelSource.gemma4.sourceIndexSHA256)
                == SupportedModelSource.gemma4.repoID)
        #expect(
            SourceFingerprint.modelID(forIndexSha256: SupportedModelSource.medgemma2.sourceIndexSHA256)
                == SupportedModelSource.medgemma2.repoID)
        #expect(
            SourceFingerprint.modelID(forIndexSha256: String(repeating: "0", count: 64))
                == nil)
    }
}
