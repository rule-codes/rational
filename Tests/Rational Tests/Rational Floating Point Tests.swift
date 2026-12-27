import Integer
import Rational
import Standard_Library_Extensions_Test_Support
import Testing

enum `Rational Floating Point Tests` {}

extension `Rational Floating Point Tests` {
    @Suite struct `Rational approximation preserves scale before conversion` {
        @Test func `Huge components can form a finite small ratio`() throws {
            let huge = powerOfTwo(4096)
            let fraction = try Rational(numerator: huge + 1, denominator: huge * 2 + 1)
            #expect(fraction.approximation(as: Float16.self) == 0.5)
            #expect(fraction.approximation(as: Float.self) == 0.5)
            #expect(fraction.approximation(as: Double.self) == 0.5)
            #expect((-fraction).approximation(as: Double.self) == -0.5)
        }

        @Test(arguments: [1, 60, 64, 65, 190, 700] as [Int])
        func `no neighbour of the result is nearer to a ratio of any width`(width: Int) throws {
            var state: UInt64 = 0x9E37_79B9_7F4A_7C15 &+ UInt64(width)
            func number() -> Integer {
                var value = Integer.one
                for _ in 1..<width {
                    state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
                    value = (value << 1) + Integer(state >> 63)
                }
                return value
            }
            for _ in 0..<100 {
                let ratio = try Rational(numerator: number(), denominator: number())
                let result = ratio.approximation(as: Double.self)
                let distance = try (ratio - Rational(exactly: result)).absolute
                #expect(distance <= (try ratio - Rational(exactly: result.nextUp)).absolute)
                #expect(distance <= (try ratio - Rational(exactly: result.nextDown)).absolute)
            }
        }

        @Test(arguments: [3, 64, 200] as [Int])
        func `a ratio on or beside a halfway point rounds as the exact value does`(width: Int) throws {
            let divisor = (Integer(1) << width) + 1
            let halfway = (Integer(1) << 53) + 1
            func rounded(_ numerator: Integer) -> Double {
                Rational.approximation(of: numerator, over: divisor, as: Double.self)
            }
            #expect(rounded(halfway * divisor) == 0x1p53)
            #expect(rounded(halfway * divisor + 1) == 0x1p53 + 2)
            #expect(rounded(halfway * divisor - 1) == 0x1p53)
            #expect(rounded((halfway + 2) * divisor) == 0x1p53 + 4)
        }

        @Test
        func `a ratio rounds to the nearest value of every precision, also one wider than a signed word`() throws {
            let widest = Integer(UInt64.max)
            #expect(Rational.approximation(of: widest, over: .one, as: Double.self) == 0x1p64)
            #expect(Rational.approximation(of: (Integer(1) << 24) + .one, over: .one, as: Float.self) == 0x1p24)
            #expect(Rational.approximation(of: -widest, over: Integer(2), as: Double.self) == -0x1p63)
            #if arch(x86_64) && !os(Windows)
                #expect(Rational.approximation(of: widest, over: .one, as: Float80.self) == Float80(UInt64.max))
                #expect(Rational.approximation(of: widest * Integer(3), over: Integer(3), as: Float80.self) == Float80(UInt64.max))
            #endif
        }

        @Test func `Binary fractions preserve destination subnormal values`() throws {
            let denominator = powerOfTwo(24)
            let fraction = try Rational(numerator: 1, denominator: denominator)
            #expect(fraction.approximation(as: Float16.self) == .leastNonzeroMagnitude)
            #expect((-fraction).approximation(as: Float16.self) == -.leastNonzeroMagnitude)
            #expect(try Rational(numerator: 1, denominator: denominator * 2).approximation(as: Float16.self) == 0)
            #expect(try Rational(numerator: 3, denominator: denominator * 2).approximation(as: Float16.self) == 2 * Float16.leastNonzeroMagnitude)
        }
    }
}

extension `Rational Floating Point Tests` {
    @Suite struct `Floating point values convert to rationals exactly and back unchanged` {
        @Test func `Finite Float16 values across every binade convert exactly and back to themselves`() throws {
            try stride(from: UInt16.min, through: UInt16.max, by: 7).map(Float16.init(bitPattern:)).filter(\.isFinite).forEach { value in
                let exact = try Rational(exactly: value)
                #expect(Float16(exact) == value)
                #expect(exact.approximation(as: Float16.self) == value)
                #expect(Double(exact) == Double(value))
            }
        }

        @Test func `Exact conversion keeps every binary digit`() throws {
            #expect(try Rational(exactly: 0.1) == Rational(numerator: 3_602_879_701_896_397, denominator: powerOfTwo(55)))
            #expect(try Rational(exactly: -12.25) == Rational("-49/4"))
            #expect(try Rational(exactly: Double.leastNonzeroMagnitude) == Rational(numerator: 1, denominator: powerOfTwo(1074)))
            #expect(try Rational(exactly: Double.greatestFiniteMagnitude) == Rational(powerOfTwo(1024) - powerOfTwo(971)))
            #expect(try Rational(exactly: -0.0) == .zero)
            #expect(try Rational(exactly: Float(1) / 3).approximation(as: Float.self) == Float(1) / 3)
            for value in [Double.nan, .infinity, -.infinity] {
                #expect(throws: Rational.Error.unrepresentable) { try Rational(exactly: value) }
            }
        }

        @Test func `A value whose exponent no integer in memory can hold is unrepresentable`() throws {
            #expect(throws: Rational.Error.unrepresentable) { try Rational(exactly: Distant(near: 1.5)) }
            #expect(try Rational(exactly: Distant(near: 0)) == .zero)
        }

        @Test func `Floating point initializers equal approximation`() throws {
            let value = try Rational(numerator: 2, denominator: 3, polarity: .negative)
            #expect(Double(value) == value.approximation(as: Double.self))
            #expect(Float(value) == value.approximation(as: Float.self))
            #expect(Double(Rational.half) == 0.5)
        }
    }

    @Suite struct `Rounding to a denominator finds the nearest fraction` {
        @Test func `A fixed denominator gives the nearest multiple with ties away from zero`() throws {
            for numerator in (-40...40) {
                for denominator in (1...12) {
                    let value = try Rational(numerator: numerator, denominator: denominator)
                    for grid in [1, 2, 3, 8, 120] {
                        let result = try value.rounded(denominator: grid)
                        #expect((result * Rational(grid)).denominator == 1)
                        let distance = (result - value).absolute * Rational(grid) * 2
                        #expect(distance <= 1)
                        if distance == 1 { #expect(result.absolute > value.absolute) }
                    }
                }
            }
            #expect(try Rational(numerator: 5, denominator: 8).rounded(denominator: 4) == Rational("3/4"))
            #expect(try Rational(exactly: 0.3).rounded(denominator: 120) == Rational("3/10"))
            #expect(throws: Rational.Error.denominator) { try Rational.half.rounded(denominator: 0) }
        }

        @Test func `A bounded denominator gives the closest fraction found by brute force`() throws {
            for numerator in (-24...24) {
                for denominator in (1...16) {
                    let value = try Rational(numerator: numerator, denominator: denominator)
                    for bound in (1...7) {
                        let candidates = try (1...bound).flatMap { q in
                            let scaled = value * Rational(q)
                            return try [scaled.floor, scaled.ceiling].map { try Rational(numerator: $0, denominator: Integer(q)) }
                        }
                        let nearest = candidates.map { ($0 - value).absolute }.min()!
                        let expected = candidates.filter { ($0 - value).absolute == nearest }.max { $0.absolute < $1.absolute }!
                        let result = try value.rounded(denominator: ...bound)
                        #expect(result == expected)
                        #expect(result.denominator <= Integer(bound))
                    }
                }
            }
            let pi = try Rational(exactly: Double.pi)
            #expect(try pi.rounded(denominator: ...7) == Rational("22/7"))
            #expect(try pi.rounded(denominator: ...1000) == Rational("355/113"))
            #expect(try Rational.half.rounded(denominator: ...2) == .half)
            #expect(throws: Rational.Error.denominator) { try Rational.half.rounded(denominator: ...0) }
        }
    }
}

extension `Rational Floating Point Tests` {
    @Suite struct `A float literal is the decimal it is written as` {
        @Test func `Decimal literals read as their digits over a power of ten`() throws {
            let eight: Rational = 1.6
            #expect(eight == (try Rational(numerator: 8, denominator: 5)))
            let tenth: Rational = 0.1
            #expect(tenth == Rational("1/10"))
            #expect(tenth + 0.2 == 0.3)
            let negative: Rational = -12.25
            #expect(negative == Rational("-49/4"))
            let whole: Rational = 3.0
            #expect(whole == 3)
            let zero: Rational = -0.0
            #expect(zero == .zero)
        }

        @Test func `Literals in exponent form read exactly`() throws {
            let small: Rational = 1e-6
            #expect(small == (try Rational(10).raised(to: -6)))
            let large: Rational = 1e16
            #expect(large == (try Rational(10).raised(to: 16)))
            let scaled: Rational = 2.5e-3
            #expect(scaled == Rational("1/400"))
        }

        @Test func `A literal is not the binary value of the same Double`() throws {
            let tenth: Rational = 0.1
            #expect(tenth != (try Rational(exactly: 0.1)))
            #expect(tenth == (try Rational(exactly: 0.1).rounded(denominator: ...1_000_000)))
        }
    }
}

private func powerOfTwo(_ exponent: Int) -> Integer {
    (0..<exponent).reduce(Integer.one) { value, _ in value * 2 }
}

extension `Rational Floating Point Tests` {
    @Suite struct `Approximation rounds once to the nearest value` {
        @Test func `Short decimals give the value the same digits give`() throws {
            #expect(try #require(Rational("0.73627062")).approximation(as: Float.self) == 0.73627062)
            #expect(try #require(Rational("-666395.02")).approximation(as: Float.self) == -666395.02)
            #expect(try #require(Rational("0.4702")).approximation(as: Float16.self) == 0.4702)
        }

        @Test func `A quotient just above a midpoint is not rounded twice`() throws {
            let value = try #require(Rational("9007199254740995/3"))
            #expect(value.approximation(as: Double.self).bitPattern == 0x4325_5555_5555_5557)
            let scaled = value.approximation(scaled: Double.self)
            #expect(Double(sign: .plus, exponent: scaled.exponent, significand: scaled.significand).bitPattern == 0x4325_5555_5555_5557)
        }

        @Test func `Ties round to the even neighbour, among subnormals too`() throws {
            #expect(try #require(Rational("9007199254740993")).approximation(as: Double.self) == 9_007_199_254_740_992)
            #expect(try #require(Rational("-9007199254740995")).approximation(as: Double.self) == -9_007_199_254_740_996)
            let unit = powerOfTwo(24)
            #expect(try Rational(numerator: 5, denominator: unit * 2).approximation(as: Float16.self) == 2 * Float16.leastNonzeroMagnitude)
            #expect(try Rational(numerator: 7, denominator: unit * 2).approximation(as: Float16.self) == 4 * Float16.leastNonzeroMagnitude)
            #expect(Rational(powerOfTwo(16)).approximation(as: Float16.self) == .infinity)
        }

        @Test func `A ratio that is not in lowest terms rounds as the reduced one`() throws {
            let tops: [Integer] = [0, 1, -7, 22, 1_000_003]
            let bottoms: [Integer] = [3, 7, Integer(1) << 70]
            let shares: [Integer] = [1, 6, Integer(1) << 90]
            for top in tops {
                for bottom in bottoms {
                    for share in shares {
                        let value = try Rational(numerator: top, denominator: bottom)
                        let rounded = Rational.approximation(of: top * share, over: bottom * share, as: Double.self)
                        #expect(rounded == value.approximation(as: Double.self))
                        let scaled = Rational.approximation(of: top * share, over: bottom * share, scaled: Double.self)
                        #expect(scaled == value.approximation(scaled: Double.self))
                    }
                }
            }
        }

        @Test func `The scaled form has no least exponent`() throws {
            let tiny = try Rational(numerator: -3, denominator: powerOfTwo(5000))
            let scaled = tiny.approximation(scaled: Double.self)
            #expect(scaled.significand == -1.5)
            #expect(scaled.exponent == -4999)
            #expect(Rational.zero.approximation(scaled: Double.self) == (0, 0))
        }

        @Test func `A float literal reads as written only up to fifteen significant digits`() throws {
            let value: Rational = 0.123456789012345
            #expect(value == Rational("123456789012345/1000000000000000"))
            let longer: Rational = 0.1000000000000000000001
            #expect(longer == Rational("1/10"))
        }
    }
}

extension `Rational Floating Point Tests` {
    @Suite struct `A root of a degree above the largest Int exists where the root does` {
        @Test func `One, zero and minus one are their own root of the largest odd degree`() {
            #expect(Rational.one.root(UInt64.max) == .one)
            #expect(Rational.zero.root(UInt64.max) == .zero)
            #expect((-Rational.one).root(UInt64.max) == -Rational.one)
            #expect(Rational(2).root(UInt64.max) == nil)
        }
    }
}

extension `Rational Floating Point Tests` {
    @Suite struct `A ratio of two integers reads as a division of floating point values does` {
        @Test func `A zero denominator gives an infinity or no number`() {
            #expect(Rational.approximation(of: 3, over: 0, as: Double.self) == .infinity)
            #expect(Rational.approximation(of: -3, over: 0, as: Double.self) == -.infinity)
            #expect(Rational.approximation(of: 0, over: 0, as: Double.self).isNaN)
            #expect(Rational.approximation(of: 3, over: 0, scaled: Double.self) == (.infinity, 0))
            #expect(Rational.approximation(of: -3, over: 0, scaled: Double.self) == (-.infinity, 0))
            #expect(Rational.approximation(of: 0, over: 0, scaled: Double.self).significand.isNaN)
        }

        @Test func `A negative denominator turns the sign`() {
            #expect(Rational.approximation(of: 3, over: -2, as: Double.self) == -1.5)
            #expect(Rational.approximation(of: -3, over: -2, as: Double.self) == 1.5)
            #expect(Rational.approximation(of: 3, over: -2, scaled: Double.self) == (-1.5, 0))
            #expect(Rational.approximation(of: -3, over: -2, scaled: Double.self) == (1.5, 0))
        }
    }

    @Suite struct `Approximation holds at the ends of a format` {
        @Test func `Every subnormal Float16 and its halfway points round to even`() throws {
            let halves = powerOfTwo(25)
            for count in 0...2048 {
                let value = try Rational(numerator: Integer(count), denominator: halves).approximation(as: Float16.self)
                let even = count % 4 == 3 ? count / 2 + 1 : count / 2
                #expect(value.bitPattern == UInt16(even))
            }
        }

        @Test func `A wide ratio beside a subnormal halfway point rounds to its own side`() throws {
            let share = powerOfTwo(300)
            let whole = share * powerOfTwo(1075)
            for count in [1, 2, 3, 4, 5, 1001] {
                let middle = Integer(2 * count + 1) * share
                let below = try Rational(numerator: middle - 1, denominator: whole)
                let above = try Rational(numerator: middle + 1, denominator: whole)
                #expect(below.approximation(as: Double.self).bitPattern == UInt64(count))
                #expect(above.approximation(as: Double.self).bitPattern == UInt64(count + 1))
            }
        }

        @Test func `A ratio just below a power of two rounds up to it`() throws {
            let share = powerOfTwo(200)
            let value = try Rational(numerator: share * 4 - 1, denominator: share)
            #expect(value.approximation(as: Double.self) == 4)
            #expect(value.approximation(as: Float.self) == 4)
            let scaled = value.approximation(scaled: Double.self)
            #expect(Double(sign: .plus, exponent: scaled.exponent, significand: scaled.significand) == 4)
        }
    }

    @Suite struct `A float literal states a finite number` {
        @Test func `The largest finite value reads as its shortest decimal`() throws {
            let largest = Rational(floatLiteral: .greatestFiniteMagnitude)
            #expect(largest == (try Rational(17_976_931_348_623_157).multiplied(by: Rational(10).raised(to: 292))))
        }

        #if os(macOS) || os(Linux) || os(Windows)
            @Test(.hang) func `An infinite value and no number stop the program`() async {
                await #expect(processExitsWith: .failure) { _ = Rational(floatLiteral: .infinity) }
                await #expect(processExitsWith: .failure) { _ = Rational(floatLiteral: .nan) }
            }
        #endif
    }
}
