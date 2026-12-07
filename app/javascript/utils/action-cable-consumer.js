import { createConsumer } from '@rails/actioncable'

const consumer = createConsumer()

// Some headless browsers that crawl public pages can't build a WebSocket from
// our cable URL, and the constructor throws. Without this, that error would
// take down whichever component subscribed first. The page works without live
// updates, so the connection gives up instead.
const open = consumer.connection.open
consumer.connection.open = function () {
  try {
    return open.call(this)
  } catch (error) {
    if (error instanceof DOMException && error.name === 'SyntaxError')
      return false

    throw error
  }
}

// Exposed so system tests can wait for a subscription to be confirmed by the
// server before broadcasting. ActionCable has no replay, so anything broadcast
// before the client has subscribed is lost for good - which makes any test that
// sleeps and hopes inherently racy. See test/support/websockets_helpers.rb.
window.$$actionCableConsumer = consumer

export default consumer
