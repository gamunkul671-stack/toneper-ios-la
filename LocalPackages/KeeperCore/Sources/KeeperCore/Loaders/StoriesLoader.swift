import Foundation

actor StoriesLoader {
    private var taskInProgress: Task<Void, Never>?

    private let tonkeeperAPI: TonkeeperAPI
    private let configuration: Configuration
    private let storiesStore: StoriesStore

    init(
        tonkeeperAPI: TonkeeperAPI,
        configuration: Configuration,
        storiesStore: StoriesStore
    ) {
        self.tonkeeperAPI = tonkeeperAPI
        self.configuration = configuration
        self.storiesStore = storiesStore

        configuration.addUpdateObserver(self) { observer in
            observer.loadStories()
        }
    }

    nonisolated func loadStories() {
        Task {
            await loadStories()
        }
    }

    private func loadStories() async {
        if let taskInProgress {
            taskInProgress.cancel()
            self.taskInProgress = nil
        }

        let task = Task {
            guard let storyIds = configuration.value(\.stories),
                  let stories = try? await tonkeeperAPI.loadStories(
                      storyIds: storyIds,
                      walletId: nil
                  )
            else {
                return
            }
            guard !Task.isCancelled else { return }
            // Stories content is fetched on demand in the UI; the store only tracks watch state.
            _ = stories
            _ = storiesStore
        }
        self.taskInProgress = task
    }
}
