import { createConsumer } from '@rails/actioncable'

// Inertia pages load two bundles (the esbuild packs and the Vite bundle), and
// each one evaluates this module. Sharing the consumer through the window
// keeps the page to one socket, whichever bundle loads first.
//
// It is also exposed so system tests can wait for a subscription to be
// confirmed by the server before broadcasting. ActionCable has no replay, so
// anything broadcast before the client has subscribed is lost for good - which
// makes any test that sleeps and hopes inherently racy. See
// test/support/websockets_helpers.rb.
window.$$actionCableConsumer ??= createConsumer()

export default window.$$actionCableConsumer
