// Upstream e42f123d (after 2.17.1): the `cfw patch-afsc-lz4-fallback` verb, which upstream adds to
// VPhoneCustomFirmwareDyldSharedCacheVerbsCommand.swift. Registered there by edits/VPhoneCommand.txt.

import ArgumentParser
import FirmwarePatcher
import Foundation

// MARK: - patch-afsc-lz4-fallback

struct VPhoneCustomFirmwarePatchAFSCLZ4FallbackCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "patch-afsc-lz4-fallback",
        abstract: "Route AppleFSCompression LZ4 decmpfs types 15/16 to built-in default type 8 (LZVN)",
    )

    @Argument(
        help: "The guest's /System/Library/Caches/com.apple.dyld directory",
        transform: URL.init(fileURLWithPath:),
    )
    var chunksDirectory: URL

    @Flag(name: .customLong("dry-run"), help: "Report the patch sites without writing")
    var dryRun = false

    @OptionGroup var undo: DyldSharedCacheUndoOptions

    func run() throws {
        var captured = DyldSharedCacheUndoLog()
        do {
            try DyldSharedCacheAFSCLZ4FallbackPatcher.patch(
                chunksDirectory: chunksDirectory,
                dryRun: dryRun,
                captureUndo: undo.captures,
                onUndo: { captured.merge($0) },
                log: VPhoneCustomFirmwareDyldSharedCacheVerbs.stdout,
            )
        } catch {
            do {
                try undo.persist(captured, dryRun: dryRun)
            } catch let persistenceError {
                throw ValidationError("\(error.localizedDescription) Recovery undo could not be saved: \(persistenceError.localizedDescription)")
            }
            throw error
        }
        try undo.persist(captured, dryRun: dryRun)
    }
}
