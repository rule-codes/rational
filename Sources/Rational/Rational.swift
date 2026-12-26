public import Addition
public import Integer
public import Magnitude
public import Polarity
public import Property
public import Subtraction

public struct Rational: Hashable, Sendable {
    public let numerator: Integer
    public let denominator: Integer
}

extension Rational {

    public init(numerator: Integer, denominator: Integer = 1, polarity: Polarity = .positive) throws(Error) {
        guard !denominator.isZero else { throw .denominator }
        self.init(reducing: polarity == .negative ? -numerator : numerator, denominator: denominator)
    }

    public init(_ value: Integer) {
        self.numerator = value
        self.denominator = .one
    }

    @usableFromInline internal init(reduced numerator: Integer, denominator: Integer) {
        self.numerator = numerator
        self.denominator = denominator
    }

    internal init(reducing numerator: Integer, denominator: Integer) {
        precondition(!denominator.isZero)
        let common = Integer.gcd(numerator, denominator)
        let sign = denominator.isNegative
        self.numerator = Self.trapping {
            try (sign ? -numerator : numerator).quotientAndRemainder(dividingBy: common).quotient
        }
        self.denominator = Self.trapping {
            try denominator.absolute.quotientAndRemainder(dividingBy: common).quotient
        }
    }

    @usableFromInline internal static func trapping<T, Failure: Swift::Error>(_ body: () throws(Failure) -> T) -> T {
        do {
            return try body()
        } catch {
            preconditionFailure()
        }
    }

    public static var zero: Self { Self(Integer.zero) }
    public static var one: Self {
        let one = Integer.one
        return Self(reduced: one, denominator: one)
    }
    public static var half: Self { Self(reduced: .one, denominator: Integer(2)) }
    internal var isIntegral: Bool { denominator.exactly(UInt.self) == 1 }
    public var polarity: Polarity? { numerator.isZero ? nil : numerator.isNegative ? .negative : .positive }
    public var absolute: Self { numerator.isNegative ? -self : self }
    public static prefix func - (value: Self) -> Self {
        Self(reduced: -value.numerator, denominator: value.denominator)
    }
}

extension Rational: Magnitude.Scalar {
    public var isFinite: Bool { true }
}
extension Rational: Magnitude.Representable {
    public typealias Magnitude = Magnitude::Magnitude<Rational>
    public var magnitude: Magnitude { Self.trapping { try Magnitude(validating: absolute) } }
}

extension Rational {
    public func inverted() throws(Error) -> Self {
        guard !numerator.isZero else { throw .zero }
        return Self(reduced: numerator.isNegative ? -denominator : denominator, denominator: numerator.absolute)
    }

    public func adding(_ other: Self) -> Self {
        let common = Integer.gcd(denominator, other.denominator)
        let left = Self.exact(denominator, common)
        let right = Self.exact(other.denominator, common)
        let sum = numerator * right + other.numerator * left
        let rest = Integer.gcd(sum, common)
        return Self(reduced: Self.exact(sum, rest), denominator: left * Self.exact(other.denominator, rest))
    }

    public func subtracting(_ other: Self) -> Self { adding(-other) }

    public func multiplied(by other: Self) -> Self {
        let a = Integer.gcd(numerator, other.denominator)
        let b = Integer.gcd(other.numerator, denominator)
        return Self(
            reduced: Self.exact(numerator, a) * Self.exact(other.numerator, b),
            denominator: Self.exact(denominator, b) * Self.exact(other.denominator, a)
        )
    }

    private static func exact(_ value: Integer, _ divisor: Integer) -> Integer {
        guard divisor != .one else { return value }
        return trapping { try value.quotientAndRemainder(dividingBy: divisor).quotient }
    }

    public func divided(by other: Self) throws(Error) -> Self { multiplied(by: try other.inverted()) }

    public func raised(to exponent: Integer) throws(Error) -> Self {
        var factor = exponent.isNegative ? try inverted() : self
        var count = exponent.absolute
        var result = Self.one
        while !count.isZero {
            if count.isOdd { result *= factor }
            count = Self.trapping { () throws(Integer.Error) in try count.quotientAndRemainder(dividingBy: 2).quotient }
            if !count.isZero { factor *= factor }
        }
        return result
    }

    public func root<T: Swift::BinaryInteger>(_ degree: T) -> Self? {
        guard
            let n = numerator.root(degree),
            let d = denominator.root(degree)
        else { return nil }
        return Self(reduced: n, denominator: d)
    }

    public static func + (lhs: Self, rhs: Self) -> Self { lhs.adding(rhs) }
    public static func - (lhs: Self, rhs: Self) -> Self { lhs.subtracting(rhs) }
    public static func * (lhs: Self, rhs: Self) -> Self { lhs.multiplied(by: rhs) }
    public static func += (lhs: inout Self, rhs: Self) { lhs = lhs + rhs }
    public static func -= (lhs: inout Self, rhs: Self) { lhs = lhs - rhs }
    public static func *= (lhs: inout Self, rhs: Self) { lhs = lhs * rhs }
}

extension Rational {

    @inlinable public func approximation<Scalar: BinaryFloatingPoint>(as type: Scalar.Type) -> Scalar {
        let value = quotient(for: type, least: Int(Scalar.leastNormalMagnitude.exponent))
        return Scalar(
            sign: numerator.isNegative ? .minus : .plus,
            exponent: Scalar.Exponent(clamping: value.unit),
            significand: Self.rounded(value.units)
        )
    }

    @inlinable public func approximation<Scalar: BinaryFloatingPoint>(
        scaled type: Scalar.Type
    ) -> (significand: Scalar, exponent: Int) {
        guard !numerator.isZero else { return (0, 0) }
        let value = quotient(for: type, least: Int.min)
        let significand = Scalar(
            sign: numerator.isNegative ? .minus : .plus,
            exponent: Scalar.Exponent(-Int(Scalar.significandBitCount)),
            significand: Self.rounded(value.units)
        )
        return (significand, value.unit + Int(Scalar.significandBitCount))
    }

    @inlinable public static func approximation<Scalar: BinaryFloatingPoint>(
        of numerator: Integer,
        over denominator: Integer,
        as type: Scalar.Type
    ) -> Scalar {
        precondition(denominator > .zero)
        return Self(reduced: numerator, denominator: denominator).approximation(as: type)
    }

    @inlinable public static func approximation<Scalar: BinaryFloatingPoint>(
        of numerator: Integer,
        over denominator: Integer,
        scaled type: Scalar.Type
    ) -> (significand: Scalar, exponent: Int) {
        precondition(denominator > .zero)
        return Self(reduced: numerator, denominator: denominator).approximation(scaled: type)
    }

    @inlinable internal static func rounded<Scalar: BinaryFloatingPoint>(_ units: UInt128) -> Scalar {
        guard let small = Int(exactly: units) else { return Scalar(units) }
        return Scalar(small)
    }

    @inlinable internal func quotient<Scalar: BinaryFloatingPoint>(
        for type: Scalar.Type,
        least: Int
    ) -> (units: UInt128, unit: Int) {
        guard !numerator.isZero else { return (0, 0) }
        if let value = leadingQuotient(for: type, least: least) { return value }
        let magnitude = numerator.absolute
        var exponent = magnitude.length - denominator.length
        let below =
            exponent >= 0
            ? magnitude < denominator * Self.power(two: exponent)
            : magnitude * Self.power(two: -exponent) < denominator
        if below { exponent -= 1 }
        let unit = max(exponent, least) - Int(Scalar.significandBitCount)
        let dividend = unit < 0 ? magnitude * Self.power(two: -unit) : magnitude
        let divisor = unit > 0 ? denominator * Self.power(two: unit) : denominator
        let division = Self.trapping { try dividend.quotientAndRemainder(dividingBy: divisor) }
        guard var units = division.quotient.exactly(UInt128.self) else { preconditionFailure() }
        let twice = division.remainder + division.remainder
        if twice > divisor || twice == divisor && units & 1 == 1 { units += 1 }
        return (units, unit)
    }

    @inlinable internal func leadingQuotient<Scalar: BinaryFloatingPoint>(
        for type: Scalar.Type,
        least: Int
    ) -> (units: UInt128, unit: Int)? {
        let (above, below) = (numerator.magnitude, denominator.magnitude)
        let estimate = (UInt128(above.leadingWord) << 63) / UInt128(below.leadingWord)
        let (low, high) = (estimate - 2, estimate + 3)
        let width = UInt128.bitWidth - low.leadingZeroBitCount
        guard width == UInt128.bitWidth - high.leadingZeroBitCount else { return nil }
        let exponent = above.length - below.length - 63 + width - 1
        let dropped = width - 1 - Int(Scalar.significandBitCount)
        guard exponent >= least, dropped > 0 else { return nil }
        func rounded(_ value: UInt128) -> UInt128 {
            let (kept, half) = (value >> dropped, UInt128(1) << (dropped - 1))
            let rest = value & (half &+ half &- 1)
            return rest > half || rest == half && kept & 1 == 1 ? kept + 1 : kept
        }
        let units = rounded(low)
        guard units == rounded(high) else { return nil }
        return (units, exponent - Int(Scalar.significandBitCount))
    }
}

extension Rational {
    public init<T: Swift::BinaryInteger>(_ value: T) { self.init(Integer(value)) }

    @_disfavoredOverload
    public init<N: Swift::BinaryInteger, D: Swift::BinaryInteger>(
        numerator: N,
        denominator: D,
        polarity: Polarity = .positive
    ) throws(Error) {
        try self.init(numerator: Integer(numerator), denominator: Integer(denominator), polarity: polarity)
    }

    @_disfavoredOverload
    public init<N: Swift::BinaryInteger>(numerator: N, polarity: Polarity = .positive) throws(Error) {
        try self.init(numerator: Integer(numerator), polarity: polarity)
    }

    @_disfavoredOverload
    public func raised<T: Swift::BinaryInteger>(to exponent: T) throws(Error) -> Self {
        try raised(to: Integer(exponent))
    }

    public func integer<T: Swift::FixedWidthInteger>(as type: T.Type) throws(Error) -> T {
        guard isIntegral else { throw .inexact }
        guard !numerator.isNegative || T.isSigned else { throw .unrepresentable }
        guard let result = numerator.exactly(type) else { throw .overflow }
        return result
    }

    public func applying<T: Swift::FixedWidthInteger>(to value: T) throws(Error) -> T {
        try (self * Self(value)).integer(as: T.self)
    }

    public func quotient<T: Swift::FixedWidthInteger>(dividing value: T) throws(Error) -> (quotient: T, remainder: T) {
        guard !numerator.isZero else { throw .zero }
        guard !numerator.isNegative else { throw .unrepresentable }
        guard isIntegral else { throw .inexact }
        var result = Self.trapping { () throws(Integer.Error) in try Integer(value).quotientAndRemainder(dividingBy: numerator) }
        if result.remainder.isNegative {
            result.quotient -= .one
            result.remainder += numerator
        }
        guard let q = result.quotient.exactly(T.self), let r = result.remainder.exactly(T.self) else { throw .overflow }
        return (q, r)
    }
}

extension Rational {
    public var floor: Integer {
        let division = Self.trapping { try numerator.quotientAndRemainder(dividingBy: denominator) }
        return division.remainder.isNegative ? division.quotient - .one : division.quotient
    }

    public var ceiling: Integer {
        let division = Self.trapping { try numerator.quotientAndRemainder(dividingBy: denominator) }
        return division.remainder.isZero || numerator.isNegative ? division.quotient : division.quotient + .one
    }
}

extension Rational {
    public init<Scalar: Swift::BinaryFloatingPoint>(exactly value: Scalar) throws(Error) {
        guard value.isFinite else { throw .unrepresentable }
        let bias = (1 << (Scalar.exponentBitCount - 1)) - 1
        let encoded = Int(value.exponentBitPattern)
        var significand = value.significandBitPattern
        if encoded != 0 { significand |= 1 << Scalar.significandBitCount }
        guard significand != 0 else {
            self = .zero
            return
        }
        let shift = significand.trailingZeroBitCount
        significand >>= shift
        let exponent = max(encoded, 1) - bias - Scalar.significandBitCount + shift
        let whole = Integer(significand)
        let signed = value.sign == .minus ? -whole : whole
        self =
            exponent >= 0
            ? Self(reduced: signed * Self.power(two: exponent), denominator: .one)
            : Self(reduced: signed, denominator: Self.power(two: -exponent))
    }

    @usableFromInline internal static func power(two exponent: Int) -> Integer {
        if exponent < UInt64.bitWidth { return Integer(UInt64(1) << UInt64(exponent)) }
        let half = power(two: exponent / 2)
        let square = half * half
        return exponent.isMultiple(of: 2) ? square : square * Integer(2)
    }

    public func rounded(denominator: Integer) throws(Error) -> Self {
        guard denominator > .zero else { throw .denominator }
        let steps = (self * Self(denominator)).absolute + .half
        return Self(reducing: numerator.isNegative ? -steps.floor : steps.floor, denominator: denominator)
    }

    public func rounded(denominator range: PartialRangeThrough<Integer>) throws(Error) -> Self {
        let bound = range.upperBound
        guard bound > .zero else { throw .denominator }
        guard denominator > bound else { return self }
        var (p0, q0, p1, q1): (Integer, Integer, Integer, Integer) = (0, 1, 1, 0)
        var (n, d) = (numerator, denominator)
        while let a = Optional(Self(reduced: n, denominator: d).floor), q0 + a * q1 <= bound {
            (p0, q0, p1, q1) = (p1, q1, p0 + a * p1, q0 + a * q1)
            (n, d) = (d, n - a * d)
        }
        let k = Self(reduced: bound - q0, denominator: q1).floor
        let candidates = [Self(reducing: p0 + k * p1, denominator: q0 + k * q1), Self(reducing: p1, denominator: q1)]
        let distances = candidates.map { ($0 - self).absolute }
        if distances[0] != distances[1] { return distances[0] < distances[1] ? candidates[0] : candidates[1] }
        return candidates[0].absolute > candidates[1].absolute ? candidates[0] : candidates[1]
    }

    @_disfavoredOverload
    public func rounded<T: Swift::BinaryInteger>(denominator: T) throws(Error) -> Self {
        try rounded(denominator: Integer(denominator))
    }

    @_disfavoredOverload
    public func rounded<T: Swift::BinaryInteger>(denominator range: PartialRangeThrough<T>) throws(Error) -> Self {
        try rounded(denominator: ...Integer(range.upperBound))
    }
}

extension Rational: Swift::Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.numerator * rhs.denominator < rhs.numerator * lhs.denominator
    }
}

extension Rational: Swift::CustomStringConvertible {
    public var description: String {
        isIntegral ? numerator.description : numerator.description + "/" + denominator.description
    }
}

extension Rational {
    public var approximation: Double { approximation(as: Double.self) }
}

extension Rational: Swift::ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Swift::StaticBigInt) {
        self.init(Integer(integerLiteral: value))
    }
}

extension Rational: Swift::LosslessStringConvertible {

    public init?(_ description: String) {
        if description.utf8.contains(UInt8(ascii: ".")) {
            self.init(decimal: description)
            return
        }
        let slash = description.utf8.firstIndex(of: UInt8(ascii: "/"))
        guard let n = Integer(String(description[..<(slash ?? description.endIndex)])) else { return nil }
        let d = slash.map { Integer(String(description[description.utf8.index(after: $0)...])) } ?? .one
        guard let d, !d.isZero else { return nil }
        self.init(reducing: n, denominator: d)
    }

    private init?(decimal text: String) {
        var digits = Substring(text).utf8
        let negative = digits.first == UInt8(ascii: "-")
        if negative || digits.first == UInt8(ascii: "+") { digits = digits.dropFirst() }
        let parts = digits.split(separator: UInt8(ascii: "."), omittingEmptySubsequences: false)
        guard
            parts.count == 2,
            parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy { (UInt8(ascii: "0")...UInt8(ascii: "9")).contains($0) } }),
            let whole = Integer(String(decoding: Array(parts[0]) + Array(parts[1]), as: UTF8.self)),
            let scale = Integer("1" + String(repeating: "0", count: parts[1].count))
        else { return nil }
        self.init(reducing: negative ? -whole : whole, denominator: scale)
    }
}

extension Rational {
    public var add: Property<Addition, Self> { Property(self) }
    public var subtract: Property<Subtraction, Self> { Property(self) }
}

extension Rational {
    public init(seconds duration: Swift::Duration) {
        let (seconds, attoseconds) = duration.components
        self = Self(Integer(seconds)) + Self(reducing: Integer(attoseconds), denominator: Integer(1_000_000_000_000_000_000 as Int64))
    }
}

extension Rational: Swift::ExpressibleByFloatLiteral {
    public init(floatLiteral value: Swift::Double) {
        let parts = value.description.split(separator: "e", maxSplits: 1)
        self = Self.trapping { () throws(Error) in
            guard let digits = parts.first.flatMap({ Self(String($0)) }) else { throw .unrepresentable }
            guard parts.count == 2 else { return digits }
            guard let exponent = Int(String(parts[1])) else { throw .unrepresentable }
            return try digits * Self(10).raised(to: exponent)
        }
    }
}
