import Integer

extension Rational {
    /// The seconds a `Duration` lasts, exactly: its whole seconds and its attoseconds, negative for a negative
    /// duration.
    public init(seconds duration: Swift::Duration) {
        let (seconds, attoseconds) = duration.components
        self = Self(Integer(seconds)) + Self(reducing: Integer(attoseconds), denominator: Integer(1_000_000_000_000_000_000 as Int64))
    }
}
