# rational

Use this package when you need an exact fraction: a factor, a quantity or an intermediate result that must never round or overflow, such as a unit conversion factor or a sum of many small parts.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/rational", branch: "main")`
- `.product(name: "Rational", package: "rational")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Rational` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Rational

- `Rational` (struct)
- `Rational.Error` (enum)
- `Rational.Magnitude` (typealias)
