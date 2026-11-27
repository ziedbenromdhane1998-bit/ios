import Foundation
import FirebaseCore
import FirebaseAuth
import GoogleSignIn
import UIKit

protocol AuthServing {
    var currentUser: FirebaseAuth.User? { get }
    func listen(onChange: @escaping (FirebaseAuth.User?) -> Void) -> AuthStateDidChangeListenerHandle?
    func register(name: String, email: String, password: String) async throws
    func login(email: String, password: String) async throws
    @MainActor
    func signInWithGoogle(presenting controller: UIViewController) async throws
    func sendPasswordReset(email: String) async throws
    func logout() throws
}

final class AuthService: AuthServing {
    var currentUser: FirebaseAuth.User? { AppConfig.isFirebaseConfigured ? Auth.auth().currentUser : nil }

    func listen(onChange: @escaping (FirebaseAuth.User?) -> Void) -> AuthStateDidChangeListenerHandle? {
        guard AppConfig.isFirebaseConfigured else { return nil }
        return Auth.auth().addStateDidChangeListener { _, user in onChange(user) }
    }

    func register(name: String, email: String, password: String) async throws {
        guard AppConfig.isFirebaseConfigured else { throw AppError.notConfigured }
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        let changeRequest = result.user.createProfileChangeRequest()
        changeRequest.displayName = name
        try await changeRequest.commitChanges()
    }

    func login(email: String, password: String) async throws {
        guard AppConfig.isFirebaseConfigured else { throw AppError.notConfigured }
        _ = try await Auth.auth().signIn(withEmail: email, password: password)
    }

    @MainActor
    func signInWithGoogle(presenting controller: UIViewController) async throws {
        guard AppConfig.isFirebaseConfigured else { throw AppError.notConfigured }
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw AppError.googleSignInUnavailable
        }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        let result: GIDSignInResult = try await withCheckedThrowingContinuation { continuation in
            GIDSignIn.sharedInstance.signIn(withPresenting: controller) { signInResult, error in
                if let error {
                    continuation.resume(throwing: AppError.from(error))
                } else if let signInResult {
                    continuation.resume(returning: signInResult)
                } else {
                    continuation.resume(throwing: AppError.googleSignInUnavailable)
                }
            }
        }

        guard let idToken = result.user.idToken?.tokenString else {
            throw AppError.googleSignInUnavailable
        }
        let credential = GoogleAuthProvider.credential(
            withIDToken: idToken,
            accessToken: result.user.accessToken.tokenString
        )
        _ = try await Auth.auth().signIn(with: credential)
    }

    func sendPasswordReset(email: String) async throws {
        guard AppConfig.isFirebaseConfigured else { throw AppError.notConfigured }
        try await Auth.auth().sendPasswordReset(withEmail: email)
    }

    func logout() throws {
        GIDSignIn.sharedInstance.signOut()
        guard AppConfig.isFirebaseConfigured else { return }
        try Auth.auth().signOut()
    }
}
