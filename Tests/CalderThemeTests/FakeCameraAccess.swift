#if os(iOS)
    import AVFoundation
    @testable import CalderTheme

    /// A camera-access fake whose authorization status the test controls.
    @MainActor final class FakeCameraAccess {
        var status: AVAuthorizationStatus
        let grantsAccess: Bool
        let hasCamera: Bool
        private(set) var requestCount = 0
        /// How often the scanner checked the status, which it does each time it starts the camera.
        private(set) var statusChecks = 0

        init(status: AVAuthorizationStatus, grantsAccess: Bool, hasCamera: Bool = true) {
            self.status = status
            self.grantsAccess = grantsAccess
            self.hasCamera = hasCamera
        }

        var access: BarcodeScannerCameraAccess {
            BarcodeScannerCameraAccess(
                isCameraAvailable: { self.hasCamera },
                authorizationStatus: {
                    self.statusChecks += 1
                    return self.status
                },
                requestAccess: {
                    self.requestCount += 1
                    self.status = self.grantsAccess ? .authorized : .denied
                    return self.grantsAccess
                }
            )
        }
    }
#endif
