//  YouTubePlayer.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI
import WebKit
import UIKit
import Combine

// MARK: - Persistent YouTube player controller

@MainActor
final class YouTubePlayerController:
    NSObject,
    ObservableObject,
    WKNavigationDelegate,
    WKScriptMessageHandler {
    
    let objectWillChange = ObservableObjectPublisher()
    let webView: WKWebView
    
    var onVideoEnded: (() -> Void)?

    private var playbackMessageHandler: WeakScriptMessageHandler?
    private var loadedVideoID: String?
    private var pageLoaded = false
    private var desiredPlaying = true

    private var appOrigin: String {
        let bundleID = Bundle.main.bundleIdentifier
            ?? "com.drowse.app"

        return "https://\(bundleID.lowercased())"
    }

    override init() {
        let configuration = WKWebViewConfiguration()
        let messageHandler = WeakScriptMessageHandler()

        configuration.userContentController.add(
            messageHandler,
            name: "drowsePlayback"
        )

        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        webView = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        super.init()

        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.backgroundColor = .black
    }
    
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard
            message.name == "drowsePlayback",
            let event = message.body as? String,
            event == "ended"
        else {
            return
        }

        onVideoEnded?()
    }

    // Loads a new video only when its ID changes.
    // Playback updates do not reload the page.
    func configure(
        videoID: String,
        isPlaying: Bool
    ) {
        let playbackChanged = desiredPlaying != isPlaying
        desiredPlaying = isPlaying

        // Only send playback commands when the requested state changes.
        // Unrelated SwiftUI updates must never restart the video.
        guard loadedVideoID != videoID else {
            if playbackChanged {
                updatePlayback()
            }
            return
        }

        // Only load a new YouTube page when the video actually changes.
        loadedVideoID = videoID
        pageLoaded = false

        webView.loadHTMLString(
            makeHTML(
                videoID: videoID,
                appOrigin: appOrigin
            ),
            baseURL: URL(string: appOrigin)
        )
    }

    private func updatePlayback() {
        guard pageLoaded else {
            return
        }

        let playbackValue = desiredPlaying ? "true" : "false"

        webView.evaluateJavaScript(
            "window.drowseSetPlayback(\(playbackValue));"
        )
    }

    // MARK: - WKNavigationDelegate

    func webView(
        _ webView: WKWebView,
        didFinish navigation: WKNavigation!
    ) {
        pageLoaded = true
        updatePlayback()
    }

    // MARK: - HTML

    private func makeHTML(
        videoID: String,
        appOrigin: String
    ) -> String {
        let safeID = videoID.filter {
            $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_"
        }

        let autoplay = desiredPlaying ? "1" : "0"

        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta name="viewport"
        content="width=device-width,
        initial-scale=1.0,
        maximum-scale=1.0">

        <meta name="referrer"
        content="strict-origin-when-cross-origin">

        <style>
        html, body {
            margin: 0;
            padding: 0;
            width: 100%;
            height: 100%;
            overflow: hidden;
            background: #000000;
        }

        #player {
            position: absolute;
            width: 100%;
            height: 100%;
        }
        </style>
        </head>

        <body>
        <div id="player"></div>

        <script>
        var tag = document.createElement('script');
        tag.src = "https://www.youtube.com/iframe_api";
        document.head.appendChild(tag);

        window.drowsePlayer = null;
        window.drowseDesiredPlaying = \(autoplay) === 1;

        function onYouTubeIframeAPIReady() {
            window.drowsePlayer = new YT.Player('player', {
                width: '100%',
                height: '100%',
                videoId: '\(safeID)',

                playerVars: {
                    playsinline: 1,
                    controls: 1,
                    rel: 0,
                    modestbranding: 1,
                    enablejsapi: 1,
                    origin: '\(appOrigin)'
                },

        events: {
            onReady: function(event) {
                if (window.drowseDesiredPlaying) {
                    event.target.playVideo();
                }
            },

            onStateChange: function(event) {
                if (event.data === YT.PlayerState.ENDED) {
                    window.webkit.messageHandlers.drowsePlayback.postMessage(
                        'ended'
                    );
                }
            }
        }
            });
        }

        window.drowseSetPlayback = function(playing) {
            window.drowseDesiredPlaying = playing;

            if (!window.drowsePlayer) {
                return;
            }

            if (playing) {
                window.drowsePlayer.playVideo();
            } else {
                window.drowsePlayer.pauseVideo();
            }
        };
        </script>
        </body>
        </html>
        """
    }
}

private final class WeakScriptMessageHandler:
    NSObject,
    WKScriptMessageHandler {

    weak var delegate: WKScriptMessageHandler?

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        delegate?.userContentController(
            userContentController,
            didReceive: message
        )
    }
}

// MARK: - Player hosting view

final class YouTubePlayerContainerView: UIView {

    private let playerWebView: WKWebView

    init(playerWebView: WKWebView) {
        self.playerWebView = playerWebView

        super.init(frame: .zero)

        backgroundColor = .black
        clipsToBounds = true

        addSubview(playerWebView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        playerWebView.frame = bounds
    }
}

// MARK: - SwiftUI player surface

struct YouTubePlayer: UIViewRepresentable {

    let controller: YouTubePlayerController
    let videoID: String

    @Binding var isPlaying: Bool

    func makeUIView(
        context: Context
    ) -> YouTubePlayerContainerView {
        controller.configure(
            videoID: videoID,
            isPlaying: isPlaying
        )

        return YouTubePlayerContainerView(
            playerWebView: controller.webView
        )
    }

    func updateUIView(
        _ uiView: YouTubePlayerContainerView,
        context: Context
    ) {
        controller.configure(
            videoID: videoID,
            isPlaying: isPlaying
        )
    }
}
