extends TestSuite


func test_a_block_is_found_from_anywhere_inside_its_thing() -> void:
	var thing := Node3D.new()
	var shape := Node3D.new()
	var deep := Node3D.new()
	var block := Interactable.new()
	add_child(thing)
	thing.add_child(shape)
	shape.add_child(deep)
	thing.add_child(block)
	eq(Component.of(deep, Interactable), block, "from a grandchild")
	eq(Component.of(thing, Interactable), block, "from the thing itself")
	eq(Component.of(deep, Carryable), null, "a block it doesn't have")
	thing.queue_free()


func test_distance_is_to_the_nearest_part() -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(6, 1, 1)
	var block := Interactable.new()
	wall.add_child(shape)
	wall.add_child(block)
	wall.position.x = 10.0
	add_child(wall)
	near(Component.distance(Vector3(5, 0, 0), block), 2.0, "to its end, not its middle")
	near(Component.distance(Vector3(9, 0, 0), block), 0.0, "from inside it")
	shape.free()
	near(Component.distance(Vector3(5, 0, 0), block), 5.0, "without a shape: to where it is")
	remove_child(wall)
	eq(Component.distance(Vector3.ZERO, block), INF, "not in the world")
	wall.free()


func test_using_only_works_when_enabled() -> void:
	var block := Interactable.new()
	add_child(block)
	var count := [0]
	block.used.connect(func(_by: Node) -> void: count[0] += 1)
	block.use(self)
	block.enabled = false
	block.use(self)
	eq(count[0], 1, "times used")
	block.queue_free()


func test_a_two_person_thing_needs_two_holders() -> void:
	var block := Carryable.new()
	block.hands_needed = 2
	block.holders = [self]
	check(not block.is_lifted(), "one holder doesn't lift it")
	block.holders = [self, self]
	check(block.is_lifted(), "two holders lift it")
	block.free()
