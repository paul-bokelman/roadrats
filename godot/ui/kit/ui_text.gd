class_name UiText
extends RefCounted
## How values are written everywhere.


## 12400 reads "$12,400".
static func money(amount: int) -> String:
	var digits := str(absi(amount))
	for at in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return ("-$" if amount < 0 else "$") + digits
