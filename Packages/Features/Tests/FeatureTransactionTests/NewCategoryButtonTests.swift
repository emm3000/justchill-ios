import Testing

@testable import FeatureTransaction

struct NewCategoryButtonTests {
    @Test("it names what it creates, and with no name it says it whole to VoiceOver")
    func saysWhatItCreates() {
        let named = NewCategoryButton(name: "Mascotas", onTap: {})
        let unnamed = NewCategoryButton(name: nil, onTap: {})

        #expect(named.title == "Crear «Mascotas»")
        #expect(named.spokenText == "Crear «Mascotas»")
        #expect(unnamed.title == "Nueva")
        #expect(unnamed.spokenText == "Nueva categoría")
    }
}
