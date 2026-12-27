class_name RemoteClock
extends RefCounted
## Another machine's clock, worked out from when its packets were sent and when they arrived. The quickest packets
## tell the most, so the difference follows those and creeps up only slowly for the late ones.

const CREEP := 0.01            ## how much of a late packet's lateness is believed
const PACE := 0.05             ## seconds a second: how fast the even clock follows a new guess
const LOST := 1.0              ## seconds off by more than this: start again (their computer slept)

var _behind := INF             ## our clock minus theirs, in seconds
var _even := INF               ## the same, without the jumps


func hear(sent_at: float, now: float) -> void:
	var difference := now - sent_at
	if difference < _behind or difference - _behind > LOST:
		_behind = difference
	else:
		_behind += (difference - _behind) * CREEP


## What their clock says when ours says now.
func theirs(now: float) -> float:
	return now - _behind


## The best guess jumps by milliseconds, and at 25 metres a second that is a hand's breadth: what moves is shown by a clock
## that only runs a little faster or slower until it agrees. Call follow() once a step.
func follow(delta: float) -> void:
	if absf(_even - _behind) > LOST or not is_finite(_even):
		_even = _behind
	else:
		_even = move_toward(_even, _behind, PACE * delta)


func theirs_evenly(now: float) -> float:
	return now - (_even if is_finite(_even) else _behind)
