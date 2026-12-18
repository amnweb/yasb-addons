pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "scartoni.felidbar"

PopupWatchingBar {
    id: services

    readonly property NowPlaying mediaPlayer: NowPlaying {}
    property AppearancePanel appearance: null
    readonly property var widgetPreview: appearance?.widgetPreview ?? null
    property Window gettingStarted: null

    // YASB starts watching config.yaml after creating the initial bars.
    Component.onCompleted: Qt.callLater(Storage.syncLayout, services.name)

    function openAppearance(area: rect) {
        if (!appearance)
            appearance = appearanceComponent.createObject(services) as AppearancePanel
        appearance?.showForScreen(area)
    }

    function openGettingStarted(area: rect): bool {
        GettingStartedState.attempted = true
        if (GettingStartedState.panel?.visible) {
            GettingStartedState.panel.raise()
            GettingStartedState.panel.requestActivate()
            return true
        }

        const component = Qt.createComponent(Qt.resolvedUrl("GettingStartedPanel.qml"))
        if (component.status !== Component.Ready) {
            console.warn("Could not load Getting Started:", component.errorString())
            return false
        }
        const window = component.createObject(services, {
            screen: Application.screens.find(monitor => monitor.name === services.Screen.name),
            screenArea: area,
            theme: services.theme,
            openAppearance: () => services.openAppearance(area)
        }) as Window
        if (!window) {
            console.warn("Could not create Getting Started:", component.errorString())
            return false
        }
        window.show()
        if (!window.visible) {
            window.destroy()
            console.warn("Getting Started could not be shown.")
            return false
        }
        gettingStarted = window
        GettingStartedState.panel = window
        window.requestActivate()
        return true
    }

    Timer {
        interval: 400
        running: GettingStartedState.shouldAutoOpen && !GettingStartedState.attempted
            && services.Window.visibility !== Window.Hidden
            && services.Screen.width > 0 && services.Screen.height > 0
            && services.Screen.name === Application.screens[0]?.name
        onTriggered: services.openGettingStarted(Qt.rect(services.Screen.virtualX, services.Screen.virtualY,
            services.Screen.width, services.Screen.height))
    }

    Component.onDestruction: {
        appearance?.hide()
        if (gettingStarted) {
            if (GettingStartedState.panel === gettingStarted)
                GettingStartedState.panel = null
            gettingStarted.hide()
        }
    }

    Component {
        id: appearanceComponent

        AppearancePanel {
            id: appearanceView

            theme: services.theme
            anchor: services
            font: services.theme.popup.font
            onGettingStartedRequested: area => {
                appearanceView.gettingStartedOpenFailed = !services.openGettingStarted(area)
                if (!appearanceView.gettingStartedOpenFailed)
                    appearanceView.hide()
            }
        }
    }
}
