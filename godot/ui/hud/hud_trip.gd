class_name HudTrip
extends PanelContainer
## The trip in a corner: the crew's cash, how far to the next stop, the gas and the heat.

const LOW := 0.2                        ## a tank this empty is worth a look


## Shares from 0 to 1; metres to the next stop.
func show_trip(gas: float, heat: float, steams: bool, cash: int, next: String, metres: float) -> void:
	(%Cash as Label).text = UiText.money(cash)
	(%Next as Label).text = "%s  %.1f km" % [next, metres / 1000.0]
	(%Gas as HudGauge).show_share(gas, gas < LOW)
	(%Heat as HudGauge).show_share(heat, steams)
	show()
