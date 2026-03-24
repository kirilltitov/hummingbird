//
// This source file is part of the Hummingbird server framework project
// Copyright (c) the Hummingbird authors
//
// See LICENSE.txt for license information
// SPDX-License-Identifier: Apache-2.0
//

import Foundation
import HTTPTypes
import Hummingbird
import HummingbirdTesting
import Logging
import Testing

struct JSONCodingTests {
    struct User: ResponseCodable {
        let name: String
        let email: String
        let age: Int
    }

    struct Error: Swift.Error {}

    @Test func testDecode() async throws {
        let router = Router()
        router.put("/user") { request, context -> HTTPResponse.Status in
            guard let user = try? await request.decode(as: User.self, context: context) else { throw HTTPError(.badRequest) }
            #expect(user.name == "John Smith")
            #expect(user.email == "john.smith@email.com")
            #expect(user.age == 25)
            return .ok
        }
        let app = Application(responder: router.buildResponder())
        try await app.test(.router) { client in
            let body = #"{"name": "John Smith", "email": "john.smith@email.com", "age": 25}"#
            try await client.execute(uri: "/user", method: .put, body: ByteBufferAllocator().buffer(string: body)) {
                #expect($0.status == .ok)
            }
        }
    }

    @Test func testEncode() async throws {
        let router = Router()
        router.get("/user") { _, _ -> User in
            User(name: "John Smith", email: "john.smith@email.com", age: 25)
        }
        let app = Application(responder: router.buildResponder())
        try await app.test(.router) { client in
            try await client.execute(uri: "/user", method: .get) { response in
                let user = try JSONDecoder().decodeByteBuffer(User.self, from: response.body)
                #expect(user.name == "John Smith")
                #expect(user.email == "john.smith@email.com")
                #expect(user.age == 25)
            }
        }
    }

    @Test func testEncode2() async throws {
        let router = Router()
        router.get("/json") { _, _ in
            ["message": "Hello, world!"]
        }
        let app = Application(responder: router.buildResponder())
        try await app.test(.router) { client in
            try await client.execute(uri: "/json", method: .get) { response in
                #expect(String(buffer: response.body) == #"{"message":"Hello, world!"}"#)
            }
        }
    }

    @Test func testEncodeCustomStatus() async throws {
        let router = Router()
        router.post("/user") { request, context -> Response in
            let user = User(name: "John Smith", email: "john.smith@email.com", age: 25)
            return try user.response(from: request, context: context, status: .created, additionalHeaders: .init())
        }
        let app = Application(responder: router.buildResponder())
        try await app.test(.router) { client in
            try await client.execute(uri: "/user", method: .post) { response in
                #expect(response.status == .created)
                let user = try JSONDecoder().decodeByteBuffer(User.self, from: response.body)
                #expect(user.name == "John Smith")
            }
        }
    }

    @Test func testEncodeAdditionalHeaders() async throws {
        let router = Router()
        router.get("/user") { request, context -> Response in
            let user = User(name: "John Smith", email: "john.smith@email.com", age: 25)
            var additionalHeaders = HTTPFields()
            additionalHeaders.append(.init(name: .xCustomHeader, value: "custom-value"))
            return try user.response(from: request, context: context, status: .ok, additionalHeaders: additionalHeaders)
        }
        let app = Application(responder: router.buildResponder())
        try await app.test(.router) { client in
            try await client.execute(uri: "/user", method: .get) { response in
                #expect(response.status == .ok)
                #expect(response.headers[.xCustomHeader] == "custom-value")
                let user = try JSONDecoder().decodeByteBuffer(User.self, from: response.body)
                #expect(user.name == "John Smith")
            }
        }
    }

    @Test func testEncodeCustomStatusAndHeaders() async throws {
        let router = Router()
        router.post("/user") { request, context -> Response in
            let user = User(name: "John Smith", email: "john.smith@email.com", age: 25)
            var additionalHeaders = HTTPFields()
            additionalHeaders.append(.init(name: .xResourceID, value: "42"))
            return try user.response(from: request, context: context, status: .created, additionalHeaders: additionalHeaders)
        }
        let app = Application(responder: router.buildResponder())
        try await app.test(.router) { client in
            try await client.execute(uri: "/user", method: .post) { response in
                #expect(response.status == .created)
                #expect(response.headers[.xResourceID] == "42")
                let user = try JSONDecoder().decodeByteBuffer(User.self, from: response.body)
                #expect(user.name == "John Smith")
            }
        }
    }

    @Test func testEncodeStringCustomStatus() async throws {
        let router = Router()
        router.post("/text") { request, context -> Response in
            try "Hello, world!".response(from: request, context: context, status: .created, additionalHeaders: .init())
        }
        let app = Application(responder: router.buildResponder())
        try await app.test(.router) { client in
            try await client.execute(uri: "/text", method: .post) { response in
                #expect(response.status == .created)
                #expect(String(buffer: response.body) == "Hello, world!")
            }
        }
    }
}

extension HTTPField.Name {
    static let xCustomHeader = Self("X-Custom-Header")!
    static let xResourceID = Self("X-Resource-ID")!
}
