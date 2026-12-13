#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Rational
    import Testing

    extension Allocations {
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let fraction: Rational = Rational("3/4") ?? .zero
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let other: Rational = Rational("-5/6") ?? .zero
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let square: Rational = Rational("9/4") ?? .zero
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let whole: Rational = Rational(3)
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let eight: Swift.Int = 8
        // WHY: never mutated after init; the count reads it so the call is not folded at compile time.
        nonisolated(unsafe) static let real: Swift.Double = 1.5

        @Test
        func `Rational.+(_:_:) adds over a common denominator`() {
            // CEILING: The greatest common divisors, quotients, products and sum are new integers, and each value keeps its words on the heap.
            Self.record("Rational.+(_:_:)", expected: 12) {
                Benchmark.consume(Self.fraction + Self.other)
            }
        }

        @Test
        func `Rational.+=(_:_:) adds over a common denominator`() {
            // CEILING: The greatest common divisors, quotients, products and sum are new integers, and each value keeps its words on the heap.
            Self.record("Rational.+=(_:_:)", expected: 12) {
                Benchmark.consume(
                    {
                        var value = Self.fraction
                        value += Self.other
                        return value
                    }()
                )
            }
        }

        @Test
        func `Rational.-(_:_:) subtracts over a common denominator`() {
            // CEILING: The greatest common divisors, quotients, products and difference are new integers, and each value keeps its words on the heap.
            Self.record("Rational.-(_:_:)", expected: 20) {
                Benchmark.consume(Self.fraction - Self.other)
            }
        }

        @Test
        func `Rational.-=(_:_:) subtracts over a common denominator`() {
            // CEILING: The greatest common divisors, quotients, products and difference are new integers, and each value keeps its words on the heap.
            Self.record("Rational.-=(_:_:)", expected: 20) {
                Benchmark.consume(
                    {
                        var value = Self.fraction
                        value -= Self.other
                        return value
                    }()
                )
            }
        }

        @Test
        func `Rational.*(_:_:) multiplies across reduced factors`() {
            // CEILING: The greatest common divisors, quotients and products are new integers, and each value keeps its words on the heap.
            Self.record("Rational.*(_:_:)", expected: 19) {
                Benchmark.consume(Self.fraction * Self.other)
            }
        }

        @Test
        func `Rational.*=(_:_:) multiplies across reduced factors`() {
            // CEILING: The greatest common divisors, quotients and products are new integers, and each value keeps its words on the heap.
            Self.record("Rational.*=(_:_:)", expected: 19) {
                Benchmark.consume(
                    {
                        var value = Self.fraction
                        value *= Self.other
                        return value
                    }()
                )
            }
        }

        @Test
        func `Rational.<(_:_:) compares cross products`() {
            // CEILING: The two cross products are new integers.
            Self.record("Rational.<(_:_:)", expected: 2) {
                Benchmark.consume(Self.fraction < Self.other)
            }
        }

        @Test
        func `Rational.adding(_:) adds over a common denominator`() {
            // CEILING: The greatest common divisors, quotients, products and sum are new integers, and each value keeps its words on the heap.
            Self.record("Rational.adding(_:)", expected: 12) {
                Benchmark.consume(Self.fraction.adding(Self.other))
            }
        }

        @Test
        func `Rational.subtracting(_:) subtracts over a common denominator`() {
            // CEILING: The greatest common divisors, quotients, products and difference are new integers, and each value keeps its words on the heap.
            Self.record("Rational.subtracting(_:)", expected: 20) {
                Benchmark.consume(Self.fraction.subtracting(Self.other))
            }
        }

        @Test
        func `Rational.multiplied(by:) multiplies across reduced factors`() {
            // CEILING: The greatest common divisors, quotients and products are new integers, and each value keeps its words on the heap.
            Self.record("Rational.multiplied(by:)", expected: 19) {
                Benchmark.consume(Self.fraction.multiplied(by: Self.other))
            }
        }

        @Test
        func `Rational.divided(by:) multiplies by the inverse`() {
            // CEILING: The greatest common divisors, quotients and products are new integers, and each value keeps its words on the heap.
            Self.record("Rational.divided(by:)", expected: 19) {
                do throws(Rational.Error) { Benchmark.consume(try Self.fraction.divided(by: Self.other)) } catch {}
            }
        }

        @Test
        func `Rational.inverted() swaps a reduced fraction`() {
            Self.record("Rational.inverted()", expected: 0) {
                do throws(Rational.Error) { Benchmark.consume(try Self.fraction.inverted()) } catch {}
            }
        }

        @Test
        func `Rational.applying(to:) multiplies and converts back`() {
            // CEILING: The integer becomes a rational, is multiplied and is converted back.
            Self.record("Rational.applying(to:)", expected: 13) {
                do throws(Rational.Error) { Benchmark.consume(try Self.fraction.applying(to: Self.eight)) } catch {}
            }
        }

        @Test
        func `Rational.quotient(dividing:) divides an integer`() {
            // CEILING: The integer, quotient and remainder are new integers.
            Self.record("Rational.quotient(dividing:)", expected: 3) {
                do throws(Rational.Error) { Benchmark.consume(try Self.whole.quotient(dividing: Self.eight)) } catch {}
            }
        }

        @Test
        func `Rational.root(_:) takes the root of both parts`() {
            // CEILING: Newton's method makes a new integer at each step, for the numerator and the denominator.
            Self.record("Rational.root(_:)", expected: 29) {
                Benchmark.consume(Self.square.root(2))
            }
        }

        @Test
        func `Rational.floor divides with remainder`() {
            // CEILING: The quotient, remainder and the step down are new integers.
            Self.record("Rational.floor", expected: 2) {
                Benchmark.consume(Self.other.floor)
            }
        }

        @Test
        func `Rational.ceiling divides with remainder`() {
            Self.record("Rational.ceiling", expected: 0) {
                Benchmark.consume(Self.other.ceiling)
            }
        }

        @Test
        func `Rational.magnitude checks its rational against zero`() {
            // CEILING: The magnitude compares the rational with zero by cross products.
            Self.record("Rational.magnitude", expected: 3) {
                Benchmark.consume(Self.other.magnitude)
            }
        }

        @Test
        func `Rational.description writes both parts in decimal`() {
            // CEILING: The decimal text of each part and the result are strings.
            Self.record("Rational.description", expected: 6) {
                Benchmark.consume(Self.fraction.description)
            }
        }

        @Test
        func `Rational.zero keeps the denominator one`() {
            // CEILING: The denominator one keeps its word on the heap.
            Self.record("Rational.zero", expected: 1) {
                Benchmark.consume(Rational.zero)
            }
        }

        @Test
        func `Rational.one shares one integer one`() {
            // CEILING: Numerator and denominator share one integer, which keeps its word on the heap.
            Self.record("Rational.one", expected: 1) {
                Benchmark.consume(Rational.one)
            }
        }

        @Test
        func `Rational.half keeps one and two`() {
            // CEILING: The integers one and two each keep their words on the heap.
            Self.record("Rational.half", expected: 3) {
                Benchmark.consume(Rational.half)
            }
        }

        @Test
        func `Rational.init(_:) converts an integer`() {
            // CEILING: The integer and the denominator one each keep their words on the heap.
            Self.record("Rational.init(_:)", expected: 2) {
                Benchmark.consume(Rational(Self.eight))
            }
        }

        @Test
        func `Rational.init(exactly:) keeps the significand and its power of two`() {
            // CEILING: The odd significand and the power of two each keep their words on the heap.
            Self.record("Rational.init(exactly:)", expected: 2) {
                do throws(Rational.Error) { Benchmark.consume(try Rational(exactly: Self.real)) } catch {}
            }
        }

        @Test
        func `Rational.init(floatLiteral:) parses the literal as decimal text`() {
            // CEILING: The literal is written as text, split and parsed digit by digit into integers.
            Self.record("Rational.init(floatLiteral:)", expected: 23) {
                Benchmark.consume(Rational(floatLiteral: Self.real))
            }
        }

        @Test
        func `Rational.init(_:) parses a fraction`() {
            // CEILING: The text splits into parts, each part is parsed into an integer, and the fraction reduces.
            Self.record("Rational.init(_:)", expected: 13) {
                Benchmark.consume(Rational("3/4"))
            }
        }
    }
#endif
