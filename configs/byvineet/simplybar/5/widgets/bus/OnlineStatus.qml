pragma Singleton

import Yasb

// The one connectivity probe every widget shares, as its own singleton so a
// plain QtObject (ControlBus) can read it without nesting children.
NetworkConnections {
}
