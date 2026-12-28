class_name UiText
extends RefCounted
## How values are written everywhere.


const NAME := 16                        ## letters of somebody's name on a tape


## Somebody's name in a sentence ("Bartholomew the T… is here."): a long one is cut, and shows that it was.
static func short(name: String) -> String:
	return name if name.length() <= NAME else name.left(NAME).strip_edges() + "…"


## 12400 reads "$12,400".
static func money(amount: int) -> String:
	var digits := str(absi(amount))
	for at in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return ("-$" if amount < 0 else "$") + digits
