extension Swift::BinaryFloatingPoint {
    public init(_ value: Rational) {
        self = value.approximation(as: Self.self)
    }
}
