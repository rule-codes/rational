import Integer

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
