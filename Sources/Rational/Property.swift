public import Addition
public import Property
public import Subtraction
public import Tagged

extension Property {
    public func exact(_ other: Base) -> Base where Tag == Addition, Base == Rational {
        base.adding(other)
    }

    public func exact(_ other: Base) -> Base where Tag == Subtraction, Base == Rational {
        base.subtracting(other)
    }

    public func exact<T: ~Copyable & ~Escapable>(_ other: Base) -> Base
    where Tag == Addition, Base == Tagged<T, Rational> {
        base.adding(other)
    }

    public func exact<T: ~Copyable & ~Escapable>(_ other: Base) -> Base
    where Tag == Subtraction, Base == Tagged<T, Rational> {
        base.subtracting(other)
    }
}
