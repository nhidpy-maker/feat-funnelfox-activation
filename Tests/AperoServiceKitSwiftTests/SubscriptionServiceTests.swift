import XCTest
@testable import AperoServiceKitSwift

final class SubscriptionServiceTests: XCTestCase {

    let baseURL = URL(string: "https://api.example.com/v1")!

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    private func makeHTTP(tokenStore: TokenStore = TokenStore(accessToken: "a1", refreshToken: "r1")) -> HTTPClient {
        let config = ApeConfig(
            appName: "Test",
            baseURL: baseURL,
            sessionConfiguration: makeMockSessionConfig(),
            tokenStore: tokenStore
        )
        return HTTPClient(config: config)
    }

    private func readBody(_ req: URLRequest) -> Data? {
        req.httpBody ?? req.httpBodyStream.flatMap { stream -> Data? in
            stream.open()
            defer { stream.close() }
            var data = Data()
            var buffer = [UInt8](repeating: 0, count: 1024)
            while stream.hasBytesAvailable {
                let read = stream.read(&buffer, maxLength: buffer.count)
                if read <= 0 { break }
                data.append(buffer, count: read)
            }
            return data
        }
    }

    // MARK: - stripeRegister

    func testStripeRegisterIdentifiedReturnsUser() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { [self] req in
            XCTAssertEqual(req.url?.path, "/v1/subscriptions/stripe/register")
            XCTAssertEqual(req.httpMethod, "POST")
            capturedBody = readBody(req)
            let body = #"""
            {"statusCode":201,"message":"Success","data":{"user":{
              "id":"doc_midas_user_001",
              "externalUserId":"11111111-1111-1111-1111-111111111111",
              "externalPSPUserId":"cus_DOC123","email":"user@example.com",
              "isShadow":false,"packageId":null,
              "createdAt":"2026-06-02T10:09:14.192Z","updatedAt":"2026-06-02T10:09:14.192Z"
            }}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        let result = try await service.stripeRegister(email: "user@example.com")

        XCTAssertTrue(result.isIdentified)
        XCTAssertEqual(result.user?.id, "doc_midas_user_001")
        XCTAssertEqual(result.user?.externalPSPUserId, "cus_DOC123")
        XCTAssertEqual(result.user?.email, "user@example.com")
        XCTAssertEqual(result.user?.isShadow, false)
        XCTAssertNil(result.user?.packageId)

        let json = try XCTUnwrap(
            (capturedBody.flatMap { try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any]
        )
        XCTAssertEqual(json["email"] as? String, "user@example.com")
    }

    func testStripeRegisterNotIdentifiedReturnsNilUser() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":201,"message":"Success","data":{"user":null}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        let result = try await service.stripeRegister(email: "user@example.com")

        XCTAssertNil(result.user)
        XCTAssertFalse(result.isIdentified)
    }

    func testStripeRegisterDeviceConflictThrowsERR111() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":409,"message":"Device already has an active subscription; register the funnel purchase on a new device",
             "errorCode":"ERR111","timestamp":"2026-06-02T10:09:14.192Z","path":"/api/v1/subscriptions/stripe/register"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 409, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        do {
            _ = try await service.stripeRegister(email: "user@example.com")
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(let code, let errorCode, _, _) = error else {
                XCTFail("Expected .api, got \(error)")
                return
            }
            XCTAssertEqual(code, 409)
            XCTAssertEqual(errorCode, "ERR111")
        }
    }

    // MARK: - appleRegister

    func testAppleRegisterSendsTransactionIdAndDecodesResponse() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { [self] req in
            XCTAssertEqual(req.url?.path, "/v1/subscriptions/apple/register")
            XCTAssertEqual(req.httpMethod, "POST")
            capturedBody = readBody(req)
            let body = #"""
            {"statusCode":201,"message":"Success","data":{"registered":true,"originalTransactionId":"2000000812345678"}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        let result = try await service.appleRegister(
            originalTransactionId: "2000000812345678",
            appleProductId: "vn.apero.app.weekly"
        )

        XCTAssertTrue(result.registered)
        XCTAssertEqual(result.originalTransactionId, "2000000812345678")

        let json = try XCTUnwrap(
            (capturedBody.flatMap { try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any]
        )
        XCTAssertEqual(json["originalTransactionId"] as? String, "2000000812345678")
        XCTAssertEqual(json["appleProductId"] as? String, "vn.apero.app.weekly")
    }

    func testAppleRegisterOmitsProductIdWhenNil() async throws {
        var capturedBody: Data?
        MockURLProtocol.responder = { [self] req in
            capturedBody = readBody(req)
            let body = #"""
            {"statusCode":201,"message":"Success","data":{"registered":true,"originalTransactionId":"txn-1"}}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        _ = try await service.appleRegister(originalTransactionId: "txn-1")

        let json = try XCTUnwrap(
            (capturedBody.flatMap { try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any]
        )
        XCTAssertEqual(json["originalTransactionId"] as? String, "txn-1")
        XCTAssertNil(json["appleProductId"])
    }

    func testAppleRegisterMissingTransactionIdThrowsERR16() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":400,"message":"originalTransactionId must be a string",
             "errorCode":"ERR16","timestamp":"2026-06-06T13:22:14.954Z","path":"/api/v1/subscriptions/apple/register"}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        do {
            _ = try await service.appleRegister(originalTransactionId: "")
            XCTFail("Expected throw")
        } catch let error as ApeError {
            guard case .api(let code, let errorCode, _, _) = error else {
                XCTFail("Expected .api, got \(error)")
                return
            }
            XCTAssertEqual(code, 400)
            XCTAssertEqual(errorCode, "ERR16")
        }
    }

    // MARK: - current

    func testCurrentWithActiveStripeSubscription() async throws {
        MockURLProtocol.responder = { req in
            XCTAssertEqual(req.url?.path, "/v1/subscriptions/current")
            XCTAssertEqual(req.httpMethod, "GET")
            let body = #"""
            {"statusCode":200,"message":"Success","data":{
              "apple":{"customer":null,"allSubscriptions":[],"byProvider":[],"currentSubscriptions":[],"hasMultipleActiveWarning":false},
              "stripe":{
                "customer":{"id":"cmq1qqgyl0011mbtyvsppp3ou","email":"checkstatsus@gmail.com","externalPSPUserId":"cus_UeSzNfacD6ZeeE"},
                "allSubscriptions":[],
                "byProvider":[],
                "currentSubscriptions":[
                  {"id":"cmq1qo34u000kmbtyog0sull9","userId":"cmq1qqgyl0011mbtyvsppp3ou",
                   "appName":null,"bundleId":"stripe.bundle","productId":"prod_U1uM6dB0lEZ2Ex",
                   "stripe_priceId":"price_1T6hcfJtql7mvlnt3gDZL1rB","stripe_invoiceId":"in_1TfA37Jtql7mvlntiLzShSxk",
                   "stripe_price":999,"stripe_originalPrice":999,"stripe_discount":0,"paid":999,
                   "status":"ACTIVE","autoRenew":true,"provider":"stripe","currency":"usd",
                   "externalId":"sub_1TfA3AJtql7mvlntbl5aRISV","metadata":null,
                   "startAt":"2026-06-06T02:33:25.000Z","expiresAt":"2026-06-13T02:33:25.000Z",
                   "cancelledAt":null,"lastEventAt":"2026-06-06T02:33:28.000Z","lastEventId":"evt_1TfA3BJtql7mvlntm1l4HftD",
                   "createdAt":"2026-06-06T02:33:30.846Z","updatedAt":"2026-06-06T02:35:22.086Z",
                   "computedStatus":"ACTIVE","isCurrentlyActive":true}
                ],
                "hasMultipleActiveWarning":false
              }
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        let sub = try await service.current()

        XCTAssertTrue(sub.isActive)
        XCTAssertEqual(sub.apple?.currentSubscriptions?.isEmpty, true)
        XCTAssertEqual(sub.stripe?.customer?.email, "checkstatsus@gmail.com")
        XCTAssertEqual(sub.stripe?.currentSubscriptions?.count, 1)
        let item = try XCTUnwrap(sub.stripe?.currentSubscriptions?.first)
        XCTAssertEqual(item.stripePrice, 999)
        XCTAssertEqual(item.stripePriceId, "price_1T6hcfJtql7mvlnt3gDZL1rB")
        XCTAssertEqual(item.computedStatus, "ACTIVE")
        XCTAssertEqual(item.isCurrentlyActive, true)
        XCTAssertEqual(item.currency, "usd")
    }

    func testCurrentEmptyIsNotActive() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":200,"message":"Success","data":{
              "apple":{"customer":null,"allSubscriptions":[],"byProvider":[],"currentSubscriptions":[],"hasMultipleActiveWarning":false},
              "stripe":{"customer":null,"allSubscriptions":[],"byProvider":[],
                        "currentSubscriptions":[],"hasMultipleActiveWarning":false}
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        let sub = try await service.current()

        XCTAssertFalse(sub.isActive)
        XCTAssertNil(sub.apple?.customer)
        XCTAssertEqual(sub.apple?.currentSubscriptions?.isEmpty, true)
        XCTAssertNil(sub.stripe?.customer)
        XCTAssertEqual(sub.stripe?.currentSubscriptions?.isEmpty, true)
    }

    func testCurrentWithActiveAppleSubscription() async throws {
        MockURLProtocol.responder = { req in
            let body = #"""
            {"statusCode":200,"message":"Success","data":{
              "apple":{
                "customer":{"id":"cmostoxxw004dch01n1g83x7n","email":null,"externalPSPUserId":null},
                "allSubscriptions":[
                  {"id":"cmostoxyg004fch01bpg7iduz","userId":"cmostoxxw004dch01n1g83x7n",
                   "appName":null,"bundleId":"stripe.bundle","productId":"iip505.weekly.9.99",
                   "stripe_priceId":null,"stripe_invoiceId":null,"stripe_price":0,"stripe_originalPrice":0,
                   "stripe_discount":0,"paid":0,"status":"ACTIVE","autoRenew":true,"provider":"apple-store",
                   "currency":null,"externalId":"2000001162246591","metadata":null,
                   "startAt":"2026-06-05T16:08:29.868Z","expiresAt":"2026-06-12T16:09:28.000Z",
                   "cancelledAt":null,"createdAt":"2026-06-05T16:08:31.720Z","updatedAt":"2026-06-06T16:08:41.664Z",
                   "computedStatus":"ACTIVE","isCurrentlyActive":true}
                ],
                "byProvider":[],
                "currentSubscriptions":[
                  {"id":"cmostoxyg004fch01bpg7iduz","userId":"cmostoxxw004dch01n1g83x7n",
                   "appName":null,"bundleId":"stripe.bundle","productId":"iip505.weekly.9.99",
                   "stripe_priceId":null,"stripe_invoiceId":null,"stripe_price":0,"stripe_originalPrice":0,
                   "stripe_discount":0,"paid":0,"status":"ACTIVE","autoRenew":true,"provider":"apple-store",
                   "currency":null,"externalId":"2000001162246591","metadata":null,
                   "startAt":"2026-06-05T16:08:29.868Z","expiresAt":"2026-06-12T16:09:28.000Z",
                   "cancelledAt":null,"createdAt":"2026-06-05T16:08:31.720Z","updatedAt":"2026-06-06T16:08:41.664Z",
                   "computedStatus":"ACTIVE","isCurrentlyActive":true}
                ],
                "hasMultipleActiveWarning":false
              },
              "stripe":{"customer":null,"allSubscriptions":[],"byProvider":[],
                        "currentSubscriptions":[],"hasMultipleActiveWarning":false}
            }}
            """#
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(body.utf8))
        }
        let service = SubscriptionService(http: makeHTTP())
        let sub = try await service.current()

        XCTAssertTrue(sub.isActive)
        XCTAssertEqual(sub.apple?.currentSubscriptions?.count, 1)
        let item = try XCTUnwrap(sub.apple?.currentSubscriptions?.first)
        XCTAssertEqual(item.provider, "apple-store")
        XCTAssertEqual(item.productId, "iip505.weekly.9.99")
        XCTAssertEqual(item.externalId, "2000001162246591")
        XCTAssertNil(item.stripePriceId)
        XCTAssertNil(item.currency)
        XCTAssertEqual(item.isCurrentlyActive, true)
        XCTAssertTrue(sub.stripe?.currentSubscriptions?.isEmpty == true)
    }
}
