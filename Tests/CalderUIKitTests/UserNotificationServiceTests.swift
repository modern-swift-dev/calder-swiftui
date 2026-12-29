#if os(iOS) || os(visionOS) || targetEnvironment(macCatalyst)
    @testable import CalderUIKit
    import Foundation
    import Testing
    import UIKit
    import UserNotifications

    @Suite(.serialized, .timeLimit(.minutes(1)))
    @MainActor struct UserNotificationServiceTests {
        private final class Delegate: UserNotificationServiceDelegate {
            func willPresent(notification: UNNotification, completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
                completionHandler([])
            }

            func didReceiveNotification(response: UNNotificationResponse, completionHandler: @escaping () -> Void) {
                completionHandler()
            }

            func didReceiveNewToken(_ data: Data) {}
            func supportProvisionalNotificationState() -> Bool {
                false
            }

            func provisionalNotificationTrigger() -> UNTimeIntervalNotificationTrigger? {
                nil
            }

            func provisionalNotificationContent() -> UNNotificationContent? {
                nil
            }
        }

        /// Stands in for the notification center of an app whose user hasn't been asked yet. The test process can't
        /// use the real one, because it isn't an app.
        private final class UnansweredNotificationCenter: NSObject {
            private final class Settings: NSObject {
                @objc let authorizationStatus = UNAuthorizationStatus.notDetermined
            }

            private let allowed: Bool
            private let error: any Error?

            init(allowed: Bool, error: any Error?) {
                self.allowed = allowed
                self.error = error
            }

            @objc(getNotificationSettingsWithCompletionHandler:)
            func getNotificationSettings(_ completion: @escaping (AnyObject) -> Void) {
                completion(Settings())
            }

            @objc(requestAuthorizationWithOptions:completionHandler:)
            func requestAuthorization(_: UInt, _ completion: @escaping (Bool, NSError?) -> Void) {
                completion(allowed, error.map { $0 as NSError })
            }
        }

        @Test func `missing delegate completes callback`() async {
            let service = UserNotificationService(delegate: nil)
            await withCheckedContinuation { continuation in
                service.deliverToDelegate(orComplete: { continuation.resume() }, delivery: { _ in
                    Issue.record("A missing delegate must complete without delivery")
                    continuation.resume()
                })
            }
        }

        @Test func `released weak delegate completes callback`() async {
            let service = UserNotificationService(delegate: nil)
            var delegate: Delegate? = Delegate()
            service.delegate = delegate
            delegate = nil
            #expect(service.delegate == nil)

            await withCheckedContinuation { continuation in
                service.deliverToDelegate(orComplete: { continuation.resume() }, delivery: { _ in
                    Issue.record("The service must not retain its delegate")
                    continuation.resume()
                })
            }
        }

        @Test func `background callbacks deliver delegate and state on main actor`() async {
            let service = UserNotificationService(delegate: nil)
            let delegate = Delegate()
            service.delegate = delegate

            await withCheckedContinuation { continuation in
                DispatchQueue.global().async {
                    service.deliverToDelegate(orComplete: {
                        Issue.record("A live delegate must receive delivery")
                        continuation.resume()
                    }, delivery: { receivedDelegate in
                        MainActor.assertIsolated()
                        #expect(receivedDelegate === delegate)
                        #expect(!service.hasRequestedAuthorization)
                        #expect(!service.isEnabled)
                        continuation.resume()
                    })
                }
            }
        }

        @Test(arguments: [false, true]) func `answering the prompt is recorded immediately`(allowed: Bool) async throws {
            let service = UserNotificationService(delegate: nil)
            let replacement = try answerPrompt(allowed: allowed, error: nil)
            defer { replacement.restore() }

            try await service.updateNotificationEnabled(true)

            #expect(service.hasRequestedAuthorization)
            #expect(service.isEnabled == allowed)
        }

        @Test func `a request that fails before the answer isn't recorded`() async throws {
            let service = UserNotificationService(delegate: nil)
            let replacement = try answerPrompt(allowed: false, error: CocoaError(.userCancelled))
            defer { replacement.restore() }

            await #expect(throws: CocoaError.self) {
                try await service.updateNotificationEnabled(true)
            }

            #expect(!service.hasRequestedAuthorization)
            #expect(!service.isEnabled)
        }

        /// Answers the authorization request in place of the user, so the system never shows its prompt.
        private func answerPrompt(allowed: Bool, error: any Error?) throws -> MethodReplacement {
            let center = UnansweredNotificationCenter(allowed: allowed, error: error)
            let current: @convention(block) (AnyObject) -> AnyObject = { _ in center }
            let metaclass: AnyClass = try #require(object_getClass(UNUserNotificationCenter.self))
            return try #require(MethodReplacement(
                metaclass,
                #selector(UNUserNotificationCenter.current),
                with: current
            ))
        }

        @Test func `repeated registration does not duplicate subscriptions`() {
            let service = UserNotificationService(delegate: nil)
            service.didRegisterForRemoteNotifications()
            service.didRegisterForRemoteNotifications()
            service.didRegisterForRemoteNotifications()
            let before = service.permissionCheckCount

            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

            #expect(service.permissionCheckCount == before + 1)
        }

        @Test func `a foreground transition checks permissions once`() {
            let service = UserNotificationService(delegate: nil)
            service.didRegisterForRemoteNotifications()
            let before = service.permissionCheckCount

            // Returning to the foreground posts both notifications.
            NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil)
            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

            #expect(service.permissionCheckCount == before + 1)
        }
    }
#endif
