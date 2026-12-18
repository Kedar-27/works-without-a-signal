import Testing
@testable import FieldVisits

@Suite("Smoke")
struct SmokeTests {
    @Test("The test target links against the app")
    func appModuleLoads() {
        #expect(Bool(true))
    }
}
