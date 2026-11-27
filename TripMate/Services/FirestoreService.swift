import Foundation
import FirebaseFirestore

/// All private user data lives under users/{uid}. The security rules in firebase/firestore.rules
/// reject any request where request.auth.uid does not match the path segment.
protocol FirestoreServing {
    func profile(uid: String) async throws -> UserProfile?
    func saveProfile(_ profile: UserProfile) async throws

    func favorites(uid: String) async throws -> [FavoriteDestination]
    func addFavorite(uid: String, favorite: FavoriteDestination) async throws
    func removeFavorite(uid: String, destinationID: String) async throws
    func isFavorite(uid: String, destinationID: String) async throws -> Bool

    func trips(uid: String) async throws -> [Trip]
    func createTrip(uid: String, trip: Trip) async throws
    func updateTrip(uid: String, trip: Trip) async throws
    func deleteTrip(uid: String, tripID: String) async throws

    func activities(uid: String, tripID: String) async throws -> [Activity]
    func addActivity(uid: String, tripID: String, activity: Activity) async throws
    func updateActivity(uid: String, tripID: String, activity: Activity) async throws
    func deleteActivity(uid: String, tripID: String, activityID: String) async throws
}

final class FirestoreService: FirestoreServing {
    private var db: Firestore { Firestore.firestore() }

    private func userDocument(_ uid: String) throws -> DocumentReference {
        guard !uid.isEmpty else { throw AppError.unauthorized }
        return db.collection("users").document(uid)
    }

    private func favoritesCollection(_ uid: String) throws -> CollectionReference {
        try userDocument(uid).collection("favorites")
    }

    private func tripsCollection(_ uid: String) throws -> CollectionReference {
        try userDocument(uid).collection("trips")
    }

    private func activitiesCollection(_ uid: String, _ tripID: String) throws -> CollectionReference {
        guard !tripID.isEmpty else { throw AppError.notFound }
        return try tripsCollection(uid).document(tripID).collection("activities")
    }

    func profile(uid: String) async throws -> UserProfile? {
        let snapshot = try await userDocument(uid).getDocument()
        guard snapshot.exists else { return nil }
        var profile = try snapshot.data(as: UserProfile.self)
        // The document ID is the authoritative uid even if an older document omits `id`.
        profile.id = snapshot.documentID
        return profile
    }

    func saveProfile(_ profile: UserProfile) async throws {
        try await userDocument(profile.id).setData(from: profile, merge: true)
    }

    func favorites(uid: String) async throws -> [FavoriteDestination] {
        let snapshot = try await favoritesCollection(uid).order(by: "savedAt", descending: true).getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: FavoriteDestination.self) }
    }

    func addFavorite(uid: String, favorite: FavoriteDestination) async throws {
        guard !favorite.destinationID.isEmpty else { throw AppError.notFound }
        let ref = try favoritesCollection(uid).document(favorite.destinationID)
        try await ref.setData(from: favorite, merge: true)
    }

    func removeFavorite(uid: String, destinationID: String) async throws {
        try await favoritesCollection(uid).document(destinationID).delete()
    }

    func isFavorite(uid: String, destinationID: String) async throws -> Bool {
        let snapshot = try await favoritesCollection(uid).document(destinationID).getDocument()
        return snapshot.exists
    }

    func trips(uid: String) async throws -> [Trip] {
        let snapshot = try await tripsCollection(uid).order(by: "startDate", descending: false).getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: Trip.self) }
    }

    func createTrip(uid: String, trip: Trip) async throws {
        let ref = try tripsCollection(uid).document(trip.id)
        try await ref.setData(from: trip, merge: false)
    }

    func updateTrip(uid: String, trip: Trip) async throws {
        try await tripsCollection(uid).document(trip.id).setData(from: trip, merge: true)
    }

    func deleteTrip(uid: String, tripID: String) async throws {
        // Firestore does not cascade deletes. Remove the subcollection explicitly.
        let snapshot = try await activitiesCollection(uid, tripID).getDocuments()
        for document in snapshot.documents {
            try await document.reference.delete()
        }
        try await tripsCollection(uid).document(tripID).delete()
    }

    func activities(uid: String, tripID: String) async throws -> [Activity] {
        let snapshot = try await activitiesCollection(uid, tripID).order(by: "date", descending: false).getDocuments()
        return try snapshot.documents.compactMap { try $0.data(as: Activity.self) }
    }

    func addActivity(uid: String, tripID: String, activity: Activity) async throws {
        let ref = try activitiesCollection(uid, tripID).document(activity.id)
        try await ref.setData(from: activity, merge: false)
    }

    func updateActivity(uid: String, tripID: String, activity: Activity) async throws {
        try await activitiesCollection(uid, tripID).document(activity.id).setData(from: activity, merge: true)
    }

    func deleteActivity(uid: String, tripID: String, activityID: String) async throws {
        try await activitiesCollection(uid, tripID).document(activityID).delete()
    }
}
