class_name HudTrip
extends PanelContainer
## The crew's wad, in a corner, only when it has changed: it pops up, stays a moment and goes. The gas is on the dash and
## the way is the road: neither is drawn here.

const STAYS := 3.5                      ## seconds

var _cash := -1
var _tween: Tween


## Only the cash is shown. The rest is the caller's from before the truck showed it.
func show_trip(_gas: float, _heat: float, _steams: bool, cash: int, _next: String, _metres: float) -> void:
	if cash == _cash:
		return
	_cash = cash
	(%Cash as Label).text = UiText.money(cash)
	_tween = UiFade.show_for(self, STAYS, _tween)
	UiLively.slap(self)
