import CoreDomain

/// A model with an Interest that `InterestSheet` edits.
protocol InterestEditing: AnyObject {
    var typedInterest: TypedInterest { get }
    func changeInterest(to text: String)
    func closeInterest()
}
