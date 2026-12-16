use std::collections::{HashMap, VecDeque};

fn mix(acc: u32, x: i32) -> u32 {
    acc.wrapping_mul(1664525).wrapping_add(x as u32)
}

fn queue(mixed: bool) -> u32 {
    let mut q = VecDeque::with_capacity(4096);
    let mut acc = 0;
    for i in 0..1_000_000 {
        if i >= 4096 {
            let item = if mixed && i & 2 != 0 {
                q.pop_back()
            } else {
                q.pop_front()
            };
            acc = mix(acc, item.unwrap());
        }
        if mixed && i & 1 == 0 {
            q.push_front(i);
        } else {
            q.push_back(i);
        }
    }
    while let Some(x) = q.pop_front() {
        acc = mix(acc, x);
    }
    acc
}

fn fifo_map() -> u32 {
    let mut order = VecDeque::with_capacity(4096);
    let mut map = HashMap::with_capacity(4097);
    let mut acc = 0;
    for i in 0..1_000_000 {
        let key = if i % 4 == 3 { i - 1 } else { i };
        if map.insert(key, i).is_none() {
            if order.len() == 4096 {
                let k = order.pop_front().unwrap();
                acc = mix(mix(acc, k), map.remove(&k).unwrap());
            }
            order.push_back(key);
        }
    }
    for k in order {
        acc = mix(mix(acc, k), map[&k]);
    }
    acc
}

fn main() {
    let mode = std::env::args().nth(1).unwrap();
    let acc = if mode == "map" {
        fifo_map()
    } else {
        queue(mode == "deque")
    };
    println!("{acc}");
}
