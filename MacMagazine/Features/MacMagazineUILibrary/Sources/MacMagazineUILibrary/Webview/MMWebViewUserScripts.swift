import Foundation
import WebKit

public enum MMWebViewUserScripts {
    @MainActor
    static var topPadding: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  var style = document.createElement('style');
                  style.innerHTML = `
                    html, body {
                      padding-top: 50px !important;
                    }
                  `;
                  document.head.appendChild(style);
                })();
                """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    @MainActor
    static var disableGallery: WKUserScript {
        WKUserScript(
            source: """
            var links = document.getElementsByClassName('fancybox');
            for(var i = 0; i < links.length; i++) {
                links[i].href = 'javascript:void(0);return false;';
            }
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    @MainActor
    static var disableNewGallery: WKUserScript {
        WKUserScript(
            source: """
            var links = document.getElementsByClassName('pk-image-popup');
            for(var i = 0; i < links.length; i++) {
                links[i].href = 'javascript:void(0);return false;';
            }
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    @MainActor
    static var galleryStateObserver: WKUserScript {
        WKUserScript(
            source: """
            (function() {
                if (window.__mmGalleryObserver) { return; }
                var selectors = '.pswp--open, .fancybox-container, #fancybox-overlay, .mfp-wrap';
                var lastState = null;
                function check() {
                    var open = !!document.querySelector(selectors);
                    if (open !== lastState) {
                        lastState = open;
                        window.webkit.messageHandlers.mmGalleryState.postMessage(open);
                    }
                }
                var observer = new MutationObserver(check);
                observer.observe(document.documentElement, {
                    attributes: true,
                    childList: true,
                    subtree: true,
                    attributeFilter: ['class', 'style']
                });
                window.__mmGalleryObserver = observer;
                check();
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    @MainActor
    public static var hideSiteHeader: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  var style = document.createElement('style');
                  style.innerHTML = `
                    header, .pk-navbar, .pk-header {
                      display: none !important;
                    }
                    body {
                      margin-top: 0 !important;
                      padding-top: 0 !important;
                    }
                  `;
                  document.head.appendChild(style);
                })();
                """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    @MainActor
    public static var removeBackToBlog: WKUserScript {
        WKUserScript(
            source: """
            document.getElementById('backtoblog').outerHTML = '';
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    /// Since iOS 27, WebKit copies YouTube's captions into a `forced` text track, which the native player
    /// shows without any option to turn it off. A `subtitles` track can be turned on and off there.
    @MainActor
    public static var optionalYouTubeCaptions: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  if (!/(^|\\.)youtube(-nocookie)?\\.com$/.test(location.hostname)) return;

                  // The player only lists captions announced here, and YouTube's list can be empty.
                  var session = navigator.mediaSession;
                  var list = session && Object.getOwnPropertyDescriptor(Object.getPrototypeOf(session), 'captionTracks');
                  if (list && list.set) {
                    Object.defineProperty(session, 'captionTracks', {
                      get: function() { return list.get.call(session); },
                      set: function() { list.set.call(session, [{ label: 'Automáticas', language: 'pt', enabled: false }]); }
                    });
                  }

                  var addTextTrack = HTMLMediaElement.prototype.addTextTrack;
                  var mode = Object.getOwnPropertyDescriptor(TextTrack.prototype, 'mode');
                  HTMLMediaElement.prototype.addTextTrack = function(kind) {
                    if (kind !== 'forced') return addTextTrack.apply(this, arguments);

                    // Only a <track> element gets the viewer's saved caption choice applied by iOS.
                    var video = this;
                    if (video.mmCaptions) video.mmCaptions.remove();
                    var element = video.mmCaptions = document.createElement('track');
                    element.kind = 'subtitles';
                    element.srclang = 'pt';
                    element.label = 'Automáticas';
                    element.src = 'data:text/vtt,WEBVTT';
                    video.appendChild(element);
                    var track = element.track;

                    // Page scripts may turn it off, but only the viewer may turn it on.
                    Object.defineProperty(track, 'mode', {
                      get: function() { return mode.get.call(track); },
                      set: function(value) { if (value === 'disabled') mode.set.call(track, value); }
                    });

                    // Cues added while disabled could never be removed, and would pile up.
                    var addCue = track.addCue;
                    track.addCue = function(cue) {
                      if (mode.get.call(track) !== 'disabled') addCue.call(track, cue);
                    };

                    video.textTracks.addEventListener('change', function() {
                      var player = video.parentElement && video.parentElement.parentElement;
                      if (mode.get.call(track) !== 'showing' || !player || !player.loadModule) return;
                      player.loadModule('captions');
                      if (player.isSubtitlesOn && !player.isSubtitlesOn()) player.toggleSubtitles();
                    });
                    return track;
                  };
                })();
                """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
    }

    @MainActor
    static var interceptNewWindows: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                    window.open = function(url, target, features) {
                        if (url && url.length > 0) {
                            window.webkit.messageHandlers.newWindowHandler.postMessage(url);
                        }
                        return null;
                    };
                    document.addEventListener('click', function(e) {
                        var anchor = e.target.closest('a[target="_blank"]');
                        if (anchor && anchor.href) {
                            e.preventDefault();
                            e.stopPropagation();
                            window.webkit.messageHandlers.newWindowHandler.postMessage(anchor.href);
                        }
                    }, true);
                })();
                """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
    }
}
