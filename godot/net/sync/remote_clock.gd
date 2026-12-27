class_name RemoteClock
extends RefCounted
## Another machine's clock, worked out from when its packets were sent and when they arrived. The quickest packets
## tell the most, so the difference follows those and creeps up only slowly for the late ones.

const CREEP := 0.01            ## how much of a late packet's lateness is believed
const LOST := 1.0              ## seconds off by more than this: start again (their computer slept)

var _behind := INF             ## our clock minus theirs, in seconds


func hear(sent_at: float, now: float) -> void:
	var difference := now - sent_at
	if difference < _behind or difference - _behind > LOST:
		_behind = difference
	else:
		_behind += (difference - _behind) * CREEP


## What their clock says when ours says now.
func theirs(now: float) -> float:
	return now - _behind
