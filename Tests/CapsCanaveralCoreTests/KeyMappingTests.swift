import Testing
@testable import CapsCanaveralCore

@Suite struct KeyMappingTests {
    private let ours = """
    RegistryID  Key                   Value
    100000b1e   UserKeyMapping   (
            {
            HIDKeyboardModifierMappingDst = 30064771181;
            HIDKeyboardModifierMappingSrc = 30064771129;
        }
    )
    100000c19   UserKeyMapping   (null)
    """

    @Test func emptyOutputHasNoEntries() {
        #expect(KeyMapping.entries(fromHidutilOutput: "100000b1e   UserKeyMapping   (null)").isEmpty)
        #expect(KeyMapping.hasForeignEntries(inHidutilOutput: "100000b1e   UserKeyMapping   (null)") == false)
    }

    @Test func parsesOurCapsLockEntry() {
        let entries = KeyMapping.entries(fromHidutilOutput: ours)
        #expect(entries == [KeyMapping.Entry(source: KeyMapping.capsLock, destination: KeyMapping.f18)])
        #expect(KeyMapping.hasForeignEntries(inHidutilOutput: ours) == false)
    }

    @Test func otherRemapIsForeign() {
        let other = """
        100000b1e   UserKeyMapping   (
                {
                HIDKeyboardModifierMappingDst = 30064771113;
                HIDKeyboardModifierMappingSrc = 30064771129;
            }
        )
        """
        #expect(KeyMapping.hasForeignEntries(inHidutilOutput: other))
    }

    @Test func extraEntryNextToOursIsForeign() {
        let mixed = ours + """

        100000c20   UserKeyMapping   (
                {
                HIDKeyboardModifierMappingSrc = 30064771300;
                HIDKeyboardModifierMappingDst = 30064771296;
            }
        )
        """
        #expect(KeyMapping.hasForeignEntries(inHidutilOutput: mixed))
    }

    @Test func setArgumentsMatchHidutilSyntax() {
        #expect(KeyMapping.setArgument(for: []) == "{\"UserKeyMapping\":[]}")
        #expect(
            KeyMapping.setArgument(for: [KeyMapping.capsLockToF18])
                == "{\"UserKeyMapping\":[{\"HIDKeyboardModifierMappingSrc\":30064771129,"
                + "\"HIDKeyboardModifierMappingDst\":30064771181}]}"
        )
    }
}
