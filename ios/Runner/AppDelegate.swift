import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// iOS cannot block a screenshot. It CAN tell when the screen is being
  /// recorded/mirrored (UIScreen.isCaptured) - a blur shield covers the app then.
  private var privacyShield: UIVisualEffectView?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let started = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    observeScreenCapture()
    return started
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  // MARK: - Screen capture shield

  private func observeScreenCapture() {
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(screenCaptureChanged),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )
    screenCaptureChanged()
  }

  @objc private func screenCaptureChanged() {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      if UIScreen.main.isCaptured {
        self.showPrivacyShield()
      } else {
        self.hidePrivacyShield()
      }
    }
  }

  private func showPrivacyShield() {
    guard privacyShield == nil, let window = keyWindow() else { return }
    let blur = UIVisualEffectView(effect: UIBlurEffect(style: .regular))
    blur.frame = window.bounds
    blur.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    blur.isUserInteractionEnabled = true
    window.addSubview(blur)
    privacyShield = blur
  }

  private func hidePrivacyShield() {
    privacyShield?.removeFromSuperview()
    privacyShield = nil
  }

  private func keyWindow() -> UIWindow? {
    return UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
  }
}
