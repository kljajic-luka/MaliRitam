import Foundation
import LittleRhythmCore

// `DatabaseLocator` and `Notification.Name.littleRhythmStoreDidMutate` live in `LittleRhythmCore`
// so the main app target, Lock Screen Live Activity intent, and CLI verification harness
// share identical protected path resolution and temporary CSV export purge semantics.
