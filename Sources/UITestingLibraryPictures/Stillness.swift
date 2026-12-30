import Accelerate
import Foundation

/// Whether a screen looks the same for a second, late words and pictures included.
struct Stillness {
    /// How long the screen must look the same.
    private static let needed = Duration.seconds(1)
    /// Glass flickers by one level of 255 while nothing moves, so two levels count as the same.
    private static let flicker: Float = 2

    /// The drawing every later one is compared with, so a slow fade adds up and counts as change.
    private var first: [Float] = []
    private var since = ContinuousClock.now

    /// Takes in one drawing's color levels; whether the screen has now held still long enough. An
    /// empty drawing never counts as still.
    mutating func holds(_ drawing: Data) -> Bool {
        let levels = vDSP.integerToFloatingPoint([UInt8](drawing), floatingPointType: Float.self)
        let isSame =
            !levels.isEmpty && levels.count == first.count
            && vDSP.maximumMagnitude(vDSP.subtract(levels, first)) <= Self.flicker
        if !isSame { (first, since) = (levels, .now) }
        return isSame && ContinuousClock.now - since >= Self.needed
    }

    /// Starts the second again.
    mutating func restarts() { first = [] }
}
