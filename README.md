# Lost Window

macOS sometimes keeps an app running while its real window is stranded off-screen
or stuck in some window-state limbo. Mission Control still shows a thumbnail, but
clicking the app does nothing useful.

Lost Window is a small macOS utility that grabs a running app's window through the
Accessibility API, unminimizes it, drops it out of fullscreen, raises it, and
shoves it back to a sane visible position.

More docs and install instructions coming as the tool grows.
