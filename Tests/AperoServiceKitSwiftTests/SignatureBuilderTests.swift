import XCTest
@testable import AperoServiceKitSwift
#if canImport(Security)
import Security
#endif

final class SignatureBuilderTests: XCTestCase {

    // Generate an RSA keypair in-memory, return (publicKeyPEM, privateKey ref) for round-trip tests.
    private func makeRSAKeyPair() throws -> (publicKeyPEM: String, privateKey: SecKey) {
        let attrs: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeySizeInBits as String: 2048
        ]
        var err: Unmanaged<CFError>?
        guard let privateKey = SecKeyCreateRandomKey(attrs as CFDictionary, &err) else {
            throw err!.takeRetainedValue() as Error
        }
        guard let publicKey = SecKeyCopyPublicKey(privateKey) else {
            XCTFail("Failed to copy public key"); throw NSError(domain: "t", code: -1)
        }
        // Export public key as raw PKCS#1 data → base64 (SignatureBuilder accepts either PKCS#1 raw or SPKI).
        guard let raw = SecKeyCopyExternalRepresentation(publicKey, &err) as Data? else {
            throw err!.takeRetainedValue() as Error
        }
        let pem = """
        -----BEGIN RSA PUBLIC KEY-----
        \(raw.base64EncodedString())
        -----END RSA PUBLIC KEY-----
        """
        return (pem, privateKey)
    }

    // MARK: - Round-trip: encrypt then decrypt → assert payload

    func testRSAPKCS1WithoutNonce() throws {
        let (pem, priv) = try makeRSAKeyPair()
        let apiKey = "test-api-key"
        let ts = 1735632000000
        let sig = try SignatureBuilder.rsaPKCS1(
            apiKey: apiKey, publicKeyPEM: pem, timestamp: ts, nonce: nil
        )
        let cipher = Data(base64Encoded: sig)!
        var err: Unmanaged<CFError>?
        let plain = SecKeyCreateDecryptedData(priv, .rsaEncryptionPKCS1, cipher as CFData, &err) as Data?
        XCTAssertNotNil(plain)
        XCTAssertEqual(String(data: plain!, encoding: .utf8), "\(ts)@@@\(apiKey)")
    }

    func testRSAPKCS1WithNonce() throws {
        let (pem, priv) = try makeRSAKeyPair()
        let apiKey = "another-key"
        let ts = 1735632100000
        let nonce = "abc123XYZ"
        let sig = try SignatureBuilder.rsaPKCS1(
            apiKey: apiKey, publicKeyPEM: pem, timestamp: ts, nonce: nonce
        )
        let cipher = Data(base64Encoded: sig)!
        var err: Unmanaged<CFError>?
        let plain = SecKeyCreateDecryptedData(priv, .rsaEncryptionPKCS1, cipher as CFData, &err) as Data?
        XCTAssertEqual(String(data: plain!, encoding: .utf8), "\(ts)@@@\(apiKey)@@@\(nonce)")
    }

    func testRSAPKCS1InvalidPEMThrows() {
        XCTAssertThrowsError(
            try SignatureBuilder.rsaPKCS1(
                apiKey: "k", publicKeyPEM: "not-a-pem", timestamp: 0, nonce: nil
            )
        ) { error in
            guard case ApeError.encodingFailed = error as? ApeError ?? .invalidURL else {
                XCTFail("Expected .encodingFailed, got \(error)"); return
            }
        }
    }

    // MARK: - defaultNonce

    func testDefaultNonceDefaultLength() {
        let n = SignatureBuilder.defaultNonce()
        XCTAssertEqual(n.count, 24)
        XCTAssertTrue(n.allSatisfy { $0.isLetter || $0.isNumber })
    }

    func testDefaultNonceCustomLength() {
        let n = SignatureBuilder.defaultNonce(length: 16)
        XCTAssertEqual(n.count, 16)
    }

    // MARK: - SigningConfig integration with ApeConfig.buildHeaders

    func testSigningConfigInjectsSignatureHeader() throws {
        let (pem, _) = try makeRSAKeyPair()
        let cfg = ApeConfig(
            appName: "Test",
            baseURL: URL(string: "https://x.test/")!,
            apiKey: "api-key-1",
            signingConfig: SigningConfig(publicKeyPEM: pem, nonceProvider: nil)
        )
        let headers = cfg.buildHeaders(method: "GET", path: "ping", timestamp: 1700000000000)
        XCTAssertNotNil(headers["x-api-signature"])
        XCTAssertFalse(headers["x-api-signature"]!.isEmpty)
    }

    func testSigningConfigSkippedWhenApiKeyNil() throws {
        let (pem, _) = try makeRSAKeyPair()
        let cfg = ApeConfig(
            appName: "Test",
            baseURL: URL(string: "https://x.test/")!,
            apiKey: nil,
            signingConfig: SigningConfig(publicKeyPEM: pem)
        )
        let headers = cfg.buildHeaders(method: "GET", path: "ping", timestamp: 1700000000000)
        XCTAssertNil(headers["x-api-signature"])
    }

    func testSignatureProviderFallbackWhenNoSigningConfig() {
        let cfg = ApeConfig(
            appName: "Test",
            baseURL: URL(string: "https://x.test/")!,
            apiKey: "k",
            signatureProvider: { _, _, _, ts in "legacy-sig-\(ts)" }
        )
        let headers = cfg.buildHeaders(method: "GET", path: "ping", timestamp: 1700000000000)
        XCTAssertEqual(headers["x-api-signature"], "legacy-sig-1700000000000")
    }

    func testSigningConfigTakesPrecedenceOverProvider() throws {
        let (pem, _) = try makeRSAKeyPair()
        let cfg = ApeConfig(
            appName: "Test",
            baseURL: URL(string: "https://x.test/")!,
            apiKey: "k",
            signatureProvider: { _, _, _, _ in "should-not-be-used" },
            signingConfig: SigningConfig(publicKeyPEM: pem, nonceProvider: nil)
        )
        let headers = cfg.buildHeaders(method: "GET", path: "ping", timestamp: 1700000000000)
        XCTAssertNotEqual(headers["x-api-signature"], "should-not-be-used")
    }
}
