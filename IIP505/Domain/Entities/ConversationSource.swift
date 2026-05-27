//
//  ConversationSource.swift
//  IIP505
//
//  Where a conversation was created from. Sent to `POST /conversations` as
//  the `source` body field. The server uses this to decide whether to write
//  LP score history or an `ExploreCompletion` row.
//

public enum ConversationSource: Sendable, Hashable {
    case lp
    case explore
}
