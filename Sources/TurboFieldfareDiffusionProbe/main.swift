import Foundation
import TurboFieldfare

struct ProbeRequest: Codable {
    let id: String?
    let prompt_tokens: [Int32]
    let canvas_tokens: [Int32]
    let mask_rows: [Int]
    let candidate_token_ids: [[Int32]]
    let top_k: Int?
    let reuse_prefix: Bool?
}

struct ProbeResponse: Codable {
    let id: String?
    let readout: RealForwardRunner.DiffusionCanvasReadout
}

@main
struct TurboFieldfareDiffusionProbe {
    static func main() async throws {
        var modelPath: String?
        var slots = 16
        var chunkTokens = 256
        var maxContext = 4096

        var i = 1
        let args = CommandLine.arguments
        while i < args.count {
            switch args[i] {
            case "--model":
                i += 1; modelPath = args[i]
            case "--expert-cache-slots":
                i += 1; slots = Int(args[i]) ?? 16
            case "--prefill-chunk-tokens":
                i += 1; chunkTokens = Int(args[i]) ?? 256
            case "--max-context":
                i += 1; maxContext = Int(args[i]) ?? 4096
            default:
                FileHandle.standardError.write(Data("Unknown arg: \(args[i])\n".utf8))
                exit(2)
            }
            i += 1
        }

        guard let modelPath else {
            FileHandle.standardError.write(Data("Usage: TurboFieldfareDiffusionProbe --model <dir> [--expert-cache-slots 16|128] [--prefill-chunk-tokens 256] [--max-context 4096]\n".utf8))
            exit(2)
        }

        let runtimeConfig = RuntimeConfiguration(
            expertCacheSlots: slots,
            prefillEnabled: true,
            prefillChunkTokens: chunkTokens,
            forceLogitsHead: true)

        let ctx = try MetalContext()
        let model = try Model.load(
            directoryURL: URL(fileURLWithPath: modelPath),
            device: ctx.device,
            streamingMode: .pread(slotCount: runtimeConfig.expertCacheSlots),
            expertCachePolicy: runtimeConfig.modelExpertCachePolicy,
            integrityPolicy: .fullSha256)
        let runner = try RealForwardRunner(
            model: model,
            context: ctx,
            maxContext: maxContext,
            runtimeConfiguration: runtimeConfig)

        FileHandle.standardError.write(Data("TurboFieldfareDiffusionProbe ready (slots=\(slots), chunk=\(chunkTokens), maxContext=\(maxContext))\n".utf8))

        let decoder = JSONDecoder()
        let encoder = JSONEncoder()
        while let line = readLine() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }
            let req = try decoder.decode(ProbeRequest.self, from: Data(trimmed.utf8))
            let readout = try await runner.readDiffusionCanvas(
                promptTokens: req.prompt_tokens,
                canvasTokens: req.canvas_tokens,
                maskRows: req.mask_rows,
                candidateTokenIDs: req.candidate_token_ids,
                config: runtimeConfig.prefillConfig,
                topK: req.top_k ?? 8,
                reusePrefix: req.reuse_prefix ?? true)
            let resp = ProbeResponse(id: req.id, readout: readout)
            let outData = try encoder.encode(resp)
            FileHandle.standardOutput.write(outData)
            FileHandle.standardOutput.write(Data("\n".utf8))
            fflush(stdout)
        }
    }
}
