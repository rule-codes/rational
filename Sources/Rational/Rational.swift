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
        try self.init(reducing: polarity == .negative ? -numerator : numerator, denominator: denominator)
    }

    public init(_ value: Integer) {
        self.numerator = value
        self.denominator = .one
    }

    @usableFromInline internal init(reduced numerator: Integer, denominator: Integer) {
        self.numerator = numerator
        self.denominator = denominator
    }

    internal init(reducing numerator: Integer, denominator: Integer) throws(Error) {
        guard !denominator.isZero else { throw .denominator }
        let common = Integer.gcd(numerator, denominator)
        self.init(
            reduced: Self.exact(denominator.isNegative ? -numerator : numerator, common),
            denominator: Self.exact(denominator.absolute, common)
        )
    }

    @usableFromInline internal static func divide(
        _ value: Integer,
        by divisor: Integer
    ) -> (quotient: Integer, remainder: Integer) {
        do throws(Integer.Error) {
            return try value.quotientAndRemainder(dividingBy: divisor)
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
    public var magnitude: Magnitude {
        do throws(Magnitude.Error) {
            return try Magnitude(validating: absolute)
        } catch {
            preconditionFailure()
        }
    }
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
        guard divisor > .one else { return value }
        return divide(value, by: divisor).quotient
    }

    public func divided(by other: Self) throws(Error) -> Self { multiplied(by: try other.inverted()) }

    public func raised(to exponent: Integer) throws(Error) -> Self {
        var factor = exponent.isNegative ? try inverted() : self
        var count = exponent.absolute
        var result = Self.one
        while !count.isZero {
            if count.isOdd { result *= factor }
            count >>= 1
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
        let value = quotient(for: type, least: Int(clamping: Scalar.leastNormalMagnitude.exponent))
        return Scalar(
            sign: numerator.isNegative ? .minus : .plus,
            exponent: Scalar.Exponent(clamping: value.unit),
            significand: value.units
        )
    }

    @inlinable public func approximation<Scalar: BinaryFloatingPoint>(
        scaled type: Scalar.Type
    ) -> (significand: Scalar, exponent: Int) {
        guard !numerator.isZero else { return (0, 0) }
        let value = quotient(for: type, least: Int.min)
        let significand = value.units * Scalar.ulpOfOne
        return (numerator.isNegative ? -significand : significand, value.unit &+ Scalar.significandBitCount)
    }

    @inlinable public static func approximation<Scalar: BinaryFloatingPoint>(
        of numerator: Integer,
        over denominator: Integer,
        as type: Scalar.Type
    ) -> Scalar {
        guard !denominator.isZero else { return pole(numerator) }
        guard denominator.isNegative else {
            return Self(reduced: numerator, denominator: denominator).approximation(as: type)
        }
        return Self(reduced: -numerator, denominator: -denominator).approximation(as: type)
    }

    @inlinable public static func approximation<Scalar: BinaryFloatingPoint>(
        of numerator: Integer,
        over denominator: Integer,
        scaled type: Scalar.Type
    ) -> (significand: Scalar, exponent: Int) {
        guard !denominator.isZero else { return (pole(numerator), 0) }
        guard denominator.isNegative else {
            return Self(reduced: numerator, denominator: denominator).approximation(scaled: type)
        }
        return Self(reduced: -numerator, denominator: -denominator).approximation(scaled: type)
    }

    @inlinable internal static func pole<Scalar: BinaryFloatingPoint>(_ numerator: Integer) -> Scalar {
        numerator.isZero ? .nan : numerator.isNegative ? -.infinity : .infinity
    }

    @inlinable internal func quotient<Scalar: BinaryFloatingPoint>(
        for type: Scalar.Type,
        least: Int
    ) -> (units: Scalar, unit: Int) {
        guard !numerator.isZero else { return (0, 0) }
        if let value = leadingQuotient(for: type, least: least) { return (Scalar(value.units), value.unit) }
        let magnitude = numerator.absolute
        var exponent = magnitude.length &- denominator.length
        let below =
            exponent >= 0
            ? magnitude < denominator << exponent
            : magnitude << exponent.magnitude < denominator
        if below { exponent &-= 1 }
        let unit = max(exponent, least) &- Scalar.significandBitCount
        let dividend = unit < 0 ? magnitude << unit.magnitude : magnitude
        let divisor = unit > 0 ? denominator << unit : denominator
        let division = Self.divide(dividend, by: divisor)
        let twice = division.remainder + division.remainder
        let isUp = twice > divisor || twice == divisor && division.quotient.isOdd
        return ((isUp ? division.quotient + .one : division.quotient).approximation(as: type), unit)
    }

    @inlinable internal func leadingQuotient<Scalar: BinaryFloatingPoint>(
        for type: Scalar.Type,
        least: Int
    ) -> (units: Int, unit: Int)? {
        let (above, below) = (numerator.magnitude, denominator.magnitude)
        let dividend = UInt128(above.leadingWord) << 63
        let estimate = dividend.dividedReportingOverflow(by: UInt128(below.leadingWord)).partialValue
        let (low, high) = (estimate &- 2, estimate &+ 3)
        let width = UInt128.bitWidth &- low.leadingZeroBitCount
        let exponent = above.length &- below.length &+ width &- 64
        let unit = max(exponent, least) &- Scalar.significandBitCount
        let dropped = max(unit &- exponent &+ width &- 1, 1)
        func rounded(_ value: UInt128) -> UInt128 { ((value >> (dropped &- 1)) &+ 1) >> 1 }
        guard rounded(low) == rounded(high), let units = Int(exactly: rounded(low)) else { return nil }
        return (units, unit)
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
        var result = Self.divide(Integer(value), by: numerator)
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
        let division = Self.divide(numerator, by: denominator)
        return division.remainder.isNegative ? division.quotient - .one : division.quotient
    }

    public var ceiling: Integer {
        let division = Self.divide(numerator, by: denominator)
        return division.remainder.isZero || numerator.isNegative ? division.quotient : division.quotient + .one
    }
}

extension Rational {
    public init<Scalar: Swift::BinaryFloatingPoint>(exactly value: Scalar) throws(Error) {
        guard value.isFinite, let exponent = Int32(exactly: value.exponent) else {
            guard value.isZero else { throw .unrepresentable }
            self = .zero
            return
        }
        var significand = value.significandBitPattern
        if value.isNormal { significand |= 1 << Scalar.significandBitCount }
        let whole = Integer(significand >> significand.trailingZeroBitCount)
        let signed = value.sign == .minus ? -whole : whole
        let shift = Int(exponent) &- value.significandWidth
        self =
            shift >= 0
            ? Self(reduced: signed << shift, denominator: .one)
            : Self(reduced: signed, denominator: Integer.one << shift.magnitude)
    }

    public func rounded(denominator: Integer) throws(Error) -> Self {
        guard denominator > .zero else { throw .denominator }
        let steps = (self * Self(denominator)).absolute + .half
        return try Self(reducing: numerator.isNegative ? -steps.floor : steps.floor, denominator: denominator)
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
        let near = try Self(reducing: p0 + k * p1, denominator: q0 + k * q1)
        let far = try Self(reducing: p1, denominator: q1)
        let (left, right) = ((near - self).absolute, (far - self).absolute)
        if left != right { return left < right ? near : far }
        return near.absolute > far.absolute ? near : far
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
        guard
            let numerator = Integer(String(description.prefix(upTo: slash ?? description.endIndex))),
            let denominator = slash.map({ Integer(String(description[description.utf8.index(after: $0)...])) }) ?? .one
        else { return nil }
        do throws(Error) {
            try self.init(reducing: numerator, denominator: denominator)
        } catch {
            return nil
        }
    }

    private init?(decimal text: String) {
        let point = UInt8(ascii: ".")
        var digits = Substring(text).utf8
        let negative = digits.first == UInt8(ascii: "-")
        if negative || digits.first == UInt8(ascii: "+") { digits = digits.dropFirst() }
        let whole = digits.prefix { $0 != point }
        let part = digits.dropFirst(whole.count).dropFirst()
        guard
            !whole.isEmpty, !part.isEmpty,
            whole.first != UInt8(ascii: "+"), whole.first != UInt8(ascii: "-"),
            let numerator = Integer(String(decoding: Array(whole) + Array(part), as: UTF8.self)),
            let denominator = Integer("1" + String(repeating: "0", count: part.count))
        else { return nil }
        self = Self(negative ? -numerator : numerator) * Self(reduced: .one, denominator: denominator)
    }
}

extension Rational {
    public var add: Property<Addition, Self> { Property(self) }
    public var subtract: Property<Subtraction, Self> { Property(self) }
}

extension Rational {
    public init(seconds duration: Swift::Duration) {
        let (seconds, attoseconds) = duration.components
        let second = Integer(1_000_000_000_000_000_000 as Int64)
        self = Self(Integer(seconds) * second + Integer(attoseconds)) * Self(reduced: .one, denominator: second)
    }
}

extension Rational: Swift::ExpressibleByFloatLiteral {
    public init(floatLiteral value: Swift::Double) {
        do throws(Error) {
            try self.init(scientific: value.description)
        } catch {
            preconditionFailure()
        }
    }

    private init(scientific text: String) throws(Error) {
        let parts = text.split(separator: "e", maxSplits: 1)
        guard
            let digits = parts.first.flatMap({ Self(String($0)) }),
            let exponent = Int(parts.dropFirst().first ?? "0")
        else { throw .unrepresentable }
        self = exponent == 0 ? digits : try digits * Self(10).raised(to: exponent)
    }
}
