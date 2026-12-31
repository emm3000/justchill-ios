struct LandingRows<Value> {
    let values: [Value]
    let leftOutCount: Int

    init<Row, ID: Hashable>(_ rows: [Row], id: (Value) -> ID, value: (Row) -> Value?) {
        var seen = Set<ID>()
        let latestFirst = rows.compactMap(value).reversed().filter { seen.insert(id($0)).inserted }
        values = latestFirst.reversed()
        leftOutCount = rows.count - values.count
    }
}
