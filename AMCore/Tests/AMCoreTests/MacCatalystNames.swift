// On Mac Catalyst another of Apple's frameworks also has a type named Picture, so the plain name is ambiguous in
// these tests there (Mac CI run 49213546426). A name declared in this module wins over imported ones, so this keeps
// the tests' `Picture` meaning AMCore's. Linux, iOS and plain macOS never see it.
#if targetEnvironment(macCatalyst)
@testable import AMCore

typealias Picture = AMCore.Picture
#endif
