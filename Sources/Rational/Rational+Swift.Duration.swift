import Integer

extension Rational {
    public init(seconds duration: Swift::Duration) {
        let (seconds, attoseconds) = duration.components
        self = Self(Integer(seconds)) + Self(reducing: Integer(attoseconds), denominator: Integer(1_000_000_000_000_000_000 as Int64))
    }
}
