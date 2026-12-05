import Foundation
import SwiftData

@MainActor
final class DataBus {
    static let shared = DataBus()

    enum Kind {
        case local
        case remote
    }

    private var handlers: [UUID: (Kind) -> Void] = [:]

    func observe(_ handler: @escaping (Kind) -> Void) {
        handlers[UUID()] = handler
    }

    func bump(_ kind: Kind) {
        for handler in handlers.values {
            handler(kind)
        }
    }
}

@MainActor
enum LocalStore {
    static func commit(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            SyncService.shared?.fail("Не удалось сохранить изменения. \(error.localizedDescription)")
            return
        }
        SyncService.shared?.noteLocalEdit()
        DataBus.shared.bump(.local)
    }
}
