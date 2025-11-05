# HUD Plan

- HUD component (independent of pods, JSRunner, etc.)
  - [ ] Implement HUD: NSWindow + WKWebView configured as overlay
        * shows above everything, hides when losing focus, no dock icon/menu
        * semi-transparent, rounded corners, intercepts keyboard/mouse
        * default size = quarter screen (half width, half height), centered
        * exposes: `init(htmlURL)`, `show()`, `hide()`, `resize`, `move`, `setTransparency`
  - [ ] Load provided HTML file into the HUD’s web view
  - [ ] Tests covering window configuration + behavior
  - [ ] Examples demonstrating HUD usage (independent app)
