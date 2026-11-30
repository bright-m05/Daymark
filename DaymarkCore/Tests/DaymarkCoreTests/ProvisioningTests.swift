import Foundation
import Testing
@testable import DaymarkCore

@Test func extractsResignedGroupsFromEmbeddedProfile() throws {
    let group = "group.app.daymark.shared.ABC123"
    let plist = try PropertyListSerialization.data(fromPropertyList: ["Entitlements": ["com.apple.security.application-groups": [group]]], format: .xml, options: 0)
    let cms = Data([0x30,0x82,0xff]) + plist + Data([0x00,0xff])
    #expect(ProvisioningGroups.read(cms) == [group])
    #expect(ProvisioningGroups.read(Data("broken".utf8)).isEmpty)
}
@Test func resolvesResignedGroupInsteadOfOriginalAndRejectsAmbiguity() throws {
    let base = "group.app.daymark.shared", actual = base + ".ABC123"
    #expect(try ProvisioningGroups.resolve(base: base, declared: [actual], hinted: [], accessible: { $0 == actual }) == actual)
    #expect(try ProvisioningGroups.resolve(base: base, declared: [], hinted: [actual], accessible: { $0 == actual }) == actual)
    #expect(throws: (any Error).self) { try ProvisioningGroups.resolve(base: base, declared: [actual], hinted: [], accessible: { _ in false }) }
    #expect(throws: (any Error).self) { try ProvisioningGroups.resolve(base: base, declared: [actual,base+".OTHER"], hinted: [], accessible: { _ in true }) }
    #expect(throws: (any Error).self) { try ProvisioningGroups.resolve(base: base, declared: ["group.other.app"], hinted: [], accessible: { $0 == "group.other.app" }) }
}
