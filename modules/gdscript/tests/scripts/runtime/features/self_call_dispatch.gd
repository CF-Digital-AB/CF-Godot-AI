# Calls on `self` remember which function they resolved to.
# They must still always call the same function as a regular lookup would.

@warning_ignore_start("unsafe_method_access")

class Base:
	func describe(p_value: int) -> String:
		return "%s %d" % [get_label(), add_offset(p_value)]

	func get_label() -> String:
		return "Base"

	func add_offset(p_value: int) -> int:
		return p_value

class ChildA extends Base:
	func get_label() -> String:
		return "ChildA"

class ChildB extends Base:
	func get_label() -> String:
		return "ChildB"

	func add_offset(p_value: int) -> int:
		return super(p_value) + 100

class GrandChild extends ChildB:
	func get_label() -> String:
		return "GrandChild (%s)" % super()

class WithOnready extends Node:
	static var count := 0
	@onready var value := next()

	static func next() -> int:
		count += 1
		return count

	func _ready() -> void:
		print("Ready: ", value)

	func call_ready() -> void:
		_ready()

func takes_float(p_value: float) -> void:
	print(type_string(typeof(p_value)), " ", p_value)

func takes_typed_array(p_value: Array[int]) -> void:
	print(p_value.get_typed_builtin() == TYPE_INT, " ", p_value)

func takes_string_name(p_value: StringName) -> void:
	print(type_string(typeof(p_value)), " ", p_value)

func takes_variant(p_value) -> void:
	print(type_string(typeof(p_value)), " ", p_value)

func has_default(p_a: int, p_b := 10, p_c := p_a + p_b) -> int:
	return p_a + p_b + p_c

func is_vararg(p_first: int, ...p_rest: Array) -> void:
	print(p_first, " ", p_rest)

func recursive(p_depth: int) -> int:
	return 0 if p_depth == 0 else 1 + recursive(p_depth - 1)

func test_inheritance() -> void:
	# The same call in `Base.describe()` has to reach a different function each time.
	var objects: Array[Base] = [Base.new(), ChildA.new(), ChildB.new(), GrandChild.new()]
	for i in 2:
		for object in objects:
			print(object.describe(i))

func test_arguments() -> void:
	for i in 2:
		takes_float(1)
		takes_float(1.5)
		takes_typed_array([1, 2])
		takes_string_name("text")
		takes_variant(null)
		takes_variant(1)
		print(has_default(1), " ", has_default(1, 2), " ", has_default(1, 2, 3))
		is_vararg(1)
		is_vararg(1, 2, "3")
	print(recursive(50))

func test_ready() -> void:
	var node := WithOnready.new()
	node.call_ready()
	node.call_ready() # Also initializes `@onready` variables.
	node.free()

func make_script(p_source: String) -> GDScript:
	var script := GDScript.new()
	script.source_code = p_source
	assert(script.reload() == OK)
	return script

func test_reload() -> void:
	const RUN = "func run():\n\treturn hook()\n"
	var script := make_script(RUN + "func hook():\n\treturn 1\n")
	var object: Variant = script.new()
	print(object.run(), object.run())

	script.source_code = RUN + "func hook():\n\treturn 2\n"
	print(script.reload(true) == OK)
	print(object.run(), object.run())

func test_reload_inheriting() -> void:
	# `run()` stays the same while the inheriting script changes.
	const PATH = "res://runtime/features/self_call_dispatch_base.notest.gd"
	const EXTENDS = "extends \"" + PATH + "\"\n"
	var script := make_script(EXTENDS)
	var object: Variant = script.new()
	print(object.run(), " ", object.run())

	# Starts overriding `hook()`.
	script.source_code = EXTENDS + "func hook():\n\treturn 'inheriting'\n"
	print(script.reload(true) == OK)
	print(object.run(), " ", object.run())

	# Stops overriding it.
	script.source_code = EXTENDS
	print(script.reload(true) == OK)
	print(object.run(), " ", object.run())

func test_many_scripts() -> void:
	# New scripts may reuse the memory of previous ones.
	const PATH = "res://runtime/features/self_call_dispatch_base.notest.gd"
	var ok := true
	for i in 50:
		var script := make_script("extends \"%s\"\nfunc hook():\n\treturn %d\n" % [PATH, i])
		var object: Variant = script.new()
		ok = ok and object.run() == i and object.run() == i
	print(ok)

func test():
	test_inheritance()
	test_arguments()
	test_ready()
	test_reload()
	test_reload_inheriting()
	test_many_scripts()
