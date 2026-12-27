struct Distant: Hashable {
    var near: Double
}

extension Distant {
    static let offset: Int128 = 1 << 70
}

extension Distant: BinaryFloatingPoint {
    typealias Exponent = Int128
    typealias RawExponent = UInt128
    typealias RawSignificand = UInt64
    typealias Magnitude = Self

    static var exponentBitCount: Int { 72 }
    static var significandBitCount: Int { Double.significandBitCount }
    static var nan: Self { Self(near: .nan) }
    static var signalingNaN: Self { Self(near: .signalingNaN) }
    static var infinity: Self { Self(near: .infinity) }
    static var greatestFiniteMagnitude: Self { Self(near: .greatestFiniteMagnitude) }
    static var leastNormalMagnitude: Self { Self(near: .leastNormalMagnitude) }
    static var leastNonzeroMagnitude: Self { Self(near: .leastNonzeroMagnitude) }
    static var pi: Self { Self(near: .pi) }
    static var ulpOfOne: Self { Self(near: .ulpOfOne) }

    init(sign: FloatingPointSign, exponentBitPattern: UInt128, significandBitPattern: UInt64) {
        near = Double(
            sign: sign,
            exponentBitPattern: UInt(truncatingIfNeeded: Int128(exponentBitPattern) - Self.offset),
            significandBitPattern: significandBitPattern
        )
    }

    init(sign: FloatingPointSign, exponent: Int128, significand: Self) {
        near = Double(sign: sign, exponent: Int(clamping: exponent - Self.offset), significand: significand.near)
    }

    init(signOf other: Self, magnitudeOf value: Self) { near = Double(signOf: other.near, magnitudeOf: value.near) }
    init(_ value: Int) { near = Double(value) }
    init<Source: BinaryInteger>(_ value: Source) { near = Double(value) }
    init(integerLiteral value: Int64) { near = Double(value) }
    init(floatLiteral value: Double) { near = value }

    init?<Source: BinaryInteger>(exactly source: Source) {
        guard let near = Double(exactly: source) else { return nil }
        self.near = near
    }

    var exponentBitPattern: UInt128 { UInt128(near.exponentBitPattern) + UInt128(Self.offset) }
    var significandBitPattern: UInt64 { near.significandBitPattern }
    var significandWidth: Int { near.significandWidth }
    var sign: FloatingPointSign { near.sign }
    var exponent: Int128 { Int128(near.exponent) + Self.offset }
    var significand: Self { Self(near: near.significand) }
    var binade: Self { Self(near: near.binade) }
    var ulp: Self { Self(near: near.ulp) }
    var nextUp: Self { Self(near: near.nextUp) }
    var magnitude: Self { Self(near: near.magnitude) }
    var isNormal: Bool { near.isNormal }
    var isFinite: Bool { near.isFinite }
    var isZero: Bool { near.isZero }
    var isSubnormal: Bool { near.isSubnormal }
    var isInfinite: Bool { near.isInfinite }
    var isNaN: Bool { near.isNaN }
    var isSignalingNaN: Bool { near.isSignalingNaN }
    var isCanonical: Bool { near.isCanonical }

    static func + (lhs: Self, rhs: Self) -> Self { Self(near: lhs.near + rhs.near) }
    static func - (lhs: Self, rhs: Self) -> Self { Self(near: lhs.near - rhs.near) }
    static func * (lhs: Self, rhs: Self) -> Self { Self(near: lhs.near * rhs.near) }
    static func / (lhs: Self, rhs: Self) -> Self { Self(near: lhs.near / rhs.near) }
    static func += (lhs: inout Self, rhs: Self) { lhs.near += rhs.near }
    static func -= (lhs: inout Self, rhs: Self) { lhs.near -= rhs.near }
    static func *= (lhs: inout Self, rhs: Self) { lhs.near *= rhs.near }
    static func /= (lhs: inout Self, rhs: Self) { lhs.near /= rhs.near }

    mutating func formRemainder(dividingBy other: Self) { near.formRemainder(dividingBy: other.near) }
    mutating func formTruncatingRemainder(dividingBy other: Self) { near.formTruncatingRemainder(dividingBy: other.near) }
    mutating func formSquareRoot() { near.formSquareRoot() }
    mutating func addProduct(_ lhs: Self, _ rhs: Self) { near.addProduct(lhs.near, rhs.near) }
    mutating func round(_ rule: FloatingPointRoundingRule) { near.round(rule) }

    func isEqual(to other: Self) -> Bool { near.isEqual(to: other.near) }
    func isLess(than other: Self) -> Bool { near.isLess(than: other.near) }
    func isLessThanOrEqualTo(_ other: Self) -> Bool { near.isLessThanOrEqualTo(other.near) }
    func distance(to other: Self) -> Double { near.distance(to: other.near) }
    func advanced(by amount: Double) -> Self { Self(near: near.advanced(by: amount)) }
}
