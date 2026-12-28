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

    /// On wide screens the site keeps, beside the post title, the column of the share buttons it hides in the app.
    @MainActor
    static var alignPostTitle: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  var style = document.createElement('style');
                  style.innerHTML = `
                    @media (min-width: 1280px) {
                      .cs-entry__header-large .cs-entry__header-info,
                      .cs-entry__header-full .cs-entry__header-info {
                        display: block !important;
                        padding: 0 40px !important;
                      }
                    }
                  `;
                  document.head.appendChild(style);
                })();
                """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true
        )
    }

    /// The site pulls the caption over the photo with fixed margins, which only match its original text size.
    static let captionOverPhotoSource = """
        (function() {
          var style = document.createElement('style');
          style.innerHTML = `
            .cs-entry__header .cs-entry__caption-text {
              top: 10px !important;
              transform: translateY(100%);
            }
            .cs-entry__header .cs-entry__caption-text + .cs-entry__post-media {
              margin-top: 48px !important;
            }
          `;
          document.head.appendChild(style);
        })();
        """

    @MainActor
    static var captionOverPhoto: WKUserScript {
        WKUserScript(
            source: captionOverPhotoSource,
            injectionTime: .atDocumentEnd,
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
