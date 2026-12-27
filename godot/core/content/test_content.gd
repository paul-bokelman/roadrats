extends TestSuite


func test_every_content_file_is_sound() -> void:
	for problem: String in Content.problems():
		check(false, problem)


func test_ids_are_listed_in_order() -> void:
	for kind: StringName in Content.KINDS:
		var ids: Array[String] = []
		ids.assign(Content.ids(kind))  # (as text: StringNames don't sort alphabetically)
		var sorted := ids.duplicate()
		sorted.sort()
		eq(ids, sorted, "%s ids" % kind)
