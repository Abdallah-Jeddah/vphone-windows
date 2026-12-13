import Foundation
import VPhonePatchKit

// Upstream e42f123d (after 2.17.1): dyld-cfw-afsc_lz4_fallback. iOS 27 saves app snapshots
// with decmpfs types 15/16 (LZ4), which 26.x and 18.x kernels cannot read; the patch routes
// them to type 8 (LZVN). The declaration is appended to the manifest in
// FirmwareLinuxDisplayPatchSets.swift; the patcher is DyldSharedCacheAFSCLZ4FallbackPatcher.swift.
extension FirmwareGuestSystemPatchSet {
    public static let afscLZ4Fallback = "dyld-cfw-afsc_lz4_fallback"

    static let afscLZ4FallbackDeclaration = VPhonePatchDeclaration(
        identifier: afscLZ4Fallback,
        title: "AppleFSCompression LZ4 decmpfs fallback",
        summary: """
        Routes decmpfs compression types 15 and 16 (LZ4 inline xattr and resource-fork chunks, \
        requested by iOS 27 SplashBoard for app snapshots) in CreateStreamCompressorQueueWithOptions \
        to AppleFSCompression's built-in default type 8 (LZVN, or type 7 inline). 26.x and 18.x \
        kernels register only types 3, 4 and 7..14 and return EIO when opening type 15 or 16 files; \
        27.x kernels register types 15 and 16 natively and skip this patch.
        """,
        target: .dyldSharedCache,
        applicability: VPhonePatchApplicability(
            iOSBase: .atLeast(major: 27, minor: 0),
            cloudOS: .oneOf([.major(26), .major(18)]),
        ),
    )
}
