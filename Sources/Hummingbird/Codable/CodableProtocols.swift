//
// This source file is part of the Hummingbird server framework project
// Copyright (c) the Hummingbird authors
//
// See LICENSE.txt for license information
// SPDX-License-Identifier: Apache-2.0
//

import HTTPTypes

/// protocol for encoders generating a Response
public protocol ResponseEncoder {
    /// Encode value returned by handler to ``HummingbirdCore/Response``
    ///
    /// - Parameters:
    ///   - value: value to encode
    ///   - request: request that generated this value
    ///   - context: Request context
    func encode(_ value: some Encodable, from request: Request, context: some RequestContext) throws -> Response

    /// Encode value returned by handler to ``HummingbirdCore/Response`` with a custom status and additional headers
    ///
    /// - Parameters:
    ///   - value: value to encode
    ///   - request: request that generated this value
    ///   - context: Request context
    ///   - status: HTTP response status code
    ///   - additionalHeaders: additional HTTP headers to include in the response
    func encode(
        _ value: some Encodable,
        from request: Request,
        context: some RequestContext,
        status: HTTPResponse.Status,
        additionalHeaders: HTTPFields,
    ) throws -> Response
}

extension ResponseEncoder {
    /// Default implementation: encodes value and then applies custom status and additional headers
    public func encode(
        _ value: some Encodable,
        from request: Request,
        context: some RequestContext,
        status: HTTPResponse.Status,
        additionalHeaders: HTTPFields,
    ) throws -> Response {
        var response = try encode(value, from: request, context: context)
        response.status = status
        for header in additionalHeaders {
            response.headers.append(header)
        }
        return response
    }
}

/// protocol for decoder deserializing from a Request body
public protocol RequestDecoder {
    /// Decode Swift object from ``HummingbirdCore/Request``
    /// - Parameters:
    ///   - type: type to decode to
    ///   - request: request
    ///   - context: Request context
    func decode<T: Decodable>(_ type: T.Type, from request: Request, context: some RequestContext) async throws -> T
}
