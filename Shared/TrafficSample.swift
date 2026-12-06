struct TrafficSample: Equatable {
    var received: UInt64 = 0
    var sent: UInt64 = 0

    func delta(since previous: Self) -> Self {
        Self(received: received >= previous.received ? received - previous.received : 0,
             sent: sent >= previous.sent ? sent - previous.sent : 0)
    }
}
