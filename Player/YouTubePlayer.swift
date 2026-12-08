//  YouTubePlayer.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.


import SwiftUI
import WebKit

struct YouTubePlayer: UIViewRepresentable {
    let videoID: String
    @Binding var isPlaying: Bool

    private var appOrigin: String {
        let bundleID = Bundle.main.bundleIdentifier
            ?? "com.drowse.app"

        return "https://\(bundleID.lowercased())"
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()

        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.backgroundColor = .black

        context.coordinator.desiredPlaying = isPlaying

        webView.loadHTMLString(
            makeHTML(
                videoID: videoID,
                appOrigin: appOrigin
            ),
            baseURL: URL(string: appOrigin)
        )

        return webView
    }

    func updateUIView(
        _ webView: WKWebView,
        context: Context
    ) {
        context.coordinator.desiredPlaying = isPlaying

        guard context.coordinator.loaded else {
            return
        }

        let playbackValue = isPlaying ? "true" : "false"

        webView.evaluateJavaScript(
            "window.drowseSetPlayback(\(playbackValue));"
        )
    }

    static func dismantleUIView(
        _ webView: WKWebView,
        coordinator: Coordinator
    ) {
        webView.navigationDelegate = nil
        webView.stopLoading()
    }

    // MARK: - HTML

    private func makeHTML(
        videoID: String,
        appOrigin: String
    ) -> String {
        let safeID = videoID.filter {
            $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_"
        }

        let autoplay = isPlaying ? "1" : "0"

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

    // MARK: - Coordinator

    final class Coordinator: NSObject, WKNavigationDelegate {
        var desiredPlaying = true
        var loaded = false

        func webView(
            _ webView: WKWebView,
            didFinish navigation: WKNavigation!
        ) {
            loaded = true

            let playbackValue = desiredPlaying
                ? "true"
                : "false"

            webView.evaluateJavaScript(
                "window.drowseSetPlayback(\(playbackValue));"
            )
        }
    }
}
