//
//  FanStore.swift
//  eul
//
//  Created by Gao Sun on 2020/6/29.
//  Copyright © 2020 Gao Sun. All rights reserved.
//

import Foundation

class FanStore: ObservableObject {
    @Published private(set) var fans: [FanData] = []

    func update(_ values: [FanData]) {
        if fans != values { fans = values }
    }
}
