extension Category {
    public func changes(name typedName: String, iconID typedIconID: String, colorID typedColorID: String)
        -> CategoryChanges
    {
        CategoryChanges(
            name: typedName.withoutOuterSpaces == name.withoutOuterSpaces ? nil : typedName,
            iconID: typedIconID == iconID ? nil : typedIconID,
            colorID: typedColorID == colorID ? nil : typedColorID)
    }
}
