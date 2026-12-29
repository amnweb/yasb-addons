// Load the parser as an ES module, not as a classic QML worker script.
import "./CalendarWorker.js"

// WorkerScript.ready alone does not acknowledge installation of the handler.
WorkerScript.sendMessage({ initialized: true })
