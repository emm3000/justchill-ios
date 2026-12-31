/// The rows of one list that mean something, in the order of the file, and how many of the others there were.
struct LandingRows<Value> {
    let values: [Value]
    let leftOutCount: Int

    /// `value` answers nil for a row that cannot be read. Of the rest, the last one with each id stays.
    init<Row, ID: Hashable>(_ rows: [Row], id: (Value) -> ID, value: (Row) -> Value?) {
        var seen = Set<ID>()
        let latestFirst = rows.compactMap(value).reversed().filter { seen.insert(id($0)).inserted }
        values = latestFirst.reversed()
        leftOutCount = rows.count - values.count
    }
}
