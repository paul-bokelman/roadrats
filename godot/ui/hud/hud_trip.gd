class_name HudTrip
extends PanelContainer
## The trip in a corner: the crew's cash, how far to the next stop, the gas and the heat.

const LOW := 0.2                        ## a tank this empty is worth a look


func _ready() -> void:
	($Column/Gauges/HeatWord as Label).custom_minimum_size.x = UiLook.GAUGE_WORD


## Shares from 0 to 1. metres: how far; less than 0: not said.
func show_trip(gas: float, heat: float, steams: bool, cash: int, next: String, metres: float) -> void:
	(%Cash as Label).text = UiText.money(cash)
	(%Next as Label).text = next + ("" if metres < 0.0 else "  %.1f km" % (metres / 1000.0) if metres >= 1000.0 else "  %d m" % (ceili(metres / 50.0) * 50))
	(%Gas as HudGauge).show_share(gas, gas < LOW)
	(%Heat as HudGauge).show_share(heat, steams)
	show()
