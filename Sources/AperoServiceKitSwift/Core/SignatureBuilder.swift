import Foundation
#if canImport(Security)
import Security
#endif

/// Helper built-in build chữ ký `x-api-signature` theo spec §9 (RSA-PKCS1).
///
/// Hai payload format hợp lệ:
/// - `"{timestamp}@@@{apiKey}"` (không nonce).
/// - `"{timestamp}@@@{apiKey}@@@{nonce}"` (recommended).
///
/// Output: base64 string không xuống dòng — gán thẳng vào header `x-api-signature`.
public enum SignatureBuilder {

    /// Build chữ ký RSA-PKCS1, output base64.
    ///
    /// - Parameters:
    ///   - apiKey: API key của app (cùng giá trị với header `x-api-key`).
    ///   - publicKeyPEM: RSA public key PEM (có thể kèm hoặc bỏ header/footer `-----BEGIN/END PUBLIC KEY-----`).
    ///   - timestamp: Unix milliseconds (13-digit). Nên đọc từ `ApeClient.currentTimestamp()` để đồng bộ với server.
    ///   - nonce: Tuỳ chọn — nếu set, payload thêm `@@@{nonce}`.
    /// - Throws: `ApeError.encodingFailed` nếu PEM invalid hoặc RSA encrypt thất bại.
    public static func rsaPKCS1(
        apiKey: String,
        publicKeyPEM: String,
        timestamp: Int,
        nonce: String? = nil
    ) throws -> String {
        let payload: String
        if let nonce, !nonce.isEmpty {
            payload = "\(timestamp)@@@\(apiKey)@@@\(nonce)"
        } else {
            payload = "\(timestamp)@@@\(apiKey)"
        }
        guard let payloadData = payload.data(using: .utf8) else {
            throw ApeError.encodingFailed(
                underlying: NSError(
                    domain: "ApeKit.Signature",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "Payload UTF-8 encode failed"]
                )
            )
        }
        let key = try loadPublicKey(pem: publicKeyPEM)
        var err: Unmanaged<CFError>?
        guard let encrypted = SecKeyCreateEncryptedData(
            key,
            .rsaEncryptionPKCS1,
            payloadData as CFData,
            &err
        ) as Data? else {
            let underlying = err?.takeRetainedValue() as Error?
                ?? NSError(domain: "ApeKit.Signature", code: -2,
                           userInfo: [NSLocalizedDescriptionKey: "SecKeyCreateEncryptedData returned nil"])
            throw ApeError.encodingFailed(underlying: underlying)
        }
        return encrypted.base64EncodedString()
    }

    /// Default nonce generator — alphanumeric, độ dài tuỳ chọn (mặc định 24).
    /// Range hợp lệ theo spec: 15–30 ký tự.
    public static func defaultNonce(length: Int = 24) -> String {
        let chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
        var out = ""
        out.reserveCapacity(length)
        for _ in 0..<length {
            out.append(chars.randomElement()!)
        }
        return out
    }

    // MARK: - Internal

    /// Parse PEM string → `SecKey` (RSA public).
    /// Chấp nhận cả PEM có header/footer `-----BEGIN PUBLIC KEY-----` lẫn raw base64.
    static func loadPublicKey(pem: String) throws -> SecKey {
        let base64 = pem
            .replacingOccurrences(of: "-----BEGIN PUBLIC KEY-----", with: "")
            .replacingOccurrences(of: "-----END PUBLIC KEY-----", with: "")
            .replacingOccurrences(of: "-----BEGIN RSA PUBLIC KEY-----", with: "")
            .replacingOccurrences(of: "-----END RSA PUBLIC KEY-----", with: "")
            .components(separatedBy: .whitespacesAndNewlines)
            .joined()
        guard let der = Data(base64Encoded: base64) else {
            throw ApeError.encodingFailed(
                underlying: NSError(
                    domain: "ApeKit.Signature",
                    code: -10,
                    userInfo: [NSLocalizedDescriptionKey: "PEM body is not valid base64"]
                )
            )
        }
        // PEM "BEGIN PUBLIC KEY" thường wrap trong SubjectPublicKeyInfo (SPKI/X.509).
        // SecKeyCreateWithData expects raw RSA modulus form (PKCS#1). Strip SPKI header nếu có.
        let rsaKeyData = stripSPKIHeaderIfPresent(der)
        let attrs: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass as String: kSecAttrKeyClassPublic
        ]
        var err: Unmanaged<CFError>?
        guard let key = SecKeyCreateWithData(rsaKeyData as CFData, attrs as CFDictionary, &err) else {
            let underlying = err?.takeRetainedValue() as Error?
                ?? NSError(domain: "ApeKit.Signature", code: -11,
                           userInfo: [NSLocalizedDescriptionKey: "SecKeyCreateWithData failed"])
            throw ApeError.encodingFailed(underlying: underlying)
        }
        return key
    }

    /// SPKI/X.509 wrapped public key bắt đầu bằng SEQUENCE chứa AlgorithmIdentifier (rsaEncryption OID
    /// `1.2.840.113549.1.1.1`) + BIT STRING. Nếu phát hiện 15-byte prefix chuẩn thì strip để lấy raw PKCS#1.
    private static func stripSPKIHeaderIfPresent(_ data: Data) -> Data {
        // Header chuẩn cho RSA SPKI 2048-bit/4096-bit:
        // 30 X 30 0D 06 09 2A 86 48 86 F7 0D 01 01 01 05 00 03 X 00 ...
        // 15-byte algorithm identifier sequence + BIT STRING prefix (3 bytes) = scan & skip.
        let bytes = [UInt8](data)
        // Tìm subsequence rsaEncryption OID
        let oid: [UInt8] = [0x06, 0x09, 0x2A, 0x86, 0x48, 0x86, 0xF7, 0x0D, 0x01, 0x01, 0x01]
        guard let idx = firstRange(of: oid, in: bytes) else {
            return data // có thể đã là raw PKCS#1
        }
        // Sau OID là `05 00` (NULL) rồi `03 <len> 00 <PKCS#1 SEQUENCE>`
        var p = idx + oid.count
        if p + 2 < bytes.count, bytes[p] == 0x05, bytes[p + 1] == 0x00 {
            p += 2
        }
        guard p < bytes.count, bytes[p] == 0x03 else {
            return data
        }
        p += 1
        // Skip length bytes
        if p < bytes.count {
            let lenByte = bytes[p]
            if lenByte & 0x80 != 0 {
                let n = Int(lenByte & 0x7F)
                p += 1 + n
            } else {
                p += 1
            }
        }
        // Skip leading null byte trong BIT STRING
        if p < bytes.count, bytes[p] == 0x00 {
            p += 1
        }
        guard p < bytes.count else { return data }
        return Data(bytes[p...])
    }

    private static func firstRange(of pattern: [UInt8], in bytes: [UInt8]) -> Int? {
        guard pattern.count <= bytes.count else { return nil }
        outer: for i in 0...(bytes.count - pattern.count) {
            for j in 0..<pattern.count where bytes[i + j] != pattern[j] {
                continue outer
            }
            return i
        }
        return nil
    }
}
