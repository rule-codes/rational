import Foundation
import Magnitude
import Polarity
import Rational
import Testing

enum `Rational Tests` {}

extension `Rational Tests` {
    @Suite
    struct `Rationals preserve canonical fractions through exact arithmetic and conversion` {}
}

extension `Rational Tests`.`Rationals preserve canonical fractions through exact arithmetic and conversion` {
    @Test
    func `fractions are reduced and zero is canonical`() throws {
        let value = try Rational(numerator: 60, denominator: 120, polarity: .negative)
        #expect(value.numerator == -1 && value.denominator == 2 && value.polarity == .negative)
        #expect(try Rational(numerator: 0, denominator: UInt128.max, polarity: .negative) == .zero)
        #expect(Rational.zero.polarity == nil && Rational.zero.denominator == 1)
        #expect(throws: Rational.Error.denominator) { try Rational(numerator: 0, denominator: 0) }
        #expect(throws: Rational.Error.zero) { try Rational.zero.inverted() }
    }

    @Test
    func `small fractions agree with exact wider integer arithmetic`() throws {
        for left in Int128(-8)...8 {
            for right in Int128(-8)...8 {
                for a in UInt128(1)...4 {
                    for b in UInt128(1)...4 {
                        let lhs = try Rational(numerator: left.magnitude, denominator: a, polarity: left < 0 ? .negative : .positive)
                        let rhs = try Rational(numerator: right.magnitude, denominator: b, polarity: right < 0 ? .negative : .positive)
                        let expected = try Rational(left * Int128(b) + right * Int128(a)).divided(by: Rational(Int128(a * b)))
                        #expect(lhs.adding(rhs) == expected)
                        var running = lhs
                        running += rhs
                        #expect(running == expected)
                        running -= rhs
                        #expect(running == lhs)
                        #expect(lhs.subtracting(rhs).adding(rhs) == lhs)
                        #expect((lhs < rhs) == (left * Int128(b) < right * Int128(a)))
                        let product = try Rational(left * right).divided(by: Rational(Int128(a * b)))
                        #expect(lhs.multiplied(by: rhs) == product)
                    }
                }
            }
        }
    }

    @Test
    func `full-width products cancel before storage overflow`() throws {
        let lhs = try Rational(numerator: UInt128.max, denominator: UInt128.max - 1)
        #expect(try lhs.multiplied(by: lhs.inverted()) == .one)
        #expect(try lhs.subtracting(Rational(numerator: 1, denominator: UInt128.max - 1)) == .one)
        #expect(lhs.subtracting(lhs) == .zero)
        let half = try Rational(numerator: UInt128.max, denominator: 2)
        let maximum = try Rational(numerator: UInt128.max)
        #expect(half.adding(half) == maximum)
        #expect((-half).adding(-half) == -maximum)
        #expect(maximum.adding(-maximum) == .zero)
        #expect(maximum.adding(.one) - maximum == .one)
        #expect(try maximum.multiplied(by: Rational(2)).divided(by: 2) == maximum)
    }

    @Test
    func `comparison uses exact full-width cross products`() throws {
        let a = try Rational(numerator: UInt128.max, denominator: UInt128.max - 1)
        let b = try Rational(numerator: UInt128.max - 1, denominator: UInt128.max - 2)
        #expect(a < b)
        #expect(-b < -a)
        #expect(a > .one && -a < .zero)
    }

    @Test
    func `fine temporal units compose and invert exactly`() throws {
        let yocto: UInt128 = 1_000_000_000_000_000_000_000_000
        let factor = try Rational(numerator: yocto)
        #expect(try factor.inverted().multiplied(by: factor) == .one)
        #expect(try factor.applying(to: Int128(-3)) == -3_000_000_000_000_000_000_000_000)
        #expect(try factor.inverted().applying(to: -Int128(yocto)) == -1)
        #expect(throws: Rational.Error.inexact) { try factor.inverted().applying(to: Int128(1)) }
    }

    @Test
    func `integer boundaries include Int128 minimum and unsigned maximum`() throws {
        #expect(try Rational(Int128.min).integer(as: Int128.self) == .min)
        #expect(try Rational.one.applying(to: Int128.min) == .min)
        #expect(try Rational(numerator: 1, denominator: 2).applying(to: Int128.min) == Int128.min / 2)
        #expect(throws: Rational.Error.overflow) { try Rational(-1).applying(to: Int128.min) }
        #expect(throws: Rational.Error.inexact) { try Rational(numerator: 1, denominator: 2).integer(as: Int128.self) }
        #expect(try Rational.one.applying(to: UInt128.max) == .max)
        #expect(try Rational(numerator: UInt128.max, denominator: 2).applying(to: UInt128(2)) == .max)
        #expect(throws: Rational.Error.unrepresentable) { try Rational(-1).applying(to: UInt128(1)) }
    }

    @Test
    func `signed quotient floors negative quantities`() throws {
        let ratio = Rational(60)
        for input in [Int128(-121), -120, -61, -60, -1, 0, 1, 59, 60, 121] {
            let result = try ratio.quotient(dividing: input)
            #expect(result.quotient * 60 + result.remainder == input)
            #expect(result.remainder >= 0 && result.remainder < 60)
        }
        #expect(try ratio.quotient(dividing: -1).quotient == -1)
        #expect(try ratio.quotient(dividing: -1).remainder == 59)
    }

    @Test
    func `a quotient refuses a ratio that is no positive whole number and a result that does not fit`() throws {
        #expect(throws: Rational.Error.zero) { try Rational.zero.quotient(dividing: 5) }
        #expect(throws: Rational.Error.unrepresentable) { try Rational(-3).quotient(dividing: 5) }
        #expect(throws: Rational.Error.inexact) { try Rational.half.quotient(dividing: 5) }
        #expect(throws: Rational.Error.overflow) { try Rational(300).quotient(dividing: Int8(-1)) }
        #expect(try Rational(300).quotient(dividing: Int8.max) == (0, 127))
        #expect(try Rational.one.quotient(dividing: Int8.min) == (-128, 0))
    }

    @Test
    func `a value above zero has positive polarity`() {
        #expect(Rational(3).polarity == .positive)
    }

    @Test
    func `text with a second sign or a missing part is no number`() {
        for text in ["-+5.3", "--5.3", "+-5.3", ".5", "5.", ".", "-.5", "5.-3", "1.5/2", "1/2.5", "1.2.3"] {
            #expect(Rational(text) == nil)
        }
        #expect(Rational("+5.25") == Rational("21/4"))
        #expect(Rational("-0.75") == Rational("-3/4"))
    }

    @Test
    func `a power has the exponent's number of factors`() throws {
        let base = try Rational(numerator: -2, denominator: 3)
        var product = Rational.one
        for exponent in 0...20 {
            #expect(try base.raised(to: exponent) == product)
            #expect(try base.raised(to: -exponent) == product.inverted())
            product *= base
        }
    }

    @Test
    func `magnitude validates rational polarity and exposes absolute value`() throws {
        let value = try Rational(numerator: 1, denominator: 3, polarity: .negative)
        #expect(value.magnitude.value == -value)
        #expect(throws: Magnitude<Rational>.Error.negative) { try Magnitude(validating: value) }
        #expect(try Magnitude(validating: Int128.max).value == .max)
        #expect(try Magnitude(validating: UInt128.max).value == .max)
    }

    @Test
    func `Codable round trips full-width fractions and rejects invalid denominators`() throws {
        let value = try Rational(numerator: UInt128.max, denominator: UInt128.max - 1, polarity: .negative)
        #expect(try JSONDecoder().decode(Rational.self, from: JSONEncoder().encode(value)) == value)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Rational.self, from: Data(#"{"numerator":"1","denominator":"0"}"#.utf8))
        }
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Rational.self, from: Data(#"{"numerator":"1","denominator":"-1"}"#.utf8))
        }
    }
}

extension `Rational Tests`.`Rationals preserve canonical fractions through exact arithmetic and conversion` {
    @Test
    func `denominator reduction happens after full-width addition`() throws {
        let denominator = UInt128.max - 1
        let lhs = try Rational(numerator: UInt128.max, denominator: denominator)
        let rhs = try Rational(numerator: UInt128.max - 2, denominator: denominator)
        #expect(lhs.add.exact(rhs) == Rational(2))
        let a = try Rational(numerator: 1, denominator: UInt128.max)
        let b = try Rational(numerator: 1, denominator: UInt128.max - 1)
        #expect(a.adding(b).subtracting(b) == a)
    }
}

extension `Rational Tests`.`Rationals preserve canonical fractions through exact arithmetic and conversion` {
    @Test
    func `floor and ceiling bracket every fraction and meet on whole numbers`() throws {
        try (Int128(-25)...25).forEach { numerator in
            try (UInt128(1)...6).forEach { denominator in
                let value = try Rational(numerator: numerator.magnitude, denominator: denominator, polarity: numerator < 0 ? .negative : .positive)
                let (floor, ceiling) = (Rational(value.floor), Rational(value.ceiling))
                #expect(floor <= value && value < floor + 1)
                #expect(ceiling - 1 < value && value <= ceiling)
                #expect((floor == ceiling) == (value.denominator == 1))
            }
        }
        let half = try Rational(numerator: 7, denominator: 2)
        #expect(half.floor == 3 && half.ceiling == 4)
        #expect((-half).floor == -4 && (-half).ceiling == -3)
        let wide = try Rational(numerator: UInt128.max, denominator: 2)
        #expect(Rational(wide.floor) + Rational(wide.ceiling) == Rational(UInt128.max))
    }
}

extension `Rational Tests`.`Rationals preserve canonical fractions through exact arithmetic and conversion` {
    @Test
    func `zero one and half are the canonical constants they name`() throws {
        #expect(Rational.half == (try Rational(numerator: 1, denominator: 2)))
        #expect(Rational.half + .half == .one)
        #expect(Rational.half.numerator == 1 && Rational.half.denominator == 2)
        #expect(Rational.zero == 0 && Rational.one == 1)
    }
}

extension `Rational Tests` {
    @Suite
    struct `A duration converts to its seconds exactly` {
        @Test
        func `Whole seconds, parts of a second and negative durations come out exact`() throws {
            #expect(Rational(seconds: .seconds(3)) == 3)
            #expect(Rational(seconds: .milliseconds(1500)) == (try Rational(numerator: 3, denominator: 2)))
            #expect(Rational(seconds: .nanoseconds(1)) == (try Rational(numerator: 1, denominator: 1_000_000_000)))
            #expect(Rational(seconds: .milliseconds(-1500)) == (try Rational(numerator: -3, denominator: 2)))
            #expect(Rational(seconds: .seconds(-2) + .milliseconds(250)) == (try Rational(numerator: -7, denominator: 4)))
            #expect(Rational(seconds: .zero) == .zero)
            let tiny = Duration(secondsComponent: 0, attosecondsComponent: 1)
            let longest = Duration(secondsComponent: .max, attosecondsComponent: 999_999_999_999_999_999)
            #expect(Rational(seconds: longest).description == "9223372036854775807999999999999999999/1000000000000000000")
            #expect(Rational(seconds: tiny) == (try Rational(numerator: 1, denominator: 1_000_000_000_000_000_000 as Int64)))
        }

        @Test
        func `Durations whose whole seconds do not fit an Int64 come out exact`() {
            let largest = Rational(seconds: Duration(attoseconds: .max))
            let smallest = Rational(seconds: Duration(attoseconds: .min))
            #expect(largest.description == "170141183460469231731687303715884105727/1000000000000000000")
            #expect(smallest.description == "-649037107316853453566312041152512/3814697265625")
        }
    }
}
