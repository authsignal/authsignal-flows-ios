import Foundation
import Security
import UIKit

public class AuthsignalFlows {
  public let email: AuthsignalEmail
  public let sms: AuthsignalSms
  public let whatsapp: AuthsignalWhatsapp
  public let passkey: AuthsignalPasskey
  public let inapp: AuthsignalInApp
  public let push: AuthsignalPush
  public let session: AuthsignalSession

  private let flow: FlowContext

  public init(tenantId: String, apiUrl: String, clientId: String? = nil) {
    session = AuthsignalSession(tenantId: tenantId, apiUrl: apiUrl)

    flow = FlowContext(tenantId: tenantId, apiUrl: apiUrl, clientId: clientId, session: session)

    email = AuthsignalEmail(tenantId: tenantId, apiUrl: apiUrl, flow: flow)
    sms = AuthsignalSms(tenantId: tenantId, apiUrl: apiUrl, flow: flow)
    whatsapp = AuthsignalWhatsapp(tenantId: tenantId, apiUrl: apiUrl, flow: flow)
    passkey = AuthsignalPasskey(tenantId: tenantId, apiUrl: apiUrl, flow: flow)
    inapp = AuthsignalInApp(tenantId: tenantId, apiUrl: apiUrl, flow: flow)
    push = AuthsignalPush(tenantId: tenantId, apiUrl: apiUrl, flow: flow)
  }

  /// Identifies an existing user on a sign-in step.
  public func signIn(identifier: FlowIdentifier) async throws -> SignInResponse {
    return try await flow.signIn(identifier: identifier)
  }

  /// Identifies a new user on a sign-in step that allows sign-up.
  public func signUp(identifier: FlowIdentifier) async throws -> SignInResponse {
    return try await flow.signUp(identifier: identifier)
  }

  public func setChallengeToken(challengeToken: String) {
    TokenCache.shared.challengeToken = challengeToken
    TokenCache.shared.codeVerifier = nil
    TokenCache.shared.isCompleted = false
  }
}
