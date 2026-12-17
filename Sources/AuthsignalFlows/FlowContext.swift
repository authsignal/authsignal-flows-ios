import CryptoKit
import Foundation
import Security

final class FlowContext {
  private let api: FlowApiClient
  private let clientId: String?
  private let session: AuthsignalSession
  private let cache = TokenCache.shared

  init(tenantId: String, apiUrl: String, clientId: String?, session: AuthsignalSession) {
    self.api = FlowApiClient(tenantId: tenantId, apiUrl: apiUrl)
    self.clientId = clientId
    self.session = session
  }

  func withChallengeToken<T>(_ operation: (String) async throws -> T) async throws -> T {
    let challengeToken = try await currentOrNewChallengeToken()

    do {
      return try await operation(challengeToken)
    } catch AuthsignalError.flowExpired {
      guard let clientId, cache.codeVerifier != nil else {
        throw AuthsignalError.flowExpired
      }

      Logger.info("The flow has expired. Starting a new flow.")

      return try await operation(try await startFlow(clientId: clientId))
    }
  }

  func signIn(identifier: FlowIdentifier) async throws -> SignInResponse {
    let challengeToken = try await newChallengeToken()

    let response = try await api.signIn(challengeToken: challengeToken, identifier: identifier)

    try await update(action: response.action, challengeToken: response.challengeToken)

    return response
  }

  func signUp(identifier: FlowIdentifier) async throws -> SignInResponse {
    let challengeToken = try await newChallengeToken()

    let response = try await api.signUp(challengeToken: challengeToken, identifier: identifier)

    try await update(action: response.action, challengeToken: response.challengeToken)

    return response
  }

  func update(with response: VerifyResponse) async throws {
    try await update(action: response.action, challengeToken: response.challengeToken)
  }

  private func update(action: FlowAction, challengeToken: String) async throws {
    cache.update(action: action, challengeToken: challengeToken)

    guard action.state == .challengeSucceeded, let codeVerifier = cache.codeVerifier else {
      return
    }

    let verifyResponse = try await api.verify(challengeToken: challengeToken, codeVerifier: codeVerifier)

    guard let tokens = verifyResponse.session else {
      throw AuthsignalError.unexpected(code: "session_unavailable", message: "The flow completed without a session.")
    }

    await session.save(tokens)
  }

  private func newChallengeToken() async throws -> String {
    guard let clientId else {
      return try cache.requireChallengeToken()
    }

    return try await startFlow(clientId: clientId)
  }

  private func currentOrNewChallengeToken() async throws -> String {
    if let challengeToken = cache.challengeToken, !cache.isCompleted {
      return challengeToken
    }

    guard let clientId else {
      return try cache.requireChallengeToken()
    }

    return try await startFlow(clientId: clientId)
  }

  private func startFlow(clientId: String) async throws -> String {
    let codeVerifier = try Self.generateCodeVerifier()

    let response = try await api.start(
      clientId: clientId,
      codeChallenge: Self.codeChallenge(for: codeVerifier)
    )

    cache.challengeToken = response.challengeToken
    cache.codeVerifier = codeVerifier
    cache.isCompleted = false

    return response.challengeToken
  }

  private static func generateCodeVerifier() throws -> String {
    var bytes = [UInt8](repeating: 0, count: 32)

    let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)

    guard status == errSecSuccess else {
      throw AuthsignalError.unexpected(code: "unexpected_error", message: "Unable to generate a code verifier.")
    }

    return Data(bytes).base64URLEncodedString()
  }

  private static func codeChallenge(for codeVerifier: String) -> String {
    return Data(SHA256.hash(data: Data(codeVerifier.utf8))).base64URLEncodedString()
  }
}
