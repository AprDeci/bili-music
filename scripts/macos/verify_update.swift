import CryptoKit
import Foundation

let args = CommandLine.arguments
guard args.count == 4,
      let info = NSDictionary(contentsOfFile: args[1]),
      let encoded = info["SUPublicEDKey"] as? String,
      let data = Data(base64Encoded: encoded),
      let key = try? Curve25519.Signing.PublicKey(rawRepresentation: data),
      let signature = Data(base64Encoded: args[3]),
      key.isValidSignature(signature, for: try Data(contentsOf: URL(fileURLWithPath: args[2]))) else {
  FileHandle.standardError.write(Data("DMG signature does not match the app's Sparkle public key\n".utf8))
  exit(1)
}
