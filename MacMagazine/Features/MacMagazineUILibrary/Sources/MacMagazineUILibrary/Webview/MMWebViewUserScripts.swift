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

    /// Scales the root font size, which every text of the site derives from. CSS `zoom` would enlarge the images
    /// and margins of a post but not its text. A separate style keeps the size the site picks for Dynamic Type.
    static func zoomSource(level: CGFloat) -> String {
        """
        (function() {
          var style = document.getElementById('mm-zoom');
          if (!style) {
            style = document.createElement('style');
            style.id = 'mm-zoom';
            document.documentElement.appendChild(style);
          }
          style.textContent = '';
          var size = parseFloat(getComputedStyle(document.documentElement).fontSize) || 16;
          style.textContent = 'html { font-size: ' + size * \(level) + 'px !important; }';
        })();
        """
    }

    @MainActor
    static func zoom(level: CGFloat) -> WKUserScript {
        WKUserScript(
            source: zoomSource(level: level),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
    }

    /// Unlike the font size of `zoomSource`, the scale of the page also reaches content embedded from other
    /// sites. Leaving the width out makes the page fit the space that is left at that scale.
    static func pageScaleSource(level: CGFloat) -> String {
        """
        (function() {
          var viewport = document.querySelector('meta[name="viewport"]');
          if (!viewport) {
            viewport = document.createElement('meta');
            viewport.name = 'viewport';
            document.head.appendChild(viewport);
          }
          viewport.content = 'initial-scale=\(level), minimum-scale=\(level), maximum-scale=\(level), user-scalable=no';
        })();
        """
    }

    @MainActor
    static func pageScale(level: CGFloat) -> WKUserScript {
        WKUserScript(
            source: pageScaleSource(level: level),
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    /// Clicks the link to the comments when `area`, in the coordinates of the document, touches it.
    static func clickCommentsSource(in area: CGRect) -> String {
        """
        (function() {
          var left = \(area.minX) - window.scrollX, right = \(area.maxX) - window.scrollX;
          var top = \(area.minY) - window.scrollY, bottom = \(area.maxY) - window.scrollY;
          var links = document.querySelectorAll('a[href^="comments:"], a[href$="#disqus_thread"]');
          for (var i = 0; i < links.length; i++) {
            var box = links[i].getBoundingClientRect();
            if (right >= box.left && left <= box.right && bottom >= box.top && top <= box.bottom) {
              links[i].click();
              return;
            }
          }
        })();
        """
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
                    header, .pk-navbar, .pk-header, .cs-offcanvas {
                      display: none !important;
                    }
                    body {
                      margin-top: 0 !important;
                      padding-top: 0 !important;
                    }
                  `;
                  document.documentElement.appendChild(style);
                })();
                """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
    }

    /// The margins of the site are the ones of a phone, too narrow for a window.
    @MainActor
    static var wideMargins: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  var style = document.createElement('style');
                  style.innerHTML = `
                    .cs-site-content > .cs-container {
                      padding-left: \(ContentMargin.css) !important;
                      padding-right: \(ContentMargin.css) !important;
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

    /// A video resumed from the middle can freeze there: WebKit has it loaded and reports it as playing, but
    /// its time never moves. Pausing and playing again gets it going.
    @MainActor
    public static var unfreezeYouTube: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  if (!/(^|\\.)youtube(-nocookie)?\\.com$/.test(location.hostname)) return;

                  var timer, attempts = 0;
                  document.addEventListener('playing', function(event) {
                    var video = event.target;
                    var time = video.currentTime;

                    clearTimeout(timer);
                    timer = setTimeout(function() {
                      if (video.currentTime !== time) {
                        attempts = 0;
                        return;
                      }

                      var shouldBeMoving = !video.paused && !video.ended && !video.seeking && video.readyState > 2;
                      // While AirPlay connects, the time also stands still.
                      if (!shouldBeMoving || video.webkitCurrentPlaybackTargetIsWireless || attempts === 5) return;

                      attempts += 1;
                      video.pause();
                      video.play().catch(function() {});
                    }, 500);
                  }, true);
                })();
                """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
    }

    /// YouTube picks the resolution for the size of the player in the page, even when the video fills the screen.
    /// Its size in pixels is made to match the resolution that suits the connection, asked again as the video plays.
    @MainActor
    static var youTubeResolution: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  if (!/(^|\\.)youtube(-nocookie)?\\.com$/.test(location.hostname)) return;
                  // Without controls, the video is just part of the page's design.
                  if (/[?&]controls=0(&|$)/.test(location.search)) return;

                  var pixelRatio = window.devicePixelRatio;
                  var width, askedAt;
                  Object.defineProperty(window, 'devicePixelRatio', {
                    configurable: true,
                    get: function() {
                      var videoWidth = Math.min(window.innerWidth, window.innerHeight * 16 / 9);
                      return width && videoWidth ? width / videoWidth : pixelRatio;
                    }
                  });

                  function update() {
                    askedAt = Date.now();
                    window.webkit.messageHandlers.\(VideoResolutionMessageHandler.handlerName).postMessage(null).then(function(value) {
                      if (value === width) return;
                      width = value;
                      window.dispatchEvent(new Event('resize'));
                    });
                  }

                  update();
                  document.addEventListener('loadstart', update, true);
                  document.addEventListener('timeupdate', function() {
                    if (Date.now() - askedAt > 5000) update();
                  }, true);
                })();
                """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
    }

    #if targetEnvironment(simulator)
    /// The simulator claims to play AV1 and VP9, but has no decoder for AV1 and freezes when a VP9 video
    /// starts from the middle. Without them, YouTube sends H.264, which plays.
    @MainActor
    public static var hideUnplayableCodecs: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  function isUnplayable(type) { return /av01|vp0?9/i.test(type || ''); }

                  ['MediaSource', 'ManagedMediaSource'].forEach(function(name) {
                    var source = window[name];
                    if (!source) return;
                    var isTypeSupported = source.isTypeSupported;
                    source.isTypeSupported = function(type) {
                      return !isUnplayable(type) && isTypeSupported.call(source, type);
                    };
                  });

                  var canPlayType = HTMLMediaElement.prototype.canPlayType;
                  HTMLMediaElement.prototype.canPlayType = function(type) {
                    return isUnplayable(type) ? '' : canPlayType.call(this, type);
                  };

                  var capabilities = navigator.mediaCapabilities;
                  if (!capabilities) return;
                  var decodingInfo = capabilities.decodingInfo;
                  capabilities.decodingInfo = function(configuration) {
                    if (configuration && configuration.video && isUnplayable(configuration.video.contentType)) {
                      return Promise.resolve({ supported: false, smooth: false, powerEfficient: false });
                    }
                    return decodingInfo.call(capabilities, configuration);
                  };
                })();
                """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
    }
    #endif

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
