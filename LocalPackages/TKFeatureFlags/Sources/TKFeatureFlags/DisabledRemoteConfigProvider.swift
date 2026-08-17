public struct DisabledRemoteConfigProvider: RemoteConfigProvider {
    public init() {}

    public func load() async {}

    public subscript(_ flag: String) -> Bool? {
        nil
    }
}
