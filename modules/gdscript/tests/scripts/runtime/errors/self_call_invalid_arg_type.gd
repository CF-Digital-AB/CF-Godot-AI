func takes_int(p_value: int) -> void:
	print(p_value)

func test():
	for value in [1, 2.5, true, []]: # Everything except the array can be converted.
		takes_int(value)
