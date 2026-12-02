import Capacitor
import GameKit

@objc(GameCenterPlugin)
public class GameCenterPlugin: CAPPlugin, CAPBridgedPlugin, GKGameCenterControllerDelegate {
    public let identifier = "GameCenterPlugin"
    public let jsName = "GameCenter"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "signIn", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "submitScore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "showLeaderboards", returnType: CAPPluginReturnPromise)
    ]
    private var handlerSet = false
    private var lastError = ""

    private func ensureHandler() {
        if handlerSet { return }
        handlerSet = true
        GKLocalPlayer.local.authenticateHandler = { [weak self] vc, error in
            DispatchQueue.main.async {
                if let vc = vc {
                    self?.bridge?.viewController?.present(vc, animated: true)
                    return
                }
                self?.lastError = error?.localizedDescription ?? ""
            }
        }
    }

    public override func load() {
        DispatchQueue.main.async { self.ensureHandler() }
    }

    @objc func signIn(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.ensureHandler()
            call.resolve(["authenticated": GKLocalPlayer.local.isAuthenticated, "error": self.lastError])
        }
    }

    @objc func submitScore(_ call: CAPPluginCall) {
        guard GKLocalPlayer.local.isAuthenticated else { call.reject("not authenticated"); return }
        guard let id = call.getString("leaderboardId"),
              let num = call.options["score"] as? NSNumber else { call.reject("bad arguments"); return }
        GKLeaderboard.submitScore(num.intValue, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [id]) { error in
            if let error = error { call.reject(error.localizedDescription) } else { call.resolve() }
        }
    }

    @objc func showLeaderboards(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            guard GKLocalPlayer.local.isAuthenticated else { call.reject("not authenticated"); return }
            let vc = GKGameCenterViewController(state: .leaderboards)
            vc.gameCenterDelegate = self
            self.bridge?.viewController?.present(vc, animated: true)
            call.resolve()
        }
    }

    public func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        gameCenterViewController.dismiss(animated: true)
    }
}
