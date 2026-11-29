import Flutter
import UIKit
import GoogleMaps
import MusicKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let mapsKey = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
       !mapsKey.isEmpty,
       !mapsKey.hasPrefix("$(") {
      GMSServices.provideAPIKey(mapsKey)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()
    UIDevice.current.isBatteryMonitoringEnabled = true
    let deviceChannel = FlutterMethodChannel(name: "app.musico/device", binaryMessenger: messenger)
    deviceChannel.setMethodCallHandler { call, result in
      guard call.method == "getBatteryLevel" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let level = UIDevice.current.batteryLevel
      result(level < 0 ? nil : Int((level * 100).rounded()))
    }

    let musicChannel = FlutterMethodChannel(name: "app.musico/apple_music", binaryMessenger: messenger)
    musicChannel.setMethodCallHandler { call, result in
      Task { @MainActor in
        do {
          if #available(iOS 15.0, *) {
            try await self.handleAppleMusic(call, result: result)
          } else {
            result(FlutterError(code: "unsupported", message: "Apple Music requires iOS 15 or later.", details: nil))
          }
        } catch {
          result(FlutterError(code: "apple_music_error", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  @available(iOS 15.0, *)
  private func handleAppleMusic(_ call: FlutterMethodCall, result: @escaping FlutterResult) async throws {
    let player = ApplicationMusicPlayer.shared
    switch call.method {
    case "authorize":
      let status = await MusicAuthorization.request()
      result(status == .authorized)
    case "search":
      guard MusicAuthorization.currentStatus == .authorized,
            let query = call.arguments as? String, !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        result(FlutterError(code: "not_authorized", message: "Apple Music authorization is required.", details: nil))
        return
      }
      var request = MusicCatalogSearchRequest(term: query, types: [Song.self])
      request.limit = 25
      let response = try await request.response()
      let songs = response.songs.map { song in
        [
          "id": song.id.rawValue,
          "title": song.title,
          "artist": song.artistName,
          "album": song.albumTitle ?? "",
          "artworkUrl": song.artwork?.url(width: 400, height: 400)?.absoluteString ?? "https://music.apple.com/assets/music/itunes_icon_256.png",
          "durationMillis": Int((song.duration ?? 0) * 1000),
        ] as [String: Any]
      }
      result(songs)
    case "play":
      guard MusicAuthorization.currentStatus == .authorized else {
        result(FlutterError(code: "not_authorized", message: "Apple Music authorization is required.", details: nil))
        return
      }
      let subscription = try await MusicSubscription.current
      guard subscription.canPlayCatalogContent else {
        result(FlutterError(code: "subscription_required", message: "An Apple Music subscription is required.", details: nil))
        return
      }
      guard let songID = call.arguments as? String else {
        result(FlutterError(code: "invalid_song", message: "Invalid Apple Music song ID.", details: nil))
        return
      }
      let request = MusicCatalogResourceRequest<Song>(matching: \.id, equalTo: MusicItemID(songID))
      let songs = try await request.response().items
      guard let song = songs.first else {
        result(FlutterError(code: "song_not_found", message: "Song is not available in this storefront.", details: nil))
        return
      }
      player.queue = [song]
      try await player.play()
      result(nil)
    case "pause":
      player.pause()
      result(nil)
    case "resume":
      try await player.play()
      result(nil)
    case "next":
      try await player.skipToNextEntry()
      result(nil)
    case "previous":
      try await player.skipToPreviousEntry()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
