public struct SignInRequest: Codable {
  public let email: String?
  public let phoneNumber: String?
  public let username: String?

  init(identifier: FlowIdentifier) {
    switch identifier {
    case .email(let email):
      self.email = email
      self.phoneNumber = nil
      self.username = nil
    case .phoneNumber(let phoneNumber):
      self.email = nil
      self.phoneNumber = phoneNumber
      self.username = nil
    case .username(let username):
      self.email = nil
      self.phoneNumber = nil
      self.username = username
    }
  }
}
