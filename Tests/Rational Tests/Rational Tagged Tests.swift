import Rational
import Tagged
import Testing

private enum Unit {}

enum `Rational Tagged Tests` {}

extension `Rational Tagged Tests` {
    @Suite
    struct `Rational arithmetic preserves the tagged quantity domain` {}
}

extension `Rational Tagged Tests`.`Rational arithmetic preserves the tagged quantity domain` {
    @Test
    func `checked and ordinary arithmetic preserve the quantity domain`() throws {
        let half = Tagged<Unit, Rational>(_unchecked: try Rational(numerator: 1, denominator: 2))
        let third = Tagged<Unit, Rational>(_unchecked: try Rational(numerator: 1, denominator: 3))
        let sum: Tagged<Unit, Rational> = half.add.exact(third)
        #expect(try sum.underlying == Rational(numerator: 5, denominator: 6))
        #expect(sum.subtract.exact(third) == half)
        #expect(half + third == sum)
        #expect(sum - third == half)
        #expect(half + (-half) == .zero)
        var running = half
        running += third
        #expect(running == sum)
        running -= half
        #expect(running == third)
        #expect(half == .half && Tagged<Unit, Rational>.half + .half == .one)
    }

    @Test
    func `exact quantities grow beyond machine integer bounds`() throws {
        let maximum = Tagged<Unit, Rational>(_unchecked: try Rational(numerator: UInt128.max))
        #expect(maximum.add.exact(.one) - maximum == .one)
        #expect((-maximum).subtract.exact(.one) + maximum == -Tagged<Unit, Rational>.one)
    }
}
