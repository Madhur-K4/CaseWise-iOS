import Testing
@testable import com_srmist_casewise

@Suite("Sign-up name and email")
struct ProfileDetailsValidatorTests {
    @Test("Names are required, trimmed and limited")
    func names() {
        #expect(ProfileDetailsValidator.nameError("") == "Enter your name.")
        #expect(ProfileDetailsValidator.nameError("   ") == "Enter your name.")
        #expect(ProfileDetailsValidator.nameError("A") == "Enter your full name.")
        #expect(ProfileDetailsValidator.nameError(String(repeating: "a", count: 81)) != nil)
        #expect(ProfileDetailsValidator.nameError("Priya Sharma") == nil)
        #expect(ProfileDetailsValidator.normalizedName("  Priya   Sharma ") == "Priya Sharma")
    }

    @Test("Emails must look like real addresses", arguments: [
        ("name@example.com", true), ("first.last+law@uni.ac.in", true), (" Name@Example.COM ", true),
        ("", false), ("name@", false), ("name@example", false), ("@example.com", false),
        ("name@@example.com", false), ("name example@x.com", false), ("name@example..com", false),
    ])
    func emails(email: String, valid: Bool) {
        #expect((ProfileDetailsValidator.emailError(email) == nil) == valid)
    }

    @Test("Emails are stored trimmed and lower-cased")
    func emailNormalisation() {
        #expect(ProfileDetailsValidator.normalizedEmail(" Name@Example.COM ") == "name@example.com")
    }
}
